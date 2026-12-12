// Exact port of native_faceit_round.gd::_valid. Check every field before
// integer casts or bit shifts, preserving the legacy accepted trace schema.
bool trace_valid(const double *v,int64_t n){
    if(!v||n<13||n>ROUND_TRACE_MAX_VALUES||(n-6)%7!=0)return false;
    if(!nr_cpu::integral(v,static_cast<size_t>(n),-1.0,100.0))return false;
    if(v[0]<0||v[0]>1||v[1]<0||v[1]>3||v[2]<0||v[2]>1)return false;
    if(v[3]<-1||v[3]>4||(v[4]!=-1&&(v[4]<5||v[4]>9)))return false;
    if(v[5]<-1||v[5]>MAX_PLANT_STEP)return false;
    unsigned live=1023;
    int last=-1;
    for(int64_t at=6;at<n;at+=7){
        const int k=int(v[at]),a=int(v[at+1]),b=int(v[at+2]),h=int(v[at+3]),flags=int(v[at+4]);
        if(k<1||k>9||flags<0||flags>31)return false;
        if((k==1||k==2||k==3||k==5)&&(a<0||a>9||!(live&(1u<<a))))return false;
        if(k==8||k==9){
            if(a<0||a>9||b<0||b>9||(a<5)==(b<5)||!(live&(1u<<a))||!(live&(1u<<b)))return false;
            if(h!=-1&&(h<0||h>9||h==a||(h<5)!=(a<5)||!(live&(1u<<h))))return false;
            if(h<0&&(flags&3))return false;
            if(k==8&&(flags&8))return false;
            if(k==8&&(flags&16)&&(flags!=16||h!=-1))return false;
            if(k==9&&(flags&24))return false;
            if((k==8&&(v[at+5]<=0||v[at+5]>=100))||(k==9&&v[at+5]!=0))return false;
            last=-1;continue;
        }
        if(k!=1)continue;
        if(b<0||b>9||(a<5)==(b<5)||!(live&(1u<<b)))return false;
        if(h!=-1&&(h<0||h>9||h==a||(h<5)!=(a<5)||!(live&(1u<<h))))return false;
        if(h<0&&(flags&3))return false;
        if(flags&16)return false;
        if((flags&8)&&(last<0||v[at+6]!=last))return false;
        if(v[at+5]<0||v[at+5]>100)return false;
        live&=~(1u<<b);last=b;
    }
    return true;
}
void call_validate(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr*args,GDExtensionInt argc,GDExtensionVariantPtr ret,GDExtensionCallError*error){
    error->error=GDEXTENSION_CALL_OK;
    int64_t valid=0;
    if(argc==1&&type(args[0])==F64){
        Value data(F64,args[0]);const auto n=size(data.ptr());
        if(n>=13&&n<=ROUND_TRACE_MAX_VALUES)valid=trace_valid(f_index(data.ptr(),0),n)?1:0;
    }
    destroy(ret);from_type(INT)(ret,&valid);
}
