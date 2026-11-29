// Extreme finite inputs near DBL_MAX.
#include "common.hpp"
#include <cfloat>
#include <cmath>
int main(){
  const double M=DBL_MAX;
  for(int nt:{1,8}){ set_threads(nt);
    try{ auto r=lex1dx::cluster(std::vector<double>{M,M},1,lex1dx::Options{}); std::printf("threads=%d {M,M},k=1: sse=%g centers0=%g\n",nt,r.sse,r.centers[0]); }catch(std::exception&e){std::printf("threads=%d {M,M} threw: %s\n",nt,e.what());}
    try{ auto r=lex1dx::cluster(std::vector<double>{std::nextafter(M,0.0),M},1,lex1dx::Options{}); std::printf("threads=%d {M-,M},k=1: sse=%g centers0=%g\n",nt,r.sse,r.centers[0]); }catch(std::exception&e){std::printf("threads=%d {M-,M} threw: %s\n",nt,e.what());}
    // many large finite values so Collapse (and its selection) actually runs
    std::vector<double> y; for(int i=0;i<20000;i++) y.push_back(M*(0.5+0.5*i/20000.0)); y.push_back(-M);
    try{ auto r=lex1dx::cluster(y,8,lex1dx::Options{}); std::printf("threads=%d big-range n=%zu,k=8: sse=%g isnan=%d\n",nt,y.size(),r.sse,(int)std::isnan(r.sse)); }catch(std::exception&e){std::printf("threads=%d big-range threw: %s\n",nt,e.what());}
  }
}
