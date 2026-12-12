#include <cuda_runtime.h>
#include <math_constants.h>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <vector>
#include <algorithm>
#include <cstdlib>
#include <new>
#include <mutex>
#include <memory>
#include <atomic>
#include <cstring>
#include "cuda_core.h"

namespace {
using std::size_t;
template<typename T, size_t N> struct LocalArray {
    T items[N];
    __device__ T* data(){return items;}
    __device__ const T* data() const {return items;}
    __device__ constexpr size_t size() const {return N;}
    __device__ T& operator[](size_t i){return items[i];}
};
template<class T> __device__ T min_value(T a,T b){return b<a?b:a;}
template<class T> __device__ T max_value(T a,T b){return a<b?b:a;}
template<class T> __device__ T clamp_value(T a,T lo,T hi){return min_value(max_value(a,lo),hi);}
template<class T,class U> __device__ void fill_values(T* p,int n,U value){for(int i=0;i<n;++i)p[i]=T(value);}
template<class T> __device__ void copy_values(const T* p,int n,T* out){for(int i=0;i<n;++i)out[i]=p[i];}
template<class T> __device__ const T* upper_bound_values(const T* a,const T* b,T value){
    while(a<b){const T* m=a+(b-a)/2;if(value<*m)b=m;else a=m+1;}return a;
}
bool bounded(const double*p,size_t n,double limit){for(size_t i=0;i<n;++i)if(!std::isfinite(p[i])||std::abs(p[i])>limit)return false;return true;}
bool integer(double v,double lo,double hi){return std::isfinite(v)&&v>=lo&&v<=hi&&std::trunc(v)==v;}
bool flag(double v){return v==0||v==1;}
bool integral(const double*p,size_t n,double lo,double hi){
    for(size_t i=0;i<n;++i)if(!integer(p[i],lo,hi))return false;
    return true;
}

// PCG-XSH-RR, same candidate stream as standard-precision Godot RandomPCG.
// Algorithm: Melissa O'Neill, PCG (Apache-2.0); float conversion follows
// Godot RandomPCG (MIT). Exact ABI parity with the pinned engine is a gate,
// not assumed from the implementation. Preserve original state on failure.
struct RoundRng {
    mutable uint64_t state;
    __device__ uint32_t word() const {
        uint64_t old=state;
        state=old*6364136223846793005ULL+((1442695040888963407ULL<<1)|1ULL);
        uint32_t x=uint32_t(((old>>18)^old)>>27), r=uint32_t(old>>59);
        return (x>>r)|(x<<((-r)&31));
    }
    __device__ double f() const {
        uint32_t e=word();
        if(!e)return 0.0;
        return double(ldexpf(float(word()|0x80000001u),-32-__clz(e)));
    }
    __device__ int range(int lo,int hi) const {
        if(lo==hi)return lo;
        uint32_t bound=uint32_t(hi-lo)+1u, threshold=uint32_t(-bound)%bound;
        uint32_t w; do{w=word();}while(w<threshold);
        return lo+int(w%bound);
    }
};
#include "generated_combat.cuh"
#include "generated_validation.cuh"
constexpr int FACE_IN=HEADER+10*STRIDE, FACE_OUT=ROUND_TRACE_MAX_VALUES;
constexpr int DM_IN=nr_dm::HEAD+nr_dm::MAX_N*nr_dm::ROW;
constexpr int DM_OUT=nr_dm::MAX_N*nr_dm::OUT+nr_dm::MAX_N*nr_dm::MAX_N;
constexpr int MAX_JOBS=4096, MAX_THREADS=64;
static_assert(FACE_IN==934&&FACE_OUT==384&&DM_IN==516&&DM_OUT==4416,"CUDA packet ABI drift");
constexpr int DM_JOB_EVENTS=8192, DM_BATCH_EVENTS=131072;
constexpr size_t DM_TABLE_MAX_CELLS=16*1024*1024/sizeof(double);

// Only compute a full directed table for dense enough sessions. This is a
// candidate cost heuristic; it cannot change the event loop or its RNG.
__host__ __device__ bool dm_dense(int n,int events){
    return n>=8&&events>=256&&events>=n*(n-1);
}

__global__ void face_kernel(const double* inputs,const uint64_t* states,int jobs,int8_t* outputs,int* lengths,uint64_t* next){
    int i=blockIdx.x*blockDim.x+threadIdx.x;
    if(i>=jobs)return;
    int8_t* dst=outputs+size_t(i)*FACE_OUT;
    lengths[i]=-1;next[i]=0;
    // The generated device trace writes validated integral fields directly
    // into the job's isolated global-memory row. Combat math stays FP64.
    RoundRng rng{states[i]};RoundTrace trace{dst};
    simulate(inputs+size_t(i)*FACE_IN,rng,trace);
    if(!trace.complete||trace.length<13||trace.length>FACE_OUT)return;
    fill_values(dst+trace.length,FACE_OUT-int(trace.length),0);
    lengths[i]=int(trace.length);
    next[i]=rng.state;
}
// The dense table uses many independent CUDA lanes even when there are
// only two or three independent DM servers. No RNG calls occur here.
__global__ void dm_probability_kernel(const double* inputs,int jobs,double* tables,size_t stride,const uint8_t* dirty){
    const size_t job=blockIdx.y,pair=size_t(blockIdx.x)*blockDim.x+threadIdx.x;
    if(job>=size_t(jobs)||pair>=stride||(dirty&&!dirty[job]))return;
    const size_t index=job*stride+pair;
    const double*p=inputs+job*DM_IN;
    const int n=int(p[0]);
    if(!dm_dense(n,int(p[1]))||pair>=size_t(n*n))return;
    const int a=int(pair)/n,b=int(pair)%n;
    if(a==b)return;
    const double*qa=p+nr_dm::HEAD+a*nr_dm::ROW;
    const double*qb=p+nr_dm::HEAD+b*nr_dm::ROW;
    tables[index]=nr_dm::chance(qa[2],qb[2],nr_dm::contested_for(n),int(qa[3]),int(qb[3]));
}
__global__ void dm_kernel(const double* inputs,const uint64_t* states,int jobs,uint32_t* outputs,int* lengths,uint64_t* next,double* scratch,size_t scratch_stride,uint64_t* visited,size_t visited_stride,const double* tables){
    int i=blockIdx.x*blockDim.x+threadIdx.x;
    if(i>=jobs)return;
    const double*p=inputs+size_t(i)*DM_IN;
    RoundRng rng{states[i]};
    int n=int(p[0]);
    const double* probs=tables&&dm_dense(n,int(p[1]))?tables+size_t(i)*scratch_stride:nullptr;
    nr_dm::simulate_slice(p,rng,outputs+size_t(i)*DM_OUT,scratch+size_t(i)*scratch_stride,visited+size_t(i)*visited_stride,probs);
    lengths[i]=n*nr_dm::OUT+(p[3]?n*n:0);
    next[i]=rng.state;
}
// Each index is unique within one packet. Apply only changed scalars to the
// existing device input. The original FP64 bit pattern is transferred intact.
__global__ void apply_input_delta(double* input,const uint32_t* indices,const double* values,int count){
    int i=blockIdx.x*blockDim.x+threadIdx.x;
    if(i<count)input[indices[i]]=values[i];
}
// One low-priority stream and persistent device storage per combat family.
// All host callers are serialized. GPU work never touches live Godot state.
template<class T> struct DeviceBuffer {
    T* p=nullptr;
    size_t capacity=0;
    DeviceBuffer()=default;
    DeviceBuffer(const DeviceBuffer&)=delete;
    DeviceBuffer& operator=(const DeviceBuffer&)=delete;
    ~DeviceBuffer(){if(p)cudaFree(p);}
    bool reserve(size_t n){
        if(n<=capacity)return true;
        T* next=nullptr;
        if(cudaMalloc(reinterpret_cast<void**>(&next),n*sizeof(T))!=cudaSuccess)return false;
        if(p&&cudaFree(p)!=cudaSuccess){cudaFree(next);return false;}
        p=next;capacity=n;return true;
    }
    size_t bytes() const {return capacity*sizeof(T);}
};
// Bounded persistent pinned staging. If allocation fails or exceeds the
// budget, keep the exact existing pageable transfer path.
constexpr size_t PINNED_LIMIT=8*1024*1024;
struct PinnedArena {
    unsigned char* p=nullptr;
    size_t capacity=0;
    PinnedArena()=default;
    PinnedArena(const PinnedArena&)=delete;
    PinnedArena& operator=(const PinnedArena&)=delete;
    ~PinnedArena(){if(p)cudaFreeHost(p);}
    bool reserve(size_t need){
        if(!need||need>PINNED_LIMIT)return false;
        if(need<=capacity)return true;
        size_t target=4096;while(target<need)target*=2;
        unsigned char* next=nullptr;
        if(cudaMallocHost(reinterpret_cast<void**>(&next),target)!=cudaSuccess)return false;
        if(p&&cudaFreeHost(p)!=cudaSuccess){cudaFreeHost(next);return false;}
        p=next;capacity=target;return true;
    }
};
struct TransferLayout {
    size_t cursor=0;
    size_t take(size_t bytes){
        const size_t start=(cursor+63)&~size_t(63);
        cursor=start+bytes;return start;
    }
};
struct Workspace {
    int device=-1, multiprocessors=1;
    cudaStream_t stream=nullptr,aux_stream=nullptr;
    cudaEvent_t aux_ready=nullptr;
    bool poisoned=false;
    size_t slots=0;
    DeviceBuffer<double> di,dm_scratch,dm_probabilities;
    DeviceBuffer<uint32_t> dm_counts;
    DeviceBuffer<uint8_t> table_dirty_device;
    DeviceBuffer<int8_t> face_bytes;
    DeviceBuffer<uint64_t> ds,dnext,dm_visited;
    DeviceBuffer<int> dl;
    DeviceBuffer<uint32_t> delta_indices;
    DeviceBuffer<double> delta_values;
    // Exact CPU mirror of initialized device input cells, not a game-state
    // cache. Slot order may change freely: every changed cell is detected.
    std::vector<double> input_mirror;
    std::vector<int> valid_lengths;
    std::vector<uint32_t> changed_indices;
    std::vector<double> changed_values;
    std::vector<double> staged;
    std::vector<int8_t> face_staged;
    std::vector<uint32_t> dm_staged;
    std::vector<uint8_t> table_valid,table_dirty;
    size_t table_stride=0;
    std::vector<int> sizes;
    std::vector<uint64_t> states;
    PinnedArena host_dma;
    Workspace()=default;
    Workspace(const Workspace&)=delete;
    Workspace& operator=(const Workspace&)=delete;
    ~Workspace(){if(aux_stream)cudaStreamSynchronize(aux_stream);if(stream)cudaStreamSynchronize(stream);if(aux_ready)cudaEventDestroy(aux_ready);if(aux_stream)cudaStreamDestroy(aux_stream);if(stream)cudaStreamDestroy(stream);}
    bool auxiliary_stream(){
        if(aux_stream&&aux_ready)return true;
        const char* enabled=std::getenv("NR_CUDA_OVERLAP_AUX");
        if(!enabled||enabled[0]!='1'||enabled[1]!='\0')return false;
        if(cudaStreamCreateWithFlags(&aux_stream,cudaStreamNonBlocking)!=cudaSuccess){aux_stream=nullptr;return false;}
        if(cudaEventCreateWithFlags(&aux_ready,cudaEventDisableTiming)!=cudaSuccess){cudaStreamDestroy(aux_stream);aux_stream=nullptr;aux_ready=nullptr;return false;}
        return true;
    }
    bool reserve(size_t jobs,size_t in_stride,size_t out_stride,size_t scratch_stride,bool face){
        int current=-1;
        if(poisoned||cudaGetDevice(&current)!=cudaSuccess)return false;
        if(device<0){
            device=current;
            int least=0,greatest=0;
            if(cudaDeviceGetAttribute(&multiprocessors,cudaDevAttrMultiProcessorCount,current)!=cudaSuccess||
               multiprocessors<1||cudaDeviceGetStreamPriorityRange(&least,&greatest)!=cudaSuccess||
               cudaStreamCreateWithPriority(&stream,cudaStreamNonBlocking,least)!=cudaSuccess){
                poisoned=true;return false;
            }
        }
        if(device!=current)return false;
        size_t target=std::max(size_t(1),slots);
        while(target<jobs)target*=2;
        // Growing device input storage loses previous contents. Invalidate
        // before reserve, including a partial allocation failure.
        if(target*in_stride>di.capacity)std::fill(valid_lengths.begin(),valid_lengths.end(),0);
        if(!di.reserve(target*in_stride)||
           !(face?face_bytes.reserve(target*out_stride):dm_counts.reserve(target*out_stride))||
           !ds.reserve(target)||!dnext.reserve(target)||!dl.reserve(target)||
           (scratch_stride&&(!dm_scratch.reserve(target*scratch_stride)||
                            !dm_visited.reserve(target*((scratch_stride+63)/64)))))return false;
        slots=target;
        input_mirror.resize(target*in_stride);
        valid_lengths.resize(target,0);
        staged.resize(jobs*out_stride);
        if(face)face_staged.resize(jobs*out_stride);
        else dm_staged.resize(jobs*out_stride);
        sizes.resize(jobs);states.resize(jobs);
        return true;
    }
    size_t bytes() const {return di.bytes()+dm_counts.bytes()+ds.bytes()+dnext.bytes()+dl.bytes()+delta_indices.bytes()+delta_values.bytes()+dm_scratch.bytes()+face_bytes.bytes()+dm_probabilities.bytes()+table_dirty_device.bytes()+dm_visited.bytes();}
    int launch_threads(int jobs) const {
        // One independent RNG stream per job. Small batches formerly used
        // only one SM (64 jobs / 64 threads). Spread blocks over SMs instead.
        // For larger batches increase useful lanes per warp, up to 64.
        // This is a candidate geometry, not a measured performance claim.
        const int target=(jobs+multiprocessors-1)/multiprocessors;
        int threads=1;
        while(threads<target&&threads<MAX_THREADS)threads*=2;
        return threads;
    }
    bool plan_tables(const double*inputs,int jobs,size_t stride){
        const size_t cells=size_t(jobs)*stride;
        if(!stride||cells>DM_TABLE_MAX_CELLS)return false;
        // A new allocation or pitch changes every device row's identity.
        if(stride!=table_stride||cells>dm_probabilities.capacity){
            std::fill(table_valid.begin(),table_valid.end(),uint8_t(0));
            table_stride=stride;
        }
        if(!dm_probabilities.reserve(cells))return false;
        table_valid.resize(std::max(table_valid.size(),size_t(jobs)),0);
        table_dirty.resize(jobs,0);
        bool any=false,clean=false;
        for(int i=0;i<jobs;++i){
            const double*p=inputs+size_t(i)*DM_IN;
            const int n=int(p[0]);
            table_dirty[i]=0;
            if(!dm_dense(n,int(p[1])))continue;
            const double*old=input_mirror.data()+size_t(i)*DM_IN;
            bool same=table_valid[i]&&valid_lengths[i]>=nr_dm::HEAD+n*nr_dm::ROW&&old[0]==p[0];
            // Only power and weapon affect the table. Weight, tilt, HS,
            // event count and RNG are deliberately NOT table-cache keys.
            for(int j=0;same&&j<n;++j){
                const size_t off=nr_dm::HEAD+j*nr_dm::ROW+2;
                same=std::memcmp(p+off,old+off,2*sizeof(double))==0;
            }
            table_dirty[i]=same?0:1;
            any=any||!same;clean=clean||same;
        }
        if(any&&clean&&!table_dirty_device.reserve(jobs))return false;
        return true;
    }
    void remember_tables(const double*inputs,int jobs,bool precompute){
        // No allocations after DMA starts. Only mark rows backed by the
        // successful kernel and current input snapshot.
        const int tracked=std::min(jobs,int(table_valid.size()));
        for(int i=0;i<tracked;++i){
            const double*p=inputs+size_t(i)*DM_IN;
            table_valid[i]=precompute&&dm_dense(int(p[0]),int(p[1]))?1:0;
        }
    }
    bool plan_delta(const double* inputs,const int* lengths,bool face,int jobs,size_t stride,size_t width){
        changed_indices.clear();changed_values.clear();
        // Full transfer is cheaper for tiny packets. Avoid extra scanning
        // until there is an actual initialized device slot and enough bytes.
        const size_t full=width*size_t(jobs)*sizeof(double);
        if(full<16384)return false;
        if(std::none_of(valid_lengths.begin(),valid_lengths.begin()+jobs,[](int n){return n>0;}))return false;
        // Require at least 40% traffic savings, and at least 8 KiB absolute
        // savings, to pay for the extra scatter launch and host comparison.
        const size_t budget=std::min(full*3/5,full-8192);
        const size_t limit=budget/(sizeof(uint32_t)+sizeof(double));
        for(int i=0;i<jobs;++i){
            const int len=face?int(stride):lengths[i];
            const size_t at=size_t(i)*stride;
            for(int j=0;j<len;++j){
                const size_t pos=at+size_t(j);
                if(j<valid_lengths[i]&&std::memcmp(inputs+pos,input_mirror.data()+pos,sizeof(double))==0)continue;
                if(changed_indices.size()>=limit)return false;
                changed_indices.push_back(uint32_t(pos));
                changed_values.push_back(inputs[pos]);
            }
        }
        // Allocation failure here is an optimization miss, not a lost job.
        const size_t count=changed_indices.size();
        if(count==0)return true;
        size_t target=1;while(target<count)target*=2;
        return delta_indices.reserve(target)&&delta_values.reserve(target);
    }
    void remember_inputs(const double* inputs,const int* lengths,bool face,int jobs,size_t stride){
        for(int i=0;i<jobs;++i){
            const int len=face?int(stride):lengths[i];
            const size_t at=size_t(i)*stride;
            std::memcpy(input_mirror.data()+at,inputs+at,size_t(len)*sizeof(double));
            valid_lengths[i]=len;
        }
    }
    int fault(int code){
        // A failed async operation may have queued earlier copies. Never reuse
        // their backing host vectors until the stream is drained.
        if(aux_stream)cudaStreamSynchronize(aux_stream);
        if(stream)cudaStreamSynchronize(stream);
        poisoned=true;
        return code;
    }
};
std::mutex workspace_lock;
std::unique_ptr<Workspace> face_workspace,dm_workspace;
uint64_t batches=0,uploaded=0,downloaded=0;
bool validate_face(const double*p,int count){return trace_valid(p,count);}
bool validate_dm(const double* in,const double*out,int count){
    int n=int(in[0]),events=int(in[1]);bool rank=in[3]!=0;
    if(count!=n*nr_dm::OUT+(rank?n*n:0))return false;
    int64_t kills=0,deaths=0,contacts=0;
    for(int j=0;j<n;++j){
        const double*r=out+j*nr_dm::OUT;
        if(!integer(r[0],0,events)||!integer(r[1],0,events)||!integer(r[2],0,r[0])||!integer(r[3],0,1e9+events)||!integer(r[4],0,1e9+events))return false;
        kills+=int64_t(r[0]);deaths+=int64_t(r[1]);
    }
    if(rank)for(int j=0;j<n*n;++j){double v=out[n*nr_dm::OUT+j];if(!integer(v,0,events)||(j%(n+1)==0&&v!=0))return false;contacts+=int64_t(v);}
    return kills==events&&deaths==events&&(!rank||contacts==events);
}
int run(bool face,const double* inputs,const int* input_lengths,const uint64_t* states,int jobs,double* outputs,int* lengths,uint64_t* next){
    if(!inputs||!states||!outputs||!lengths||!next||jobs<1||jobs>MAX_JOBS||(!face&&!input_lengths))return 1;
    const size_t in_stride=face?FACE_IN:DM_IN, out_stride=face?FACE_OUT:DM_OUT;
    size_t in_width=face?FACE_IN:0, out_width=0, scratch_stride=0;
    int dm_events=0;
    bool dense=false;
    for(int i=0;i<jobs;++i){
        const double*p=inputs+size_t(i)*in_stride;
        if(face){
            if(!round_input(p,FACE_IN))return 2;
        }else{
            if(input_lengths[i]<nr_dm::HEAD||input_lengths[i]>DM_IN||!nr_dm::valid(p,input_lengths[i]))return 2;
            // Reject only the accelerator request; the CPU still processes
            // every event. Prevent oversized display-GPU launches / TDR.
            if(p[1]>DM_JOB_EVENTS)return 9;
            dm_events+=int(p[1]);if(dm_events>DM_BATCH_EVENTS)return 9;
            in_width=std::max(in_width,size_t(input_lengths[i]));
            const int n=int(p[0]);
            scratch_stride=std::max(scratch_stride,size_t(n*n));
            dense=dense||dm_dense(n,int(p[1]));
            out_width=std::max(out_width,size_t(n*nr_dm::OUT+(p[3]?n*n:0)));
        }
    }
    try {
        std::lock_guard<std::mutex> guard(workspace_lock);
        auto& ptr=face?face_workspace:dm_workspace;
        if(!ptr)ptr=std::make_unique<Workspace>();
        auto& w=*ptr;
        if(!w.reserve(jobs,in_stride,out_stride,scratch_stride,face)){w.poisoned=true;return 3;}
        const size_t ib=in_stride*sizeof(double),ob=out_stride*sizeof(uint32_t);
        const size_t sb=size_t(jobs)*sizeof(uint64_t),lb=size_t(jobs)*sizeof(int);
        auto s=w.stream;
        // Make all allocation decisions before enqueueing asynchronous copies.
        const bool precompute=!face&&dense&&w.plan_tables(inputs,jobs,scratch_stride);
        const bool delta=w.plan_delta(inputs,input_lengths,face,jobs,in_stride,in_width);
        const bool table_work=precompute&&std::any_of(w.table_dirty.begin(),w.table_dirty.end(),[](uint8_t x){return x!=0;});
        bool table_mask=false;
        if(table_work)for(int i=0;i<jobs;++i){
            const double*p=inputs+size_t(i)*DM_IN;
            if(dm_dense(int(p[0]),int(p[1]))&&!w.table_dirty[i]){table_mask=true;break;}
        }
        // All allocation decisions precede DMA. Host rows use the actual
        // width; the device's stable slot pitch and ABI do not change.
        const size_t ip=in_width*sizeof(double);
        const size_t op=face?FACE_OUT*sizeof(int8_t):out_width*sizeof(uint32_t);
        const size_t dib=w.changed_indices.size()*sizeof(uint32_t);
        const size_t dvb=w.changed_values.size()*sizeof(double);
        TransferLayout layout;
        const size_t in_at=layout.take(delta?0:ip*jobs);
        const size_t idx_at=layout.take(delta?dib:0);
        const size_t val_at=layout.take(delta?dvb:0);
        const size_t rng_at=layout.take(sb);
        const size_t mask_at=layout.take(table_mask?size_t(jobs):0);
        const size_t len_at=layout.take(lb);
        const size_t next_at=layout.take(sb);
        const size_t out_at=layout.take(op*jobs);
        const bool pinned=w.host_dma.reserve(layout.cursor);
        unsigned char* host=pinned?w.host_dma.p:nullptr;
        if(pinned){
            if(delta){
                if(dib){
                    std::memcpy(host+idx_at,w.changed_indices.data(),dib);
                    std::memcpy(host+val_at,w.changed_values.data(),dvb);
                }
            }else{
                for(int i=0;i<jobs;++i)
                    std::memcpy(host+in_at+size_t(i)*ip,inputs+size_t(i)*in_stride,ip);
            }
            std::memcpy(host+rng_at,states,sb);
            if(table_mask)std::memcpy(host+mask_at,w.table_dirty.data(),size_t(jobs));
        }
        const bool overlap=pinned&&w.auxiliary_stream();
        if(overlap&&(cudaMemcpyAsync(w.ds.p,host+rng_at,sb,cudaMemcpyHostToDevice,w.aux_stream)!=cudaSuccess||cudaEventRecord(w.aux_ready,w.aux_stream)!=cudaSuccess))return w.fault(4);
        size_t input_bytes=ip*jobs;
        if(delta){
            const int count=int(w.changed_indices.size());
            const size_t index_bytes=size_t(count)*sizeof(uint32_t),value_bytes=size_t(count)*sizeof(double);
            input_bytes=index_bytes+value_bytes;
            if(count){
                if(cudaMemcpyAsync(w.delta_indices.p,pinned?static_cast<const void*>(host+idx_at):w.changed_indices.data(),index_bytes,cudaMemcpyHostToDevice,s)!=cudaSuccess||
                   cudaMemcpyAsync(w.delta_values.p,pinned?static_cast<const void*>(host+val_at):w.changed_values.data(),value_bytes,cudaMemcpyHostToDevice,s)!=cudaSuccess)return w.fault(4);
                apply_input_delta<<<(count+255)/256,256,0,s>>>(w.di.p,w.delta_indices.p,w.delta_values.p,count);
                if(cudaGetLastError()!=cudaSuccess)return w.fault(5);
            }
        }else{
            // Transfer only the largest *used* DM input row, not 64-player padding.
            if(cudaMemcpy2DAsync(w.di.p,ib,pinned?static_cast<const void*>(host+in_at):inputs,pinned?ip:ib,ip,jobs,cudaMemcpyHostToDevice,s)!=cudaSuccess)return w.fault(4);
        }
        if(!overlap&&cudaMemcpyAsync(w.ds.p,pinned?static_cast<const void*>(host+rng_at):states,sb,cudaMemcpyHostToDevice,s)!=cudaSuccess)return w.fault(4);
        if(table_work){
            if(table_mask){
                if(cudaMemcpyAsync(w.table_dirty_device.p,pinned?static_cast<const void*>(host+mask_at):w.table_dirty.data(),size_t(jobs),cudaMemcpyHostToDevice,s)!=cudaSuccess)
                    return w.fault(4);
                input_bytes+=size_t(jobs);
            }
            dm_probability_kernel<<<dim3(unsigned((scratch_stride+127)/128),unsigned(jobs)),128,0,s>>>(w.di.p,jobs,w.dm_probabilities.p,scratch_stride,
                table_mask?w.table_dirty_device.p:nullptr);
            if(cudaGetLastError()!=cudaSuccess)return w.fault(5);
        }
        if(overlap&&cudaStreamWaitEvent(s,w.aux_ready,0)!=cudaSuccess)return w.fault(5);
        const int threads=w.launch_threads(jobs), blocks=(jobs+threads-1)/threads;
        if(face)face_kernel<<<blocks,threads,0,s>>>(w.di.p,w.ds.p,jobs,w.face_bytes.p,w.dl.p,w.dnext.p);
        else dm_kernel<<<blocks,threads,0,s>>>(w.di.p,w.ds.p,jobs,w.dm_counts.p,w.dl.p,w.dnext.p,w.dm_scratch.p,scratch_stride,w.dm_visited.p,(scratch_stride+63)/64,precompute?w.dm_probabilities.p:nullptr);
        if(cudaGetLastError()!=cudaSuccess)return w.fault(5);
        if(cudaMemcpyAsync(pinned?static_cast<void*>(host+len_at):w.sizes.data(),w.dl.p,lb,cudaMemcpyDeviceToHost,s)!=cudaSuccess||
           cudaMemcpyAsync(pinned?static_cast<void*>(host+next_at):w.states.data(),w.dnext.p,sb,cudaMemcpyDeviceToHost,s)!=cudaSuccess)return w.fault(6);
        // FACEIT uses one fixed-size byte row (384 B vs 3072 B for
        // padded doubles). Read metadata and payload in a single stream
        // synchronization; no round-trip just to discover trace lengths.
        const size_t payload_bytes=face?size_t(jobs)*FACE_OUT*sizeof(int8_t):
                                            out_width*sizeof(uint32_t)*jobs;
        if(face){
            if(cudaMemcpyAsync(pinned?static_cast<void*>(host+out_at):w.face_staged.data(),w.face_bytes.p,payload_bytes,cudaMemcpyDeviceToHost,s)!=cudaSuccess)
                return w.fault(6);
        }else if(!out_width||out_width>out_stride||
           cudaMemcpy2DAsync(pinned?static_cast<void*>(host+out_at):w.dm_staged.data(),pinned?op:ob,w.dm_counts.p,ob,op,jobs,cudaMemcpyDeviceToHost,s)!=cudaSuccess){
            return w.fault(6);
        }
        if(cudaStreamSynchronize(s)!=cudaSuccess)return w.fault(6);
        if(pinned){
            std::memcpy(w.sizes.data(),host+len_at,lb);
            std::memcpy(w.states.data(),host+next_at,sb);
        }
        for(int i=0;i<jobs;++i){
            double*p=w.staged.data()+size_t(i)*out_stride;
            const int n=w.sizes[i];
            if(face){
                if(n<13||n>FACE_OUT||(n-6)%7)return w.fault(7);
                const int8_t* row=pinned?reinterpret_cast<const int8_t*>(host+out_at+size_t(i)*op):w.face_staged.data()+size_t(i)*FACE_OUT;
                for(int j=0;j<n;++j)p[j]=double(row[j]);
                if(!validate_face(p,n))return w.fault(7);
            }else{
                if(n<0||size_t(n)>out_width)return w.fault(7);
                if(pinned){
                    const unsigned char* row=host+out_at+size_t(i)*op;
                    for(int j=0;j<n;++j){
                        uint32_t value=0;
                        std::memcpy(&value,row+size_t(j)*sizeof(value),sizeof(value));
                        p[j]=double(value);
                    }
                }else{
                    const uint32_t* row=w.dm_staged.data()+size_t(i)*out_stride;
                    for(int j=0;j<n;++j)p[j]=double(row[j]);
                }
                if(!validate_dm(inputs+size_t(i)*in_stride,p,n))return w.fault(7);
            }
            // The public ABI is unchanged: exact doubles and zero tails.
            std::fill(p+n,p+out_stride,0.0);
        }
        if(!face)w.remember_tables(inputs,jobs,precompute);
        w.remember_inputs(inputs,input_lengths,face,jobs,in_stride);
        std::copy(w.staged.begin(),w.staged.end(),outputs);
        std::copy(w.sizes.begin(),w.sizes.end(),lengths);
        std::copy(w.states.begin(),w.states.end(),next);
        ++batches;
        uploaded+=input_bytes+sb;
        downloaded+=payload_bytes+lb+sb;
        return 0;
    } catch(const std::bad_alloc&){return 8;}
}

}
extern "C" int nr_cuda_device_count(){int n=0;return cudaGetDeviceCount(&n)==cudaSuccess?n:0;}
extern "C" int nr_cuda_device_compatible(int ordinal){
    int n=0,driver=0,runtime=0;cudaDeviceProp props{};
    return ordinal>=0&&cudaGetDeviceCount(&n)==cudaSuccess&&ordinal<n&&
        cudaDriverGetVersion(&driver)==cudaSuccess&&cudaRuntimeGetVersion(&runtime)==cudaSuccess&&
        driver>=runtime&&cudaGetDeviceProperties(&props,ordinal)==cudaSuccess&&
        props.computeMode!=cudaComputeModeProhibited&&props.major>0;
}
extern "C" int nr_cuda_select_device(int ordinal){
    return nr_cuda_device_compatible(ordinal)&&cudaSetDevice(ordinal)==cudaSuccess;
}
extern "C" int nr_cuda_faceit_batch(const double* in,const uint64_t* states,int jobs,double* out,int* lengths,uint64_t* next){return run(true,in,nullptr,states,jobs,out,lengths,next);}
extern "C" int nr_cuda_dm_batch(const double* in,const int* in_lengths,const uint64_t* states,int jobs,double* out,int* lengths,uint64_t* next){return run(false,in,in_lengths,states,jobs,out,lengths,next);}

extern "C" int nr_cuda_abi_version(){return 2;}
extern "C" int nr_cuda_memory_stats(uint64_t* out,int count){
    if(!out||count<4)return 1;
    std::lock_guard<std::mutex> guard(workspace_lock);
    out[0]=(face_workspace?face_workspace->bytes():0)+(dm_workspace?dm_workspace->bytes():0);
    out[1]=batches;out[2]=uploaded;out[3]=downloaded;
    return 0;
}
extern "C" int nr_cuda_release(){
    std::lock_guard<std::mutex> guard(workspace_lock);
    int current=-1;
    if(!face_workspace&&!dm_workspace)return 0;
    if(cudaGetDevice(&current)!=cudaSuccess)return 1;
    if((face_workspace&&face_workspace->device>=0&&face_workspace->device!=current)||
       (dm_workspace&&dm_workspace->device>=0&&dm_workspace->device!=current))return 1;
    face_workspace.reset();dm_workspace.reset();
    return 0;
}
