#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <vector>
static void set_threads(int nt){auto&c=lex::par::cfg();c.threads=nt;bool p=nt>1;c.par_sort=p;c.par_collapse=p;c.par_misc=p;c.auto_rule=false;c.min_par=1;}
static std::uint64_t B(double x){std::uint64_t u;std::memcpy(&u,&x,8);return u;}
static std::uint64_t H(const lex1dx::Result&r){std::uint64_t h=1469598103934665603ull;auto mix=[&](const void*p,size_t n){auto q=(const unsigned char*)p;for(size_t i=0;i<n;i++){h^=q[i];h*=1099511628211ull;}};
 mix(r.bounds.data(),r.bounds.size()*4);mix(r.centers.data(),r.centers.size()*8);mix(r.upper.data(),r.upper.size()*8);mix(&r.sse,8);return h;}
