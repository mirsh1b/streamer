// Floating point post-round results, with Godot's exact rating rounding.
// A single dense numeric record per player, in scoreboard order.
GDExtensionPtrUtilityFunction engine_snapped;
GDExtensionPtrBuiltInMethod float_resize;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex float_write;
GDExtensionPtrConstructor float_array_new;
GDExtensionPtrDestructor float_array_destroy;
GDExtensionVariantFromTypeConstructorFunc from_float_array;
constexpr int RESULT_H=7, RESULT_STRIDE=7, RESULT_N=RESULT_H+10*RESULT_STRIDE, RESULT_OUT=24;
struct ResultPlayer {double form,kills,deaths,assists,kas,round_kills,round_deaths;};
bool settle_numbers(GDExtensionConstTypePtr input,double *out){
    if(packed_size(array_size,input)!=RESULT_N)return false;
    auto x=array_at(input,0);
    if(!nr_cpu::finite(x,RESULT_N))return false;
    auto int_range=[](double x,double lo,double hi){return x>=lo&&x<=hi&&std::floor(x)==x;};
    if(!int_range(x[0],1,3)||!int_range(x[1],0,1)||!int_range(x[2],1,1000000000)||!int_range(x[5],0,5)||!int_range(x[6],0,5))return false;
    const int version=static_cast<int>(x[0]),winner=static_cast<int>(x[1]);const double rounds=x[2];
    for(int side=0;side<2;++side){
        double delta=version==1?0.85:0.50;
        out[side]=std::clamp(side==winner?x[3+side]*0.75+delta:x[3+side]*0.75-delta,-4.0,4.0);
        out[2+side]=side==winner?std::max(0.0,x[5+side]-1.0):std::min(5.0,x[5+side]+1.0);
    }
    for(int i=0;i<10;++i){
        auto p=x+RESULT_H+i*RESULT_STRIDE;
        for(int j=1;j<7;++j)if(!int_range(p[j],0,1e12))return false;
        ResultPlayer r{p[0],p[1],p[2],p[3],p[4],p[5],p[6]};
        const double momentum_delta=(r.round_kills-r.round_deaths)*(version==1?0.7:(version>=3?0.18:0.48));
        const double momentum_limit=version>=3?3.0:8.0;
        out[4+i*2]=std::clamp(r.form*0.86+momentum_delta,-momentum_limit,momentum_limit);
        double rating=std::clamp(0.29+r.kills/rounds*0.75-r.deaths/rounds*0.32+r.assists/rounds*0.25+std::clamp(r.kas/rounds,0.0,1.0)*0.45,0.25,2.5),step=0.01;
        GDExtensionConstTypePtr args[]={&rating,&step};engine_snapped(&out[5+i*2],args,2);
    }
    return true;
}
void encode_numbers(GDExtensionTypePtr ret,const double *data,int64_t count){int64_t err=0;GDExtensionConstTypePtr args[]={&count};float_resize(ret,args,&err,1);if(err==0&&count>0)std::copy_n(data,count,float_write(ret,0));}
void result_ptrcall(void*,GDExtensionClassInstancePtr,const GDExtensionConstTypePtr *args,GDExtensionTypePtr ret){double out[RESULT_OUT];bool ok=settle_numbers(args[0],out);encode_numbers(ret,out,ok?RESULT_OUT:0);}
void result_call(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr *args,GDExtensionInt n,GDExtensionVariantPtr ret,GDExtensionCallError *error){
    error->error=GDEXTENSION_CALL_OK;
    if(n!=1){error->error=n<1?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;error->expected=1;return;}
    if(variant_type(args[0])!=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY){error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;error->argument=0;error->expected=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY;return;}
    alignas(void*) unsigned char tmp[16];float_array_new(tmp,nullptr);double out[RESULT_OUT];bool ok=settle_numbers(packed_ptr(const_cast<void*>(args[0])),out);encode_numbers(tmp,out,ok?RESULT_OUT:0);variant_destroy(ret);from_float_array(ret,tmp);float_array_destroy(tmp);
}
