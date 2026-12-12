#include <cuda_runtime.h>
#include <math_constants.h>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <vector>
#include <algorithm>
#include <new>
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
constexpr int FACE_IN=HEADER+10*STRIDE, FACE_OUT=ROUND_TRACE_MAX_VALUES;
constexpr int DM_IN=nr_dm::HEAD+nr_dm::MAX_N*nr_dm::ROW;
constexpr int DM_OUT=nr_dm::MAX_N*nr_dm::OUT+nr_dm::MAX_N*nr_dm::MAX_N;
constexpr int MAX_JOBS=4096, THREADS=64;

__global__ void face_kernel(const double* inputs,const uint64_t* states,int jobs,double* outputs,int* lengths,uint64_t* next){
    int i=blockIdx.x*blockDim.x+threadIdx.x;
    if(i>=jobs)return;
    RoundRng rng{states[i]};RoundTrace trace{};
    simulate(inputs+size_t(i)*FACE_IN,rng,trace);
    if(!trace.complete){lengths[i]=-1;return;}
    lengths[i]=int(trace.length);
    copy_values(trace.data.data(),lengths[i],outputs+size_t(i)*FACE_OUT);
    next[i]=rng.state;
}
__global__ void dm_kernel(const double* inputs,const uint64_t* states,int jobs,double* outputs,int* lengths,uint64_t* next){
    int i=blockIdx.x*blockDim.x+threadIdx.x;
    if(i>=jobs)return;
    const double*p=inputs+size_t(i)*DM_IN;
    RoundRng rng{states[i]};
    nr_dm::simulate_slice(p,rng,outputs+size_t(i)*DM_OUT);
    int n=int(p[0]);lengths[i]=n*nr_dm::OUT+(p[3]?n*n:0);
    next[i]=rng.state;
}
template<class T> struct DeviceBuffer {
    T* p=nullptr;
    ~DeviceBuffer(){if(p)cudaFree(p);}
    bool allocate(size_t n){return cudaMalloc(reinterpret_cast<void**>(&p),n*sizeof(T))==cudaSuccess;}
    bool upload(const T* src,size_t n){return cudaMemcpy(p,src,n*sizeof(T),cudaMemcpyHostToDevice)==cudaSuccess;}
    bool download(T* dst,size_t n){return cudaMemcpy(dst,p,n*sizeof(T),cudaMemcpyDeviceToHost)==cudaSuccess;}
};
bool validate_face(const double*p,int count){
    if(count<6||count>FACE_OUT||(count-6)%7)return false;
    if(!integer(p[0],0,1)||!integer(p[1],0,3)||!flag(p[2])||!integer(p[3],-1,9)||!integer(p[4],-1,9)||!integer(p[5],-1,MAX_PLANT_STEP))return false;
    for(int i=6;i<count;i+=7){
        if(!integer(p[i],KILL,TIME)||!integer(p[i+1],-1,9)||!integer(p[i+2],-1,9)||!integer(p[i+3],-1,9)||!integer(p[i+4],0,15)||!integer(p[i+5],0,100)||!integer(p[i+6],-1,9))return false;
    }
    return true;
}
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
    for(int i=0;i<jobs;++i){
        const double*p=inputs+size_t(i)*in_stride;
        if(face?!round_input(p,FACE_IN):(!nr_dm::valid(p,input_lengths[i])))return 2;
    }
    try {
        size_t in_n=size_t(jobs)*in_stride,out_n=size_t(jobs)*out_stride;
        std::vector<double> staged(out_n,0.0);
        std::vector<int> sizes(jobs);
        std::vector<uint64_t> next_states(jobs);
        DeviceBuffer<double> di,dout;DeviceBuffer<uint64_t> ds,dnext;DeviceBuffer<int> dl;
        if(!di.allocate(in_n)||!dout.allocate(out_n)||!ds.allocate(jobs)||!dnext.allocate(jobs)||!dl.allocate(jobs))return 3;
        if(!di.upload(inputs,in_n)||!ds.upload(states,jobs)||cudaMemset(dout.p,0,out_n*sizeof(double))!=cudaSuccess)return 4;
        int blocks=(jobs+THREADS-1)/THREADS;
        if(face)face_kernel<<<blocks,THREADS>>>(di.p,ds.p,jobs,dout.p,dl.p,dnext.p);
        else dm_kernel<<<blocks,THREADS>>>(di.p,ds.p,jobs,dout.p,dl.p,dnext.p);
        if(cudaGetLastError()!=cudaSuccess||cudaDeviceSynchronize()!=cudaSuccess)return 5;
        if(!dout.download(staged.data(),out_n)||!dl.download(sizes.data(),jobs)||!dnext.download(next_states.data(),jobs))return 6;
        for(int i=0;i<jobs;++i){
            const double*p=staged.data()+size_t(i)*out_stride;
            if(face?!validate_face(p,sizes[i]):!validate_dm(inputs+size_t(i)*in_stride,p,sizes[i]))return 7;
        }
        // Transactional host publication. Caller still owns game state / RNG.
        std::copy(staged.begin(),staged.end(),outputs);
        std::copy(sizes.begin(),sizes.end(),lengths);
        std::copy(next_states.begin(),next_states.end(),next);
        return 0;
    } catch(const std::bad_alloc&){return 8;}
}
}
extern "C" int nr_cuda_device_count(){int n=0;return cudaGetDeviceCount(&n)==cudaSuccess?n:0;}
extern "C" int nr_cuda_faceit_batch(const double* in,const uint64_t* states,int jobs,double* out,int* lengths,uint64_t* next){return run(true,in,nullptr,states,jobs,out,lengths,next);}
extern "C" int nr_cuda_dm_batch(const double* in,const int* in_lengths,const uint64_t* states,int jobs,double* out,int* lengths,uint64_t* next){return run(false,in,in_lengths,states,jobs,out,lengths,next);}
