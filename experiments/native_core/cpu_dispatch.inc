#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <thread>
// Generic x86-64 binary; AVX2 is selected only at runtime. SIMD checks
// independent values, never changes arithmetic order or combat RNG.
#include <cstdlib>
#include <cstring>
#include <fstream>
#if defined(__linux__)
#include <sched.h>
#endif
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
#include <immintrin.h>
#endif
namespace nr_cpu {
using FiniteCheck = bool (*)(const double *, size_t);
using BoundedCheck = bool (*)(const double *, size_t, double);
using IntegralCheck = bool (*)(const double *, size_t, double, double);
bool bounded_scalar(const double *x,size_t n,double limit) {
    for(size_t i=0;i<n;++i) if(!std::isfinite(x[i]) || std::abs(x[i])>limit) return false;
    return true;
}
bool integral_scalar(const double *x,size_t n,double lo,double hi) {
    for(size_t i=0;i<n;++i)if(!std::isfinite(x[i])||x[i]<lo||x[i]>hi||std::trunc(x[i])!=x[i])return false;
    return true;
}
bool finite_scalar(const double *x,size_t n) {
    for(size_t i=0;i<n;++i) if(!std::isfinite(x[i])) return false;
    return true;
}
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
__attribute__((target("avx2"),noinline))
bool finite_avx2(const double *x,size_t n) {
    const auto mask=_mm256_set1_epi64x(INT64_C(0x7ff0000000000000));
    size_t i=0;
    for(;n-i>=16;i+=16) {
        auto invalid=_mm256_setzero_si256();
        for(size_t j=0;j<16;j+=4){
            const auto v=_mm256_castpd_si256(_mm256_loadu_pd(x+i+j));
            invalid=_mm256_or_si256(invalid,_mm256_cmpeq_epi64(_mm256_and_si256(v,mask),mask));
        }
        if(_mm256_movemask_epi8(invalid))return false;
    }
    for(;n-i>=4;i+=4) {
        const auto v=_mm256_castpd_si256(_mm256_loadu_pd(x+i));
        const auto invalid=_mm256_cmpeq_epi64(_mm256_and_si256(v,mask),mask);
        if(_mm256_movemask_epi8(invalid)) return false;
    }
    return finite_scalar(x+i,n-i);
}
__attribute__((target("avx2"),noinline))
bool bounded_avx2(const double *x,size_t n,double limit) {
    // Valid finite positive doubles preserve their magnitude ordering as bits.
    // Removing only the sign also rejects infinities and all NaN encodings.
    int64_t bits=0;std::memcpy(&bits,&limit,sizeof(bits));
    const auto mask=_mm256_set1_epi64x(INT64_C(0x7fffffffffffffff));
    const auto maxbits=_mm256_set1_epi64x(bits);
    size_t i=0;
    for(;n-i>=16;i+=16) {
        auto invalid=_mm256_setzero_si256();
        for(size_t j=0;j<16;j+=4){
            const auto v=_mm256_castpd_si256(_mm256_loadu_pd(x+i+j));
            invalid=_mm256_or_si256(invalid,_mm256_cmpgt_epi64(_mm256_and_si256(v,mask),maxbits));
        }
        if(_mm256_movemask_epi8(invalid))return false;
    }
    for(;n-i>=4;i+=4) {
        const auto v=_mm256_castpd_si256(_mm256_loadu_pd(x+i));
        const auto invalid=_mm256_cmpgt_epi64(_mm256_and_si256(v,mask),maxbits);
        if(_mm256_movemask_epi8(invalid)) return false;
    }
    return bounded_scalar(x+i,n-i,limit);
}
__attribute__((target("avx2"),noinline))
bool integral_avx2(const double *x,size_t n,double lo,double hi) {
    const auto lower=_mm256_set1_pd(lo),upper=_mm256_set1_pd(hi);
    size_t i=0;
    for(;n-i>=4;i+=4){
        const auto v=_mm256_loadu_pd(x+i);
        const auto rounded=_mm256_round_pd(v,_MM_FROUND_TO_ZERO|_MM_FROUND_NO_EXC);
        // Ordered comparisons reject NaN; finite bounds reject infinities.
        const auto valid=_mm256_and_pd(_mm256_and_pd(_mm256_cmp_pd(v,lower,_CMP_GE_OQ),
                         _mm256_cmp_pd(v,upper,_CMP_LE_OQ)),_mm256_cmp_pd(v,rounded,_CMP_EQ_OQ));
        if(_mm256_movemask_pd(valid)!=15)return false;
    }
    return integral_scalar(x+i,n-i,lo,hi);
}
#endif
bool avx2_enabled() {
    // All dispatchers in one module share a single immutable decision.
    static const bool enabled=[](){
        const char *force=std::getenv("NR_NATIVE_FORCE_SCALAR");
        if(force&&std::strcmp(force,"1")==0)return false;
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
        __builtin_cpu_init();
        if(__builtin_cpu_supports("avx2"))return true;
#endif
        return false;
    }();
    return enabled;
}
FiniteCheck select_finite() {
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
    if(avx2_enabled()) return finite_avx2;
#endif
    return finite_scalar;
}
BoundedCheck select_bounded() {
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
    if(avx2_enabled()) return bounded_avx2;
#endif
    return bounded_scalar;
}
bool bounded(const double *x,size_t n,double limit) {
    if(!std::isfinite(limit) || limit<0.0) return false;
    // Normalize negative zero before using the bitwise positive bound.
    if(limit==0.0) limit=0.0;
    if(n<4)return bounded_scalar(x,n,limit);
    static const BoundedCheck fn=select_bounded();
    return fn(x,n,limit);
}
bool finite(const double *x,size_t n) {
    if(n<4)return finite_scalar(x,n);
    static const FiniteCheck fn=select_finite();
    return fn(x,n);
}
IntegralCheck select_integral(){
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
    if(avx2_enabled())return integral_avx2;
#endif
    return integral_scalar;
}
bool integral(const double *x,size_t n,double lo,double hi){
    if(!std::isfinite(lo)||!std::isfinite(hi)||lo>hi)return false;
    if(n<4)return integral_scalar(x,n,lo,hi);
    static const IntegralCheck fn=select_integral();
    return fn(x,n,lo,hi);
}
unsigned cpu_budget() {
    unsigned n=std::max(1u,std::thread::hardware_concurrency());
#if defined(__linux__)
    cpu_set_t allowed;
    CPU_ZERO(&allowed);
    if(sched_getaffinity(0,sizeof(allowed),&allowed)==0)
        n=std::min(n,static_cast<unsigned>(std::max(1,CPU_COUNT(&allowed))));
    std::ifstream quota("/sys/fs/cgroup/cpu.max");
    int64_t q=0,period=0;
    if(quota>>q>>period && q>0 && period>0) {
        const auto whole=q/period+(q%period!=0);
        n=static_cast<unsigned>(std::min<int64_t>(n,std::max<int64_t>(1,whole)));
    }
#endif
    return std::max(1u,n);
}
int workers_for(int count,int requested) {
    if(requested>0) return std::min(count,requested);
    static const unsigned available=cpu_budget();
    // Reserve capacity for UI/coordinator; avoid tiny task fan-out.
    const auto useful=std::max(1u,available-1);
    return std::min(static_cast<int>(std::min(useful,128u)),std::max(1,(count+1)/2));
}
}
