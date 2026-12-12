// Optional, statically linked CUDA candidate backend for the native round ABI.
// Included inside native_round.cpp's anonymous namespace, after CPU validators.
// All Godot values are read/written on the calling thread. The scheduler only
// receives detached numeric data, never a Variant, Object or RNG instance.
#ifdef NR_CUDA_BRIDGE
enum CudaOp {CUDA_MODE=0,CUDA_OFFER,CUDA_OBSERVE,CUDA_PRESSURE,CUDA_METRICS,CUDA_OFFER_WAVE,CUDA_OBSERVE_WAVE,CUDA_REJECT,CUDA_AVAILABLE,CUDA_WAVE_CAPACITY};
int cuda_ops[]={CUDA_MODE,CUDA_OFFER,CUDA_OBSERVE,CUDA_PRESSURE,CUDA_METRICS,CUDA_OFFER_WAVE,CUDA_OBSERVE_WAVE,CUDA_REJECT,CUDA_AVAILABLE,CUDA_WAVE_CAPACITY};

bool cuda_state(const double*p,uint64_t&state){
    if(!integer(p[0],0,4294967295.0)||!integer(p[1],0,4294967295.0))return false;
    state=uint64_t(p[0])|(uint64_t(p[1])<<32);
    return true;
}
void cuda_state_out(double*p,uint64_t state){
    p[0]=double(uint32_t(state));p[1]=double(uint32_t(state>>32));
}
// Packed waves carry no Godot objects and preserve slot order across fallback.
void cuda_wave(int op,const double*p,int64_t n,Value&result){
    if(n<2||!integer(p[0],0,1)||!integer(p[1],1,p[0]==0?NR_CUDA_FACEIT_WAVE_MAX:NR_CUDA_DM_WAVE_MAX))return;
    const int kind=int(p[0]), count=int(p[1]), is=kind==0?934:516, os=kind==0?384:4416;
    const bool observe=op==CUDA_OBSERVE_WAVE;
    std::vector<double> inputs(size_t(count)*is), outputs(size_t(count)*os);
    std::array<int,NR_CUDA_FACEIT_WAVE_MAX> lengths{},out_lengths{};
    std::array<uint64_t,NR_CUDA_FACEIT_WAVE_MAX> states{},next{},times{};
    int64_t cursor=2;
    for(int i=0;i<count;++i){
        const int header=observe?7:3;
        if(n-cursor<header||!cuda_state(p+cursor,states[i]))return;
        if(observe){
            if(!cuda_state(p+cursor+2,next[i])||!integer(p[cursor+4],1,1000000000)||
               !integer(p[cursor+5],1,is)||!integer(p[cursor+6],1,os))return;
            times[i]=uint64_t(p[cursor+4]);lengths[i]=int(p[cursor+5]);out_lengths[i]=int(p[cursor+6]);
        }else{
            if(!integer(p[cursor+2],1,is))return;
            lengths[i]=int(p[cursor+2]);
        }
        cursor+=header;
        if(n-cursor<int64_t(lengths[i])+out_lengths[i])return;
        const double*input=p+cursor;
        if(!(kind==0?round_input(input,lengths[i]):nr_dm::valid(input,lengths[i])))return;
        std::copy_n(input,lengths[i],inputs.data()+size_t(i)*is);cursor+=lengths[i];
        if(observe){
            if(kind==0&&!trace_valid(p+cursor,out_lengths[i]))return;
            std::copy_n(p+cursor,out_lengths[i],outputs.data()+size_t(i)*os);cursor+=out_lengths[i];
        }
    }
    if(cursor!=n)return;
    if(observe){
        nr_hybrid_observe_wave(kind,inputs.data(),lengths.data(),states.data(),outputs.data(),out_lengths.data(),next.data(),times.data(),count);
        return;
    }
    nr_hybrid_offer_wave(kind,inputs.data(),lengths.data(),states.data(),count,outputs.data(),out_lengths.data(),next.data());
    int total=1+3*count;
    for(int i=0;i<count;++i){
        if(out_lengths[i]<0||out_lengths[i]>os||(kind==0&&out_lengths[i]&&!trace_valid(outputs.data()+size_t(i)*os,out_lengths[i]))){
            nr_hybrid_quarantine(kind);return;
        }
        total+=out_lengths[i];
    }
    if(!resize(result.ptr(),total))return;
    double*q=f_write(result.ptr(),0);if(!q)return;q[0]=count;int pos=1;
    for(int i=0;i<count;++i){
        q[pos++]=out_lengths[i];cuda_state_out(q+pos,out_lengths[i]?next[i]:0);pos+=2;
        std::copy_n(outputs.data()+size_t(i)*os,out_lengths[i],q+pos);pos+=out_lengths[i];
    }
}
void call_cuda(void*userdata,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr*args,
               GDExtensionInt argc,GDExtensionVariantPtr ret,GDExtensionCallError*error){
    error->error=GDEXTENSION_CALL_OK;Value result(F64);
    auto finish=[&](){destroy(ret);from_type(F64)(ret,result.ptr());};
    if(!userdata||argc!=1||type(args[0])!=F64){finish();return;}
    Value data(F64,args[0]);const auto n=size(data.ptr());
    if(n<0||n>350000){finish();return;}
    const double*p=n?f_index(data.ptr(),0):nullptr;
    if(n&&!p){finish();return;}
    const int op=*static_cast<int*>(userdata);
    if(op==CUDA_OFFER_WAVE||op==CUDA_OBSERVE_WAVE){
        try{cuda_wave(op,p,n,result);}catch(...){/* CPU remains authoritative */}
    }else if(op==CUDA_WAVE_CAPACITY&&n==1&&integer(p[0],0,1)){
        if(resize(result.ptr(),1)){
            if(double*q=f_write(result.ptr(),0))q[0]=p[0]==0?NR_CUDA_FACEIT_WAVE_MAX:NR_CUDA_DM_WAVE_MAX;
        }
    }else if(op==CUDA_AVAILABLE&&n==1&&integer(p[0],0,1)){
        if(resize(result.ptr(),1)){
            if(double*q=f_write(result.ptr(),0))q[0]=nr_hybrid_available(int(p[0]));
        }
    }else if(op==CUDA_REJECT&&n==1&&integer(p[0],0,1)){
        nr_hybrid_quarantine(int(p[0]));
    }else if(n>5000){
        finish();return;
    }else if(op==CUDA_MODE&&(n==0||(n==1&&integer(p[0],1,65536)))){
        if(n==1)nr_hybrid_configure_cpu_workers(int(p[0]));
        if(resize(result.ptr(),1)){
            if(double*q=f_write(result.ptr(),0))q[0]=nr_hybrid_mode();
        }
    }else if(op==CUDA_PRESSURE&&n==1&&flag(p[0])){
        nr_hybrid_pressure(int(p[0]));
    }else if(op==CUDA_METRICS&&n==0){
        uint64_t counters[30]{};
        if(nr_hybrid_metrics(counters,30)==0&&resize(result.ptr(),30))
            for(int i=0;i<30;++i)f_write(result.ptr(),i)[0]=double(counters[i]);
    }else if(op==CUDA_OFFER&&n>=3&&integer(p[0],0,1)){
        const int kind=int(p[0]);uint64_t state=0,next=0;
        const int input_len=int(n)-3;
        const bool valid=kind==0?round_input(p+3,input_len):
            input_len<=516&&nr_dm::valid(p+3,input_len);
        if(valid&&cuda_state(p+1,state)){
            std::array<double,4416> out{};int length=0;
            if(nr_hybrid_offer(kind,p+3,input_len,state,out.data(),int(out.size()),&length,&next)==1&&
               length>0&&length<=int(out.size())&&
               (kind!=0||trace_valid(out.data(),length))&&resize(result.ptr(),length+2)){
                double*q=f_write(result.ptr(),0);cuda_state_out(q,next);
                std::copy_n(out.data(),length,q+2);
            }
        }
    }else if(op==CUDA_OBSERVE&&n>=7&&integer(p[0],0,1)&&integer(p[5],1,1000000000)&&integer(p[6],1,934)){
        const int kind=int(p[0]),input_len=int(p[6]);
        if(n>7+input_len){
            const int output_len=int(n)-7-input_len;
            uint64_t state=0,next=0;
            const double*input=p+7,*reference=input+input_len;
            const bool valid=kind==0?round_input(input,input_len)&&trace_valid(reference,output_len):
                input_len<=516&&output_len<=4416&&nr_dm::valid(input,input_len);
            if(valid&&cuda_state(p+1,state)&&cuda_state(p+3,next))
                nr_hybrid_observe(kind,input,input_len,state,reference,output_len,next,uint64_t(p[5]));
        }
    }
    finish();
}
#endif
