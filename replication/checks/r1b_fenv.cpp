// Pool rounding mode, one process per mode: the first threaded call (which creates the pool) runs under MODE; then nearest.
#include "common.hpp"
#include <cfenv>
#include <cstdlib>
int main(int argc,char**argv){
  int down=std::atoi(argv[1]);
  const int n=131072; std::vector<double> x(n); for(int i=0;i<n;i++) x[i]=i/10.0;
  lex1dx::Options o; const int k=64;
  if(down) std::fesetround(FE_DOWNWARD);
  set_threads(8); (void)lex1dx::cluster(x,1,o);      // creates the 8-worker pool under the current mode
  std::fesetround(FE_TONEAREST);
  set_threads(1); auto ref=lex1dx::cluster(x,k,o);
  for(int nt:{7,8}){ set_threads(nt); auto r=lex1dx::cluster(x,k,o);
    std::printf("warm_down=%d threads=%d vs threads=1: sse_bits_equal=%d result_hash_equal=%d sse_ulps=%lld\n",down,nt,B(r.sse)==B(ref.sse),H(r)==H(ref),(long long)(B(r.sse)-B(ref.sse))); }
}
