// Included by native_round.cpp; uses its exact Godot ABI and owning RNG.
// DM v1: NPC-only slice. All events are processed, including directional
// cache first-use, tilt streaks and optional ladder contact counts.
// Input: n, events, total_weight, rank flag, then n rows:
// prefix, weight, power, weapon index, HS chance, tilt, streak, worst.
// Output: n rows of kills/deaths/HS/streak/worst, then n*n contacts if ranked.
namespace nr_dm {
constexpr int MAX_N=64, ROW=8, OUT=5, HEAD=4;
constexpr double ODDS[7][3]={
    {1.0,1.0,1.0},{0.94,0.96,0.98},{1.04,0.95,0.92},
    {0.85,1.55,2.10},{0.68,0.52,0.44},{0.53,0.36,0.23},{0.56,0.29,0.14}};
constexpr double WEIGHTS[3]={0.30,0.50,0.20};
double lerp(double a,double b,double t){return a+(b-a)*t;}
double chance(double a,double b,double contested,int w,int e){
    double gap=a-b;
    double clear=1.0/(1.0+std::exp(-gap/25.0));
    double messy=1.0/(1.0+std::exp(-gap/110.0));
    double base=lerp(clear,messy,contested);
    if(w==e)return base;
    double result=0.0;
    for(int i=0;i<3;++i){
        double adjusted=base*ODDS[w][i];
        result+=WEIGHTS[i]*adjusted/(adjusted+(1.0-base)*ODDS[e][i]);
    }
    return result;
}
bool valid(const double*p,int64_t length){
    if(length<HEAD||!integer(p[0],2,MAX_N)||!integer(p[1],1,1000000)||
       !std::isfinite(p[2])||p[2]<=0||p[2]>1e6||!flag(p[3]))return false;
    int n=int(p[0]);
    if(length!=HEAD+n*ROW||(p[3]&&n<6))return false;
    double sum=0;
    for(int i=0;i<n;++i){
        const double*q=p+HEAD+i*ROW;
        if(!std::isfinite(q[0])||!std::isfinite(q[1])||q[1]<=0||q[1]>1e4||
           !std::isfinite(q[2])||std::abs(q[2])>1e4||!integer(q[3],0,6)||
           !std::isfinite(q[4])||q[4]<0.03||q[4]>0.90||!flag(q[5])||
           !integer(q[6],0,1e9)||!integer(q[7],0,1e9))return false;
        sum+=q[1];
        if(q[0]!=sum)return false;
    }
    return sum==p[2];
}
int upper(const double*prefix,int n,double value){
    return std::min(n-1,int(std::upper_bound(prefix,prefix+n,value)-prefix));
}
void simulate_slice(const double*p,const RoundRng&r,double*out){
    int n=int(p[0]),events=int(p[1]);double total=p[2];bool rank=p[3]!=0;
    const double contested=lerp(0.45,0.55,std::clamp(double(n-2)/18.0,0.0,1.0));
    std::array<double,MAX_N> prefix{},weight{},power{},hs{},remaining{},left{};
    std::array<int,MAX_N> weapon{};
    std::array<bool,MAX_N> tilt{};
    std::array<double,MAX_N*MAX_N> cache;
    std::fill_n(cache.data(),n*n,-1.0);
    std::fill_n(out,n*OUT+(rank?n*n:0),0.0);
    for(int i=0;i<n;++i){
        const double*q=p+HEAD+i*ROW;
        prefix[i]=q[0];weight[i]=q[1];power[i]=q[2];weapon[i]=int(q[3]);hs[i]=q[4];
        tilt[i]=q[5]!=0;out[i*OUT+3]=q[6];out[i*OUT+4]=q[7];
        remaining[i]=total-weight[i];left[i]=prefix[i]-weight[i];
    }
    for(int i=0;i<events;++i){
        int a=upper(prefix.data(),n,r.f()*total);
        double value=r.f()*remaining[a];
        if(value>=left[a])value+=weight[a];
        int b=upper(prefix.data(),n,value);
        if(b==a)b=(a+1)%n;
        int pair=a*n+b;
        if(rank)out[n*OUT+pair]+=1;
        double prob=cache[pair];
        if(prob<0.0){
            prob=chance(power[a],power[b],contested,weapon[a],weapon[b]);
            cache[pair]=prob;cache[b*n+a]=1.0-prob;
        }
        int winner=r.f()<prob?a:b,loser=winner==a?b:a;
        double*w=out+winner*OUT,*l=out+loser*OUT;
        w[0]+=1;l[1]+=1;
        if(tilt[winner])w[3]=0;
        if(tilt[loser]){l[3]+=1;l[4]=std::max(l[4],l[3]);}
        w[2]+=int(r.f()<hs[winner]);
    }
}
}
void call_dm_slice(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr*args,
                   GDExtensionInt argc,GDExtensionVariantPtr ret,GDExtensionCallError*error){
    error->error=GDEXTENSION_CALL_OK;Value result(F64);
    auto finish=[&](){destroy(ret);from_type(F64)(ret,result.ptr());};
    if(argc!=2||type(args[0])!=F64||type(args[1])!=OBJ){finish();return;}
    Value data(F64,args[0]);auto length=size(data.ptr());auto rng=object_from_id(object_id(args[1]));
    if(!rng||!cast(rng,rng_tag)||length<nr_dm::HEAD){finish();return;}
    const double*p=f_index(data.ptr(),0);
    if(!p||!nr_dm::valid(p,length)){finish();return;}
    int n=int(p[0]);int count=n*nr_dm::OUT+(p[3]?n*n:0);
    if(!resize(result.ptr(),count)){finish();return;}
    double* dest=f_write(result.ptr(),0);
    if(!dest){Value empty(F64);destroy(ret);from_type(F64)(ret,empty.ptr());return;}
    nr_dm::simulate_slice(p,RoundRng{rng},dest);
    finish();
}
