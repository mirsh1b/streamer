// A complete round combat trace. The caller retains the original event and
// career settlement code. All draws use the same Godot RNG object, in order.
// Header: CT, tactics 0/1, balance, emergency, decider, meta, morale[2],
// cohesion[2], chemistry. Each player: 13 mutable values, then 3*(18 terms+contact).
constexpr int H=14, D=17, STRIDE=D+57, N=H+10*STRIDE+200;
constexpr int STATS=11;
GDExtensionInterfaceObjectMethodBindPtrcall object_call;
GDExtensionInterfaceObjectGetInstanceFromId get_instance;
GDExtensionInterfaceObjectCastTo cast_object;
GDExtensionMethodBindPtr rng_float, rng_range;
void *rng_tag;
GDExtensionPtrBuiltInMethod int_resize;
GDExtensionInterfacePackedInt32ArrayOperatorIndex int_write;
GDExtensionPtrConstructor int_array_new;
GDExtensionPtrDestructor int_array_destroy;
GDExtensionVariantFromTypeConstructorFunc from_int_array;
struct Draws {
    GDExtensionObjectPtr rng;
    double f() const { double x=0; object_call(rng_float,rng,nullptr,&x); return x; }
    int range(int lo,int hi) const { int64_t a=lo,b=hi,x=0; GDExtensionConstTypePtr args[]={&a,&b}; object_call(rng_range,rng,args,&x); return static_cast<int>(x); }
};
struct alignas(64) Trace {
    // winner, reason (0 elimination,1 defuse,2 explosion,3 time), planted,
    // clutch indices and count. Each record: kind, actor, victim, helper,
    // flags (utility=1 flash=2 headshot=4 trade=8), assist damage.
    int32_t data[6+32*6+10*STATS+600+3];
    int32_t stats[10][STATS]{};
    int32_t pair[3][100]{};
    int length=0;
    int n=0;
    bool success=false; // Stored with this worker's cache-line-aligned trace.
    void add(int kind,int a=-1,int v=-1,int h=-1,int flags=0,int damage=0) {
        int32_t *p=data+6+6*n++; p[0]=kind;p[1]=a;p[2]=v;p[3]=h;p[4]=flags;p[5]=damage;
    }
};
double chance(double a,double b,int numbers,int version) {
    double exponent=-std::clamp((a-b)/(version==1?30.0:39.0)+static_cast<double>(numbers)*(version==1?0.10:0.065),-8.0,8.0), e=0;
    GDExtensionConstTypePtr args[]={&exponent};engine_exp(&e,args,1);
    return std::clamp(1.0/(1.0+e),0.04,0.96);
}
int pick(const int *ids,int count,const double *weights,double draw) {
    double total=0;for(int j=0;j<count;++j)total+=weights[ids[j]];
    double roll=draw*total;for(int j=0;j<count;++j){roll-=weights[ids[j]];if(roll<=0)return ids[j];}return ids[count-1];
}
int pair_index(int a,int b){return std::min(a,b)*10+std::max(a,b);}
bool combat_data(const double *x,int64_t rng_id,Trace &out,bool validate_only=false,bool prevalidated=false) {
    auto obj=get_instance(static_cast<GDObjectInstanceID>(rng_id));
    if(!obj || !cast_object(obj,rng_tag))return false;
    if(!prevalidated && !nr_cpu::finite(x,N))return false;
    auto flag=[](double z){return z==0.0||z==1.0;};
    auto integral=[](double z,int a,int b){return z>=a&&z<=b&&std::floor(z)==z;};
    if(!prevalidated && (!flag(x[0])||!integral(x[1],0,2)||!integral(x[2],0,2)||!integral(x[3],1,3)||!flag(x[4])||(x[4]&&!flag(x[5]))||!flag(x[6])||!flag(x[11])||!integral(x[12],0,5)||!integral(x[13],0,5)))return false;
    const int ct=static_cast<int>(x[0]),t=1-ct,version=static_cast<int>(x[3]);
    const bool emergency=x[4]!=0,chem=x[11]!=0;
    const int tactic[2]={static_cast<int>(x[1]),static_cast<int>(x[2])};
    const int decider=emergency?static_cast<int>(x[5]):0;
    const double *p[10]; int utility[10],kit[10],weapon[10];
    for(int i=0;i<10;++i){p[i]=x+H+i*STRIDE;const double *r=p[i];if(!prevalidated && (!flag(r[3])||!integral(r[4],0,7)||!flag(r[5])||!integral(r[6],0,3)||!flag(r[7])||r[9]<0||r[9]>1||r[14]<0||r[14]>1||r[15]<0||r[15]>1||r[16]<0||r[16]>1||!integral(r[13],0,16000)))return false;utility[i]=static_cast<int>(r[4]);kit[i]=static_cast<int>(r[5]);weapon[i]=static_cast<int>(r[6]);out.stats[i][8]=static_cast<int>(r[13]);if(!prevalidated)for(int ph=0;ph<3;++ph)if(r[D+ph*19+18]<0)return false;}
    const double *pairs=x+H+10*STRIDE,*weighted=pairs+100;
    if(!prevalidated)for(int j=0;j<100;++j)if(pairs[j]<0||!flag(weighted[j]))return false;
    if(validate_only)return true;
    auto factor=[&](int a,int b){return chem?pairs[a*10+b]:1.0;};
    Draws rng{obj}; int alive[2][5]={{0,1,2,3,4},{5,6,7,8,9}},n[2]={5,5};
    int keys[10],clutch[2]={-1,-1};std::fill_n(keys,10,-1);
    double cached[10]{},power[10]{},contact[10]{};
    int winner=-1,reason=0,plant_step=-1,last_killer=-1,last_loser=-1,last_victim=-1,step=0;bool planted=false;
    while(winner==-1){
        if(n[0]==0||n[1]==0){
            if(n[ct]==0){winner=t;reason=0;}
            else if(planted){int defuser=alive[ct][0];for(int j=0;j<n[ct];++j)if(kit[alive[ct][j]]){defuser=alive[ct][j];break;}if(step-plant_step<=(kit[defuser]?4:3)){winner=ct;reason=1;out.add(2,defuser);}else{winner=t;reason=2;out.add(3);}}
            else {winner=ct;reason=0;}break;
        }
        double plant_chance=std::clamp((tactic[t]==1?0.42:(tactic[t]==2?0.28:0.34))+0.065*static_cast<double>(n[t]-n[ct]),0.08,0.75);
        if(!emergency&&!planted&&step>=2&&rng.f()<plant_chance){planted=true;plant_step=step;int planter=alive[t][n[t]-1];out.add(1,planter);out.stats[planter][8]=std::min(16000,out.stats[planter][8]+300);}
        if(planted&&step-plant_step>=4){winner=t;reason=2;out.add(3);break;}
        if(!emergency&&planted&&n[ct]<=2&&n[t]>=n[ct]+2&&step-plant_step>=2){bool valuable=false;for(int j=0;j<n[ct];++j)if(weapon[alive[ct][j]]>=2)valuable=true;if(valuable&&rng.f()<0.65){for(int j=0;j<n[ct];++j)out.add(4,alive[ct][j]);winner=t;reason=2;out.add(5);break;}}
        if(!emergency&&!planted&&step>=6&&rng.f()<0.25){winner=ct;reason=3;out.add(6);break;}
        for(int s=0;s<2;++s)if(n[s]==1&&n[1-s]>=2)clutch[s]=alive[s][0];
        int ph=step<3?0:(step<4?1:2);
        for(int s=0;s<2;++s)for(int j=0;j<n[s];++j){int i=alive[s][j],key=ph*8+utility[i];const double *r=p[i];if(keys[i]!=key){keys[i]=key;const double *terms=r+D+ph*19;double dyn[11]={r[0],r[1],r[2],x[7+s],x[9+s],r[3],static_cast<double>(utility[i]),static_cast<double>(s==ct),x[6],static_cast<double>(tactic[s]),static_cast<double>(step)};cached[i]=round_power(terms,dyn);contact[i]=terms[18];}power[i]=cached[i];if(n[s]==1)power[i]+=r[10]*0.12;}
        int first=pick(alive[0],n[0],contact,rng.f());int second=pick(alive[1],n[1],contact,rng.f());
        double c=chance(power[first],power[second],n[0]-n[1],version);int killer=rng.f()<c?first:second,victim=killer==first?second:first;bool trade=false;
        if(last_killer>=0&&last_loser>=0&&n[last_loser]>0&&std::find(alive[1-last_loser],alive[1-last_loser]+n[1-last_loser],last_killer)!=alive[1-last_loser]+n[1-last_loser]){
            double tf=1.0;if(chem){double sum=0;for(int j=0;j<n[last_loser];++j)sum+=factor(last_victim,alive[last_loser][j]);tf=sum/static_cast<double>(n[last_loser]);}
            double tc=std::clamp((0.07+x[9+last_loser]*0.17+p[alive[last_loser][0]][11]*0.0015)*std::min(1.0,static_cast<double>(n[last_loser])/3.0),0.03,0.42);
            if(rng.f()<tc*tf){double weights[10];std::copy_n(contact,10,weights);if(chem)for(int j=0;j<n[last_loser];++j){int i=alive[last_loser][j];weights[i]*=factor(last_victim,i);}int trader=pick(alive[last_loser],n[last_loser],weights,rng.f());double ret=chance(power[trader],power[last_killer],n[last_loser]-n[1-last_loser],version);if(rng.f()<std::clamp(ret*p[last_killer][12],0.03,0.97)){killer=trader;victim=last_killer;trade=true;}}
        }
        if(emergency){killer=decider==0?first:second;victim=decider==0?second:first;trade=false;}
        int attacking=killer>=5,defending=1-attacking,helper=-1,damage=0;bool use=false,flash=false;
        if(version>=3){
            int candidates[5],cn=0; double quality=0.0,weights[10]{};
            for(int j=0;j<n[attacking];++j){int i=alive[attacking][j];if(i==killer)continue;candidates[cn++]=i;quality+=p[i][14];}
            if(cn>0 && rng.f()<std::clamp(0.20+0.12*(quality/static_cast<double>(cn))+0.035*static_cast<double>(cn-1)+0.04*x[9+attacking]+(trade?0.02:0.0),0.0,0.46)){
                for(int j=0;j<cn;++j){int i=candidates[j];weights[i]=(0.65+0.60*p[i][14])*(p[i][7]!=0&&utility[i]>0?1.35:1.0)*factor(killer,i);}
                helper=pick(candidates,cn,weights,rng.f());
                use=utility[helper]>0&&rng.f()<p[helper][15];
                if(use){--utility[helper];flash=rng.f()<p[helper][16];}
            }
        }else{
        for(int j=0;j<n[attacking];++j){int i=alive[attacking][j];if(i!=killer&&utility[i]>0&&rng.f()<p[i][8]*factor(killer,i)){helper=i;--utility[i];use=true;flash=p[i][7]!=0||rng.f()<0.35;break;}}
        if(helper==-1&&n[attacking]>1&&rng.f()<0.31){int candidates[5],cn=0;double weights[10];std::fill_n(weights,10,1.0);bool w=false;for(int j=0;j<n[attacking];++j){int i=alive[attacking][j];if(i==killer)continue;candidates[cn++]=i;if(chem){weights[i]=factor(killer,i);w=w||weighted[killer*10+i]!=0;}}helper=w?pick(candidates,cn,weights,rng.f()):candidates[rng.range(0,cn-1)];}
        }
        if(helper>=0)damage=flash?0:(version>=3?rng.range(41,65):rng.range(22,38));
        bool hs=rng.f()<p[killer][9];out.add(7,killer,victim,helper,int(use)|int(flash)*2|int(hs)*4|int(trade)*8,damage);
        if(trade&&last_victim>=0){out.stats[last_victim][7]=1;++out.pair[1][pair_index(killer,last_victim)];}
        if(helper>=0){++out.stats[helper][2];out.stats[helper][3]+=damage;++out.pair[2][pair_index(killer,helper)];}
        ++out.stats[killer][0];++out.stats[victim][1];out.stats[killer][3]+=100-damage;out.stats[killer][4]+=hs;
        for(int j=0;j<n[defending];++j)if(alive[defending][j]!=victim)++out.pair[0][pair_index(victim,alive[defending][j])];
        out.stats[killer][8]=std::min(16000,out.stats[killer][8]+(weapon[killer]==3?100:(weapon[killer]==1?600:300)));
        auto it=std::find(alive[defending],alive[defending]+n[defending],victim);std::move(it+1,alive[defending]+n[defending],it);--n[defending];
        last_killer=killer;last_loser=defending;last_victim=victim;++step;
    }
    out.data[0]=winner;out.data[1]=reason;out.data[2]=planted;out.data[3]=clutch[0];out.data[4]=clutch[1];out.data[5]=out.n;
    int cursor=6+6*out.n;
    for(int i=0;i<10;++i){
        auto &d=out.stats[i];int side=i>=5;
        int streak=side==winner?std::max(0,static_cast<int>(x[12+side])-1):std::min(5,static_cast<int>(x[12+side])+1);
        int reward=side==winner?((reason==1||reason==2||(winner==t&&planted&&reason==0))?3500:3250):1400+500*std::max(0,streak-1);
        if(side==t&&side!=winner&&planted)reward+=800;
        d[5]=d[0]>=2;d[6]=d[0]>0||d[2]>0||d[1]==0||d[7]||(clutch[side]==i&&winner==side);
        d[9]=utility[i];d[10]=(side==t&&side!=winner&&reason==3&&d[1]==0)?0:reward;
        d[8]=std::min(16000,d[8]+d[10]);
        for(int j=0;j<STATS;++j)out.data[cursor++]=d[j];
    }
    for(int k=0;k<3;++k){int count_pos=cursor++;int count=0;for(int j=0;j<100;++j)if(out.pair[k][j]){out.data[cursor++]=j;out.data[cursor++]=out.pair[k][j];++count;}out.data[count_pos]=count;}
    out.length=cursor;
    return true;
}
bool combat(GDExtensionConstTypePtr input,int64_t rng_id,Trace &out) {
    return packed_size(array_size,input)==N && combat_data(array_at(input,0),rng_id,out);
}
void encode_trace(GDExtensionTypePtr ret,const Trace &trace,bool ok){int64_t count=ok?trace.length:0,err=0;GDExtensionConstTypePtr a[]={&count};int_resize(ret,a,&err,1);if(err==0&&count>0)std::copy_n(trace.data,count,int_write(ret,0));}
void combat_ptrcall(void*,GDExtensionClassInstancePtr,const GDExtensionConstTypePtr *args,GDExtensionTypePtr ret){Trace t;bool ok=combat(args[0],*static_cast<const int64_t*>(args[1]),t);encode_trace(ret,t,ok);}
void combat_call(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr *args,GDExtensionInt n,GDExtensionVariantPtr ret,GDExtensionCallError *error){
    error->error=GDEXTENSION_CALL_OK;
    if(n!=2){error->error=n<2?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;error->expected=2;return;}
    const GDExtensionVariantType types[]={GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_INT};for(int i=0;i<2;++i)if(variant_type(args[i])!=types[i]){error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;error->argument=i;error->expected=types[i];return;}
    Trace t;bool ok=combat(packed_ptr(const_cast<void*>(args[0])),*static_cast<const int64_t*>(int_ptr(const_cast<void*>(args[1]))),t);
    alignas(void*) unsigned char tmp[16];int_array_new(tmp,nullptr);encode_trace(tmp,t,ok);variant_destroy(ret);from_int_array(ret,tmp);int_array_destroy(tmp);
}
