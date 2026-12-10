#include "gdextension_interface.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <limits>
#include <string>
#include <vector>

namespace {
using V=GDExtensionVariantType;
constexpr auto F64=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY;
constexpr auto INT=GDEXTENSION_VARIANT_TYPE_INT;
constexpr auto SN=GDEXTENSION_VARIANT_TYPE_STRING_NAME;
constexpr auto STR=GDEXTENSION_VARIANT_TYPE_STRING;
// Godot 4.7.2, 64-bit standard-precision ABI. No persistent mutable game data.
struct alignas(16) Storage { unsigned char bytes[64]{}; void *ptr(){return bytes;} };
GDExtensionInterfaceGetProcAddress api;
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceVariantGetType type;
GDExtensionInterfaceGetVariantToTypeConstructor to_type;
GDExtensionInterfaceGetVariantFromTypeConstructor from_type;
GDExtensionInterfaceVariantGetPtrConstructor ctor;
GDExtensionInterfaceVariantGetPtrDestructor dtor;
GDExtensionInterfaceStringNameNewWithLatin1Chars name_new;
GDExtensionInterfaceStringNewWithUtf8Chars str_new;
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst f_index;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex f_write;
GDExtensionInterfaceVariantDestroy destroy;
GDExtensionPtrBuiltInMethod f_size,f_resize;
Storage class_name;
bool registered=false;
template<class T>T proc(const char *n){return reinterpret_cast<T>(api(n));}
struct Name {Storage s;explicit Name(const char*n){name_new(s.ptr(),n,false);}~Name(){dtor(SN)(s.ptr());}void*ptr(){return s.ptr();}};
struct Value {Storage s;V t;explicit Value(V k):t(k){ctor(k,0)(s.ptr(),nullptr);}Value(V k,GDExtensionConstVariantPtr v):t(k){to_type(k)(s.ptr(),const_cast<void*>(v));}~Value(){dtor(t)(s.ptr());}void*ptr(){return s.ptr();}};
int64_t size(void*p){int64_t n=0;f_size(p,nullptr,&n,0);return n;}
bool resize(void*p,int64_t n){GDExtensionConstTypePtr a[]={&n};int64_t err=0;f_resize(p,a,&err,1);return err==0&&size(p)==n;}
bool integer(double v,double lo,double hi){return std::isfinite(v)&&v>=lo&&v<=hi&&std::trunc(v)==v;}
bool flag(double v){return v==0||v==1;}
uint32_t append_hash(uint32_t h,const std::string&s){for(unsigned char c:s)h=h*33u+c;return h;}
uint32_t mix(uint32_t x){x=(x^(x>>16))*0x45d9f3bu;x=(x^(x>>16))*0x45d9f3bu;return x^(x>>16);}
int roll(uint32_t h,const std::string&s,int mod){return int(mix(append_hash(h,s))%uint32_t(mod));}
// 0: Exact exhaustive 5v5 balancing, preserving original mask traversal and ties.
bool balance(const double *p,int64_t n,std::vector<double>&out){
    if(n!=20)return false;
    int fixed[10],rest[10],nf=0,nr=0;double total=0;
    for(int i=0;i<10;++i){if(!std::isfinite(p[i])||std::abs(p[i])>1e12||!flag(p[10+i]))return false;total+=p[i];if(p[10+i])fixed[nf++]=i;else rest[nr++]=i;}
    if(nf>5)return false;
    double best=std::numeric_limits<double>::infinity();int chosen=-1;
    for(int mask=0;mask<(1<<nr);++mask){
        int count=nf;for(int j=0;j<nr;++j)count+=(mask>>j)&1;
        if(count!=5)continue;
        double sum=0;for(int j=0;j<nf;++j)sum+=p[fixed[j]];
        for(int j=0;j<nr;++j)if(mask&(1<<j))sum+=p[rest[j]];
        double gap=std::abs(2.0*sum-total);
        if(gap<best){best=gap;chosen=mask;}
    }
    if(chosen<0)return false;
    for(int j=0;j<nf;++j)out.push_back(fixed[j]);
    for(int j=0;j<nr;++j)if(chosen&(1<<j))out.push_back(rest[j]);
    for(int j=0;j<nr;++j)if(!(chosen&(1<<j)))out.push_back(rest[j]);
    return out.size()==10;
}
// 1: Ranked intent only, not availability. Current category and reactions
// supplied by the caller; no mutation, no persistent snapshots of NPC status.
// Header [day,minute], records [Godot String.hash(),category,marathon,chase].
bool ranked(const double*p,int64_t n,std::vector<double>&out){
    if(n<6||(n-2)%4||!integer(p[0],1,10000000)||!integer(p[1],0,1439))return false;
    int day=int(p[0]),minute=int(p[1]);
    const bool weekend=(day%7)>=5; // Tuesday on day 1; Sunday=6, Monday=0.
    const double hour=double(minute)/60.0;
    const double peak=std::exp(-std::pow((hour-19.5)/5.5,2.0));
    const auto daily="/"+std::to_string(day)+"/mode/FACEIT";
    const auto arrival="/"+std::to_string(day)+"/ranked-arrival/"+std::to_string(minute/15);
    const double bases[]={16,20,25,38,35,28,31,24,22,15}; // T1,T2,T3,GRINDER,TALENT,SEMI_PRO,STREAMER,STUDENT,CASUAL,VETERAN
    for(int64_t i=2;i<n;i+=4){
        if(!integer(p[i],0,4294967295.0)||!integer(p[i+1],0,9)||!flag(p[i+2])||!flag(p[i+3]))return false;
        auto h=uint32_t(p[i]);int kind=int(p[i+1]);
        double interest=0.60+0.004*double(roll(h,"/0/mode/FACEIT",101))+0.006*double(roll(h,daily,101));
        double wi=1.0;if(weekend){double base=kind<3?1.25:((kind==3||kind==4||kind==6)?1.45:1.70);wi=base+double((uint64_t(append_hash(h,"/weekend-interest"))*1103515245ull+12345ull)%31ull)/100.0;}
        double chance=bases[kind]*(0.50+0.65*peak)*interest*wi;
        if(p[i+2])chance*=1.6;
        if(p[i+3])chance*=1.35;
        out.push_back(roll(h,arrival,100)<std::clamp(int(std::round(chance)),3,85)?1.0:0.0);
    }
    return true;
}
// 2: Motivation formula only. The live plan flag is supplied each call.
// Header day, records [Godot String.hash(), active plan].
bool motivation(const double*p,int64_t n,std::vector<double>&out){
    if(n<3||(n-1)%2||!integer(p[0],1,10000000))return false;
    int day=int(p[0]);
    for(int64_t i=1;i<n;i+=2){
        if(!integer(p[i],0,4294967295.0)||!flag(p[i+1]))return false;
        auto h=uint32_t(p[i]);int phase=(day+roll(h,"/routine-offset",28))/28;
        double base=0.85+double(roll(h,"/discipline",31))/100.0;
        if(roll(h,"/routine/"+std::to_string(phase),100)<8)base*=0.30;
        if(p[i+1])base*=base>=0.65?1.35:1.05;
        out.push_back(std::clamp(base,0.20,1.55));
    }
    return true;
}
// 3: Exact cached FACEIT round power combination. Immutable terms 0..17;
// dynamic form, variation, condition, morale, cohesion, armor, utility,
// CT flag, meta flag, tactic (0 other,1 balanced,2 fast,3 default), step.
bool powers(const double*p,int64_t n,std::vector<double>&out){
    if(n<29||n%29)return false;
    for(int64_t i=0;i<n;i+=29){const double*t=p+i;
        for(int j=0;j<29;++j)if(!std::isfinite(t[j])||std::abs(t[j])>1e12)return false;
        if(!flag(t[23])||!integer(t[24],0,100)||!flag(t[25])||!flag(t[26])||!integer(t[27],0,3)||!integer(t[28],0,10000))return false;
        double value=t[0]+t[18]+t[19]+t[20]+t[1]+t[21]+t[22]*5.0;
        value+=t[2];value+=t[23]?5.0:0.0;value+=t[24]*2.0;
        value+=t[3];value+=t[4];value+=t[5];value+=t[6];value+=t[24]>0?t[7]:0.0;value+=t[8];
        if(t[25]){value+=t[9];value+=t[10];}value+=t[11];
        if(t[26]){if(t[25])value+=t[12];if(t[27]==1)value+=t[13];else if(t[27]==2&&t[28]<3)value+=t[14];else if(t[27]==3&&t[28]>=3)value+=t[15];}
        if(t[27]==2)value+=t[28]<3?5.0:-4.0;else if(t[27]==3)value+=t[28]<3?-2.0:4.0;
        out.push_back(std::max(8.0,value*t[16]+t[17]));
    }
    return true;
}
void call_compute(void*,GDExtensionClassInstancePtr,const GDExtensionConstVariantPtr*args,GDExtensionInt argc,GDExtensionVariantPtr ret,GDExtensionCallError*error){
    error->error=GDEXTENSION_CALL_OK;Value result(F64);
    auto finish=[&](){destroy(ret);from_type(F64)(ret,result.ptr());};
    if(argc!=2||type(args[0])!=INT||type(args[1])!=F64){finish();return;}
    int64_t op=0;to_type(INT)(&op,const_cast<void*>(args[0]));Value data(F64,args[1]);auto n=size(data.ptr());
    if(n<=0||n>1000000||op<0||op>3){finish();return;}
    const double*p=f_index(data.ptr(),0);std::vector<double>out;out.reserve(size_t(n/2+10));
    bool ok=op==0?balance(p,n,out):op==1?ranked(p,n,out):op==2?motivation(p,n,out):powers(p,n,out);
    if(ok&&!out.empty()&&resize(result.ptr(),int64_t(out.size())))std::copy(out.begin(),out.end(),f_write(result.ptr(),0));
    finish();
}
void init(void*,GDExtensionInitializationLevel level){
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
#define LOAD(var,T,key) var=proc<T>(key);if(!var)return
    LOAD(type,GDExtensionInterfaceVariantGetType,"variant_get_type");
    LOAD(to_type,GDExtensionInterfaceGetVariantToTypeConstructor,"get_variant_to_type_constructor");
    LOAD(from_type,GDExtensionInterfaceGetVariantFromTypeConstructor,"get_variant_from_type_constructor");
    LOAD(ctor,GDExtensionInterfaceVariantGetPtrConstructor,"variant_get_ptr_constructor");
    LOAD(dtor,GDExtensionInterfaceVariantGetPtrDestructor,"variant_get_ptr_destructor");
    LOAD(name_new,GDExtensionInterfaceStringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
    LOAD(str_new,GDExtensionInterfaceStringNewWithUtf8Chars,"string_new_with_utf8_chars");
    LOAD(f_index,GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst,"packed_float64_array_operator_index_const");
    LOAD(f_write,GDExtensionInterfacePackedFloat64ArrayOperatorIndex,"packed_float64_array_operator_index");
    LOAD(destroy,GDExtensionInterfaceVariantDestroy,"variant_destroy");
#undef LOAD
    auto builtin=proc<GDExtensionInterfaceVariantGetPtrBuiltinMethod>("variant_get_ptr_builtin_method");
    auto register_class=proc<GDExtensionInterfaceClassdbRegisterExtensionClass6>("classdb_register_extension_class6");
    auto register_method=proc<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>("classdb_register_extension_class_method");
    if(!builtin||!register_class||!register_method)return;
    Name size_name("size"),resize_name("resize"),parent("RefCounted"),method("compute"),empty(""),out("result"),a0("operation"),a1("inputs");
    f_size=builtin(F64,size_name.ptr(),3173160232);f_resize=builtin(F64,resize_name.ptr(),848867239);
    if(!f_size||!f_resize)return;
    name_new(class_name.ptr(),"NRNativeCoreV1",false);
    GDExtensionClassCreationInfo6 info{};info.is_abstract=true;info.is_exposed=true;info.free_instance_func=[](void*,GDExtensionClassInstancePtr){};
    register_class(library,class_name.ptr(),parent.ptr(),&info);registered=true;
    Storage hint;str_new(hint.ptr(),"");
    auto prop=[&](V t,Name&n){return GDExtensionPropertyInfo{t,n.ptr(),empty.ptr(),0,hint.ptr(),6};};
    GDExtensionPropertyInfo r=prop(F64,out),args[]={prop(INT,a0),prop(F64,a1)};
    GDExtensionClassMethodArgumentMetadata meta[]={GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64,GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE};
    GDExtensionClassMethodInfo mi{};mi.name=method.ptr();mi.call_func=call_compute;mi.method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_STATIC;mi.has_return_value=true;mi.return_value_info=&r;mi.argument_count=2;mi.arguments_info=args;mi.arguments_metadata=meta;
    register_method(library,class_name.ptr(),&mi);dtor(STR)(hint.ptr());
}
void deinit(void*,GDExtensionInitializationLevel level){if(level==GDEXTENSION_INITIALIZATION_SCENE&&registered){proc<GDExtensionInterfaceClassdbUnregisterExtensionClass>("classdb_unregister_extension_class")(library,class_name.ptr());dtor(SN)(class_name.ptr());registered=false;}}
}
#ifdef _WIN32
#define EXPORT __declspec(dllexport)
#else
#define EXPORT __attribute__((visibility("default")))
#endif
extern "C" EXPORT GDExtensionBool nr_native_core_init(GDExtensionInterfaceGetProcAddress p,GDExtensionClassLibraryPtr lib,GDExtensionInitialization*i){api=p;library=lib;i->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;i->userdata=nullptr;i->initialize=init;i->deinitialize=deinit;return true;}
