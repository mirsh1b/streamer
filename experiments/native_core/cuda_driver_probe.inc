// Optional driver-only capability probe. No CUDA toolkit dependency and
// no kernel or game simulation. The GPU coordinator owns compute contexts.
#pragma once
#include <array>
#include <cstring>
#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#elif defined(__linux__)
#include <dlfcn.h>
#endif

namespace nr_cuda_probe {
#if defined(_WIN32) || defined(__linux__)
class Driver {
#if defined(_WIN32)
    HMODULE handle_=LoadLibraryExW(L"nvcuda.dll",nullptr,LOAD_LIBRARY_SEARCH_SYSTEM32);
#else
    void* handle_=dlopen("libcuda.so.1",RTLD_NOW|RTLD_LOCAL);
#endif
public:
    Driver()=default;
    Driver(const Driver&)=delete;
    Driver& operator=(const Driver&)=delete;
    ~Driver(){
        if(handle_){
#if defined(_WIN32)
            FreeLibrary(handle_);
#else
            dlclose(handle_);
#endif
        }
    }
    template<class T> T symbol(const char* name) const {
        T result=nullptr;
        if(!handle_)return result;
#if defined(_WIN32)
        auto address=GetProcAddress(handle_,name);
#else
        auto address=dlsym(handle_,name);
#endif
        static_assert(sizeof(result)==sizeof(address),"Unsupported driver function pointer ABI");
        std::memcpy(&result,&address,sizeof(result));
        return result;
    }
};
#endif
// [driver API version, ordinal, major, minor, SM count, ...].
// CUDA's stable driver ABI uses these numeric attribute identifiers.
inline int enumerate(std::array<double,257>& out){
#if defined(_WIN32) || defined(__linux__)
    Driver lib;
    // Windows x86-64 uses a single calling convention.
    const auto init=lib.symbol<int(*)(unsigned)>("cuInit");
    const auto version=lib.symbol<int(*)(int*)>("cuDriverGetVersion");
    const auto count=lib.symbol<int(*)(int*)>("cuDeviceGetCount");
    const auto get=lib.symbol<int(*)(int*,int)>("cuDeviceGet");
    const auto attr=lib.symbol<int(*)(int*,int,int)>("cuDeviceGetAttribute");
    int driver=0,n=0;
    if(!init||!version||!count||!get||!attr||init(0)!=0||version(&driver)!=0||driver<=0||count(&n)!=0||n<=0)return 0;
    out[0]=driver;int length=1;
    for(int i=0;i<n&&i<64;++i){
        int dev=0,major=0,minor=0,sms=0,mode=0;
        if(get(&dev,i)!=0||attr(&major,75,dev)!=0||attr(&minor,76,dev)!=0||
           attr(&sms,16,dev)!=0||attr(&mode,20,dev)!=0||mode==2||
           major<=0||minor<0||minor>9||sms<=0)continue;
        out[length++]=i;out[length++]=major;out[length++]=minor;out[length++]=sms;
    }
    return length>1?length:0;
#else
    (void)out;return 0;
#endif
}
}
