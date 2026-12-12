#include "hybrid_scheduler.h"
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <memory>
#include <mutex>
#include <thread>
#include <vector>

namespace {
using Clock=std::chrono::steady_clock;
using Micros=std::chrono::microseconds;
constexpr int MAX_QUEUE=256, MAX_BATCH=64, FACE_IN=934, FACE_OUT=384, DM_IN=516, DM_OUT=4416;
constexpr uint64_t MIN_PARITY=128;
constexpr auto COLLECT=std::chrono::milliseconds(2);
constexpr auto DEADLINE=std::chrono::milliseconds(35);
constexpr int MIN_BATCH[2]={8,4};
constexpr int BIN_COUNT=7;

int configured_mode(){
    const char* mode=std::getenv("NR_CUDA_MODE");
    if(!mode)return 0;
    if(std::strcmp(mode,"shadow")==0)return 1;
    if(std::strcmp(mode,"hybrid")==0){
#ifdef NR_CUDA_QUALIFIED
        return 2;
#else
        // Explicit hybrid request on unqualified build means compare only.
        return 1;
#endif
    }
    return 0;
}
int bin_for(int n){int b=0;while(n>1&&b<BIN_COUNT-1){n/=2;++b;}return b;}
double ewma(double old,double now){return old==0.0?now:old*0.85+now*0.15;}
struct Timing {
    double cpu_us=0.0,gpu_us=0.0;
    uint64_t samples=0;
};
struct Counters {
    uint64_t observed=0,matched=0,mismatch=0,dropped=0,offered=0,accepted=0,fallback=0,batches=0,jobs=0;
    double cpu_mean=0.0,gpu_mean=0.0;
    bool quarantine=false;
    std::array<Timing,BIN_COUNT> by_size{};
};
struct Job {
    int kind=0;
    bool shadow=false;
    std::vector<double> input,reference,result;
    uint64_t state=0,ref_state=0,next=0,cpu_us=0;
    bool done=false,ok=false,abandoned=false;
    std::mutex lock;
    std::condition_variable ready;
};
using JobPtr=std::shared_ptr<Job>;
bool valid_input(int kind,int len){
    return kind==0?len==FACE_IN:kind==1&&len>=20&&len<=DM_IN;
}
bool valid_output(int kind,int len){
    return kind==0?len>=13&&len<=FACE_OUT&&(len-6)%7==0:
           kind==1&&len>=10&&len<=DM_OUT;
}

class Scheduler {
    std::mutex lock_;
    std::condition_variable work_;
    std::deque<JobPtr> queue_;
    std::array<Counters,2> stats_{};
    std::thread worker_;
    bool stopping_=false,pressure_=false,unavailable_=false;
    const int mode_=configured_mode();
    const unsigned cpu_workers_=std::max(1u,std::thread::hardware_concurrency()>2?
        std::thread::hardware_concurrency()-2:1u);
    std::array<uint64_t,4> memory_{};
    bool enqueue(const JobPtr& j){
        if(stopping_||unavailable_||pressure_||stats_[j->kind].quarantine||queue_.size()>=MAX_QUEUE)return false;
        if(!worker_.joinable()){
            try{worker_=std::thread([this]{loop();});}
            catch(...){unavailable_=true;return false;}
        }
        queue_.push_back(j);work_.notify_one();return true;
    }
    // Always compare at the actual batch size. Conservative CPU estimate
    // includes independent workers; a large sequential CPU sum is not fair.
    bool profitable(int kind,int count) const {
        const auto& c=stats_[kind];
        const auto& t=c.by_size[bin_for(count)];
        if(count<MIN_BATCH[kind]||t.samples<4||c.matched<MIN_PARITY||c.quarantine)return false;
        const double cpu=t.cpu_us*std::ceil(double(count)/double(cpu_workers_));
        return t.gpu_us+double(std::chrono::duration_cast<Micros>(COLLECT).count())<cpu*0.85;
    }
    bool can_offer(int kind) const{
        const auto& c=stats_[kind];
        if(mode_!=2||stopping_||unavailable_||pressure_||c.quarantine||c.matched<MIN_PARITY)return false;
        for(int i=MIN_BATCH[kind];i<=MAX_BATCH;i*=2)if(profitable(kind,i))return true;
        return false;
    }
    static void complete(const JobPtr&j,bool ok,const double*p=nullptr,int len=0,uint64_t state=0){
        std::lock_guard<std::mutex> g(j->lock);
        if(j->abandoned)return;
        if(ok){j->result.assign(p,p+len);j->next=state;}
        j->ok=ok;j->done=true;j->ready.notify_one();
    }
    void reject(const std::vector<JobPtr>& batch){
        for(const auto& j:batch)if(!j->shadow)complete(j,false);
    }
    void execute(const std::vector<JobPtr>& batch){
        if(batch.empty())return;
        const int kind=batch.front()->kind,n=int(batch.size());
        const bool shadow=batch.front()->shadow;
        // A renderer-pressure event may arrive during the collection window.
        bool permitted=false;
        {
            std::lock_guard<std::mutex> g(lock_);
            permitted=!stopping_&&!unavailable_&&!pressure_&&!stats_[kind].quarantine&&
                      (shadow||profitable(kind,n));
            if(!permitted&&shadow)stats_[kind].dropped+=batch.size();
        }
        if(!permitted){reject(batch);return;}
        const int in_stride=kind==0?FACE_IN:DM_IN,out_stride=kind==0?FACE_OUT:DM_OUT;
        std::vector<double> inputs(size_t(n)*in_stride,0.0),outputs(size_t(n)*out_stride);
        std::vector<int> input_lengths(n),lengths(n);
        std::vector<uint64_t> states(n),next(n);
        double sum_cpu=0.0;
        for(int i=0;i<n;++i){
            const auto& j=batch[i];
            std::copy(j->input.begin(),j->input.end(),inputs.begin()+size_t(i)*in_stride);
            states[i]=j->state;input_lengths[i]=int(j->input.size());sum_cpu+=double(j->cpu_us);
        }
        const auto before=Clock::now();
        const int rc=kind==0?
            nr_cuda_faceit_batch(inputs.data(),states.data(),n,outputs.data(),lengths.data(),next.data()):
            nr_cuda_dm_batch(inputs.data(),input_lengths.data(),states.data(),n,outputs.data(),lengths.data(),next.data());
        const double gpu_us=double(std::chrono::duration_cast<Micros>(Clock::now()-before).count());
        std::array<uint64_t,4> memory{};
        nr_cuda_memory_stats(memory.data(),int(memory.size()));
        bool consistent=rc==0;
        uint64_t equal=0,mismatch=0;
        if(consistent&&shadow){
            for(int i=0;i<n;++i){
                const auto& j=batch[i];const double* p=outputs.data()+size_t(i)*out_stride;
                const bool match=lengths[i]==int(j->reference.size())&&next[i]==j->ref_state&&
                    std::equal(j->reference.begin(),j->reference.end(),p);
                if(match)++equal;else ++mismatch;
            }
        }
        {
            std::lock_guard<std::mutex> g(lock_);
            auto& c=stats_[kind];
            memory_=memory;++c.batches;c.jobs+=n;
            c.gpu_mean=ewma(c.gpu_mean,gpu_us);
            if(!consistent){c.quarantine=true;}
            if(shadow){
                c.matched+=equal;c.mismatch+=mismatch;
                if(mismatch)c.quarantine=true;
                if(consistent&&!mismatch){
                    auto& t=c.by_size[bin_for(n)];
                    t.cpu_us=ewma(t.cpu_us,sum_cpu/n);t.gpu_us=ewma(t.gpu_us,gpu_us);++t.samples;
                    c.cpu_mean=ewma(c.cpu_mean,sum_cpu/n);
                }
            }
            // If renderer pressure or a shutdown arrived meanwhile, do not
            // publish candidates. All callers still own untouched RNG states.
            if(stopping_||pressure_||c.quarantine)consistent=false;
        }
        if(!shadow)for(int i=0;i<n;++i){
            const double*p=outputs.data()+size_t(i)*out_stride;
            const bool ok=consistent&&valid_output(kind,lengths[i])&&lengths[i]<=out_stride;
            complete(batch[i],ok,p,ok?lengths[i]:0,next[i]);
        }
    }
    void loop(){
        // Only this thread creates CUDA contexts, buffers and streams.
        if(nr_cuda_abi_version()!=2||nr_cuda_device_count()<=0){
            std::deque<JobPtr> pending;
            {
                std::lock_guard<std::mutex> g(lock_);
                unavailable_=true;pending.swap(queue_);
                for(const auto& j:pending)if(j->shadow)++stats_[j->kind].dropped;
            }
            for(const auto& j:pending)if(!j->shadow)complete(j,false);
            return;
        }
        for(;;){
            std::vector<JobPtr> batch;
            {
                std::unique_lock<std::mutex> g(lock_);
                work_.wait(g,[this]{return stopping_||!queue_.empty();});
                if(stopping_&&queue_.empty())break;
                if(stopping_){
                    // Drain without starting new GPU work.
                    while(!queue_.empty()){batch.push_back(queue_.front());queue_.pop_front();}
                }else{
                    const auto until=Clock::now()+COLLECT;
                    const int kind=queue_.front()->kind;const bool shadow=queue_.front()->shadow;
                    auto gather=[&]{
                        for(auto it=queue_.begin();it!=queue_.end()&&batch.size()<MAX_BATCH;){
                            if((*it)->kind==kind&&(*it)->shadow==shadow){
                                batch.push_back(*it);it=queue_.erase(it);
                            }else ++it;
                        }
                    };
                    gather();
                    while(batch.size()<MAX_BATCH&&!stopping_&&!pressure_&&Clock::now()<until){
                        work_.wait_until(g,until);gather();
                    }
                }
            }
            try{
                if(!batch.empty()){
                    // Remove requests already abandoned by timed-out callers.
                    batch.erase(std::remove_if(batch.begin(),batch.end(),[](const JobPtr&j){
                        std::lock_guard<std::mutex> g(j->lock);return j->abandoned;
                    }),batch.end());
                    execute(batch);
                }
            }catch(...){
                {std::lock_guard<std::mutex> g(lock_);if(!batch.empty())stats_[batch.front()->kind].quarantine=true;}
                reject(batch);
            }
        }
        nr_cuda_release();
    }
public:
    ~Scheduler(){shutdown();}
    int mode() const{return mode_;}
    int observe(int kind,const double*input,int len,uint64_t state,const double*ref,int ref_len,uint64_t next,uint64_t cpu_us){
        if(mode_==0||!input||!ref||!valid_input(kind,len)||!valid_output(kind,ref_len))return 0;
        auto j=std::make_shared<Job>();j->kind=kind;j->shadow=true;
        j->input.assign(input,input+len);j->reference.assign(ref,ref+ref_len);
        j->state=state;j->ref_state=next;j->cpu_us=std::max(uint64_t(1),cpu_us);
        std::lock_guard<std::mutex> g(lock_);
        ++stats_[kind].observed;
        if(!enqueue(j)){++stats_[kind].dropped;return 0;}return 1;
    }
    int offer(int kind,const double*input,int len,uint64_t state,double*out,int capacity,int*length,uint64_t*next){
        if(mode_!=2||!input||!out||!length||!next||!valid_input(kind,len)||capacity<(kind==0?FACE_OUT:DM_OUT))return 0;
        JobPtr j;
        {
            std::lock_guard<std::mutex> g(lock_);
            ++stats_[kind].offered;
            if(!can_offer(kind)){++stats_[kind].fallback;return 0;}
            j=std::make_shared<Job>();j->kind=kind;j->input.assign(input,input+len);j->state=state;
            if(!enqueue(j)){++stats_[kind].fallback;return 0;}
        }
        bool ok=false;
        {
            std::unique_lock<std::mutex> g(j->lock);
            if(!j->ready.wait_for(g,DEADLINE,[&]{return j->done;}))j->abandoned=true;
            else if(j->ok&&j->result.size()<=size_t(capacity)){
                std::copy(j->result.begin(),j->result.end(),out);
                *length=int(j->result.size());*next=j->next;ok=true;
            }
        }
        {std::lock_guard<std::mutex> g(lock_);if(ok)++stats_[kind].accepted;else ++stats_[kind].fallback;}
        return ok?1:0;
    }
    void pressure(int busy){
        std::lock_guard<std::mutex> g(lock_);pressure_=busy!=0;work_.notify_one();
    }
    int metrics(uint64_t*out,int count){
        if(!out||count<30)return 1;
        std::lock_guard<std::mutex> g(lock_);
        for(int i=0;i<2;++i){
            const auto& c=stats_[i];
            uint64_t row[]={c.observed,c.matched,c.mismatch,c.dropped,c.offered,c.accepted,c.fallback,
                c.batches,c.jobs,uint64_t(c.cpu_mean),uint64_t(c.gpu_mean),uint64_t(c.quarantine||unavailable_)};
            std::copy(row,row+12,out+i*12);
        }
        out[24]=queue_.size();out[25]=pressure_;
        std::copy(memory_.begin(),memory_.end(),out+26);return 0;
    }
    void shutdown(){
        std::deque<JobPtr> pending;
        {
            std::lock_guard<std::mutex> g(lock_);
            if(stopping_)return;
            stopping_=true;pending.swap(queue_);work_.notify_all();
        }
        for(const auto&j:pending)if(!j->shadow)complete(j,false);
        if(worker_.joinable())worker_.join();
    }
};
Scheduler& scheduler(){static Scheduler instance;return instance;}
}
extern "C" int nr_hybrid_mode(){return scheduler().mode();}
extern "C" int nr_hybrid_observe(int k,const double*p,int n,uint64_t s,const double*r,int m,uint64_t t,uint64_t us){
    try{return scheduler().observe(k,p,n,s,r,m,t,us);}catch(...){return 0;}
}
extern "C" int nr_hybrid_offer(int k,const double*p,int n,uint64_t s,double*out,int cap,int*len,uint64_t*next){
    try{return scheduler().offer(k,p,n,s,out,cap,len,next);}catch(...){return 0;}
}
extern "C" void nr_hybrid_pressure(int busy){scheduler().pressure(busy);}
extern "C" int nr_hybrid_metrics(uint64_t*out,int n){return scheduler().metrics(out,n);}
extern "C" void nr_hybrid_shutdown(){scheduler().shutdown();}
