// Numeric round purchase kernel. All ten players use the same path. No RNG,
// no game objects, no persisted mutations. Returns empty on invalid input.
constexpr int BUY_STRIDE=9, BUY_OUT=6;
struct Equipment {
    int money,weapon,armor,utility,kit,saved,role,mode,ct;
    bool spend(int amount) { if(money<amount)return false; money-=amount; return true; }
    void buy(bool pistol) {
        if(!saved){weapon=0;armor=0;kit=0;} utility=0;
        if(pistol){if(mode!=0)armor=spend(650);}
        else if(mode!=0){
            bool force=mode==1;
            if(role==1&&weapon!=3&&money>=5600&&spend(4750))weapon=3;
            else if(weapon==0||weapon==1){
                if(money>=(force?2700:3700)&&spend(2700))weapon=2;
                else if((force||money>=2400)&&spend(1250))weapon=1;
            }
            if(weapon!=0&&!armor)armor=spend(650);
            if(weapon!=0||force){
                int attempts=std::max(0,(role==2?3:2)-utility);
                for(int j=0;j<attempts;++j)if(spend(300))++utility;
                if(ct&&!kit)kit=spend(400);
            }
        }
    }
};
void encode_ints(GDExtensionTypePtr ret,const int32_t *data,int64_t count){
    int64_t err=0;GDExtensionConstTypePtr a[]={&count};int_resize(ret,a,&err,1);
    if(err==0&&count>0)std::copy_n(data,count,int_write(ret,0));
}
bool buy_batch(GDExtensionConstTypePtr arg,int32_t *out){
    if(packed_size(packed_int_size,arg)!=1+10*BUY_STRIDE)return false;
    auto in=packed_int_at(arg,0);if(in[0]<0||in[0]>1)return false;
    auto between=[](int x,int lo,int hi){return x>=lo&&x<=hi;};
    for(int i=0;i<10;++i){
        auto r=in+1+i*BUY_STRIDE;
        if(!between(r[0],0,16000)||!between(r[1],0,3)||!between(r[2],0,1)||!between(r[3],0,7)||!between(r[4],0,1)||!between(r[5],0,1)||!between(r[6],0,2)||!between(r[7],0,2)||!between(r[8],0,1))return false;
        Equipment e{r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]};e.buy(in[0]!=0);
        auto d=out+i*BUY_OUT;d[0]=e.money;d[1]=e.weapon;d[2]=e.armor;d[3]=e.utility;d[4]=e.kit;d[5]=r[0]-e.money;
    }
    return true;
}
void buy_ptrcall(void*,GDExtensionClassInstancePtr,const GDExtensionConstTypePtr *args,GDExtensionTypePtr ret){int32_t out[10*BUY_OUT];bool ok=buy_batch(args[0],out);encode_ints(ret,out,ok?10*BUY_OUT:0);}
void buy_call(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr *args,GDExtensionInt n,GDExtensionVariantPtr ret,GDExtensionCallError *error){
    error->error=GDEXTENSION_CALL_OK;
    if(n!=1){error->error=n<1?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;error->expected=1;return;}
    if(variant_type(args[0])!=GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY){error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;error->argument=0;error->expected=GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY;return;}
    alignas(void*) unsigned char tmp[16];int_array_new(tmp,nullptr);int32_t out[10*BUY_OUT];bool ok=buy_batch(packed_int_ptr(const_cast<void*>(args[0])),out);encode_ints(tmp,out,ok?10*BUY_OUT:0);variant_destroy(ret);from_int_array(ret,tmp);int_array_destroy(tmp);
}
