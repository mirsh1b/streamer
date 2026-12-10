// Native work items use disjoint RNGs and immutable numeric snapshots. The
// main thread waits for all jobs before any trace is published to the world.
GDExtensionInterfacePackedInt64ArrayOperatorIndexConst int64_at;
GDExtensionVariantGetInternalPtrFunc int64_ptr;
GDExtensionPtrBuiltInMethod int64_size;
GDExtensionInterfaceWorkerThreadPoolAddNativeGroupTask native_group;
GDExtensionObjectPtr worker_pool;
GDExtensionMethodBindPtr wait_group, get_rng_state, set_rng_state;
std::thread::id scene_thread;
struct RoundJobs {
    const double *values;
    const int64_t *ids;
    std::vector<Trace> traces;
    RoundJobs(const double *v,const int64_t *i,int n): values(v),ids(i),traces(n) {}
};
void round_job(void *ptr,uint32_t index){auto &j=*static_cast<RoundJobs*>(ptr);j.traces[index].success=combat_data(j.values+size_t(index)*N,j.ids[index],j.traces[index],false,true);}
std::vector<int32_t> combat_batch(GDExtensionConstTypePtr inputs,GDExtensionConstTypePtr rngs,int64_t workers){
    if(std::this_thread::get_id()!=scene_thread)return {};
    int64_t count=packed_size(int64_size,rngs);
    if(count<1||count>128||workers<0||workers>128||packed_size(array_size,inputs)!=count*N)return {};
    auto ids=int64_at(rngs,0); auto input=array_at(inputs,0);
    RoundJobs jobs(input,ids,static_cast<int>(count));
    std::vector<uint64_t> old_states(count);
    for(int i=0;i<count;++i){
        if(std::find(ids,ids+i,ids[i])!=ids+i)return {};
        Trace check; if(!combat_data(input+size_t(i)*N,ids[i],check,true))return {};
        auto obj=get_instance(static_cast<GDObjectInstanceID>(ids[i]));
        object_call(get_rng_state,obj,nullptr,&old_states[i]);
    }
    const int budget=nr_cpu::workers_for(static_cast<int>(count),static_cast<int>(workers));
    if(budget==1){for(int i=0;i<count;++i)round_job(&jobs,i);}
    else{
        EmptyString description;
        auto task=native_group(worker_pool,round_job,&jobs,static_cast<int32_t>(count),budget,true,description.bytes);
        if(task<0)return {};
        GDExtensionConstTypePtr args[]={&task};object_call(wait_group,worker_pool,args,nullptr);
    }
    if(std::any_of(jobs.traces.begin(),jobs.traces.end(),[](const Trace &trace){return !trace.success;})){
        for(int i=0;i<count;++i){auto obj=get_instance(static_cast<GDObjectInstanceID>(ids[i]));if(obj){GDExtensionConstTypePtr args[]={&old_states[i]};object_call(set_rng_state,obj,args,nullptr);}}
        return {};
    }
    size_t length=1+static_cast<size_t>(count);
    for(const auto &trace:jobs.traces)length+=trace.length;
    std::vector<int32_t> out;out.reserve(length);out.push_back(static_cast<int32_t>(count));
    for(const auto &trace:jobs.traces){out.push_back(trace.length);out.insert(out.end(),trace.data,trace.data+trace.length);}
    return out;
}
void batch_ptrcall(void*,GDExtensionClassInstancePtr,const GDExtensionConstTypePtr *args,GDExtensionTypePtr ret){auto out=combat_batch(args[0],args[1],*static_cast<const int64_t*>(args[2]));encode_ints(ret,out.data(),out.size());}
void batch_call(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr *args,GDExtensionInt n,GDExtensionVariantPtr ret,GDExtensionCallError *error){
    error->error=GDEXTENSION_CALL_OK;
    if(n!=3){error->error=n<3?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;error->expected=3;return;}
    const GDExtensionVariantType types[]={GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_PACKED_INT64_ARRAY,GDEXTENSION_VARIANT_TYPE_INT};for(int i=0;i<3;++i)if(variant_type(args[i])!=types[i]){error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;error->argument=i;error->expected=types[i];return;}
    auto out=combat_batch(packed_ptr(const_cast<void*>(args[0])),int64_ptr(const_cast<void*>(args[1])),*static_cast<const int64_t*>(int_ptr(const_cast<void*>(args[2]))));
    alignas(void*) unsigned char tmp[16];int_array_new(tmp,nullptr);encode_ints(tmp,out.data(),out.size());variant_destroy(ret);from_int_array(ret,tmp);int_array_destroy(tmp);
}
