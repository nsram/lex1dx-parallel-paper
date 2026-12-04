// parallel == serial hash check on the merged library. Prints one hash per section and thread count.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include <cstdio>
#include <random>
#include <vector>
#include <cstdint>
#include <stdexcept>
using namespace lex1dx;
static uint64_t H;
static void mix(const void*p,size_t n){const unsigned char*c=(const unsigned char*)p;for(size_t i=0;i<n;i++){H^=c[i];H*=1099511628211ULL;}}
static void setthr(int t){auto&c=lex::par::cfg();c.threads=t;c.par_sort=c.par_collapse=c.par_misc=t>1;c.auto_rule=false;c.min_par=1;}
static int cells=0,fires=0,cand[3]={0,0,0},excs=0;
static void run(const std::vector<double>&x,const std::vector<double>&w,int k,const Options&o){
  ++cells;
  try{ Result r=w.empty()?cluster(x.data(),x.size(),k,o):cluster(x.data(),x.size(),k,w.data(),o);
    mix(r.bounds.data(),r.bounds.size()*4);mix(r.centers.data(),r.centers.size()*8);mix(r.upper.data(),r.upper.size()*8);mix(&r.sse,8);mix(r.sizes.data(),r.sizes.size()*4);
    mix(&r.guarded,1);mix(&r.candidate,4);mix(&r.sweeps,4);mix(&r.moves,4);fires+=r.guarded;cand[r.candidate]++;
  }catch(const std::exception&e){++excs;mix(e.what(),8);}
}
int main(int argc,char**argv){
  int thr=atoi(argv[1]); setthr(thr);
  std::mt19937_64 g(11); std::lognormal_distribution<double> ln(0,2); std::normal_distribution<double> nd(0,1);
  // section 1: synthetics
  H=1469598103934665603ULL; cells=fires=excs=0;cand[0]=cand[1]=cand[2]=0;
  for(int n:{1000,200000,1000000}){
    std::vector<double> a,b,w,u; for(int i=0;i<n;i++){a.push_back(ln(g));b.push_back(nd(g));w.push_back(1+(g()%1000)/10.0);u.push_back((g()>>11)*(1.0/9007199254740992.0));}
    for(auto*xs:{&a,&b,&u}) for(int wt=0;wt<2;wt++) for(int k:{2,16,128}) for(int sig:{0,5}) for(int m=0;m<2;m++){
      if(m&&n>200000) continue; Options o;o.sig=sig;o.mode=m?Mode::Exact:Mode::Tuned; run(*xs,wt?w:std::vector<double>{},k,o);}
    // wide weights (weight guard) and zero weights, sig 0 / 5
    std::vector<double> ww(n),wz(n); for(int i=0;i<n;i++){ww[i]=std::pow(10.0,-6+12.0*(g()%1000)/1000.0);wz[i]=(i%5==0)?0.0:1.0;}
    for(auto*wv:{&ww,&wz}) for(int sig:{0,5}) for(int k:{3,64}){Options o;o.sig=sig;run(a,*wv,k,o);}
    // outlier (value guard) full precision and grouped
    std::vector<double> o1=b; o1.push_back(1e12); std::vector<double> ow=w; ow.push_back(1.0);
    for(int sig:{0,5}) for(int k:{3,50}){Options o;o.sig=sig;run(o1,{},k,o);run(o1,ow,k,o);}
  }
  printf("synth thr=%d hash=%016llx cells=%d guard_fires=%d cand0=%d cand1=%d cand2=%d exc=%d\n",thr,(unsigned long long)H,cells,fires,cand[0],cand[1],cand[2],excs);
  // section 2: A/B/C and other pinned guard cases
  H=1469598103934665603ULL; cells=fires=excs=0;cand[0]=cand[1]=cand[2]=0;
  struct P{std::vector<double>x,w;int k;};
  std::vector<P> ps={{{-1e10,7,15,18},{1,1e160,1e-200,1},3},{{-1e14,12,15,16,19},{2,1,3,3,1},3},{{-1e10,7,15,22},{1,1e100,7e-224,1},3},
     {{0,1,4,1e10},{},3},{{0,1e10,1e10+1,1e10+4,1e10+4.5,1e10+9},{},4},{{0,1e12,1e12+4,1e12+15,1e12+16,1e12+22,1e12+23,1e12+36},{},3},{{0,1,3,1e14},{1,1,1,1},3},
     {{0,5e7,5e7+1},{0,1,1},1},{{0,1,4},{1e308,1,1},2},{{0,1e154,4e154},{},2}};
  for(auto&p:ps) for(int mode=0;mode<2;mode++) for(int sig:{0,5}) for(int sv=0;sv<2;sv++){Options o;o.sig=sig;o.mode=mode?Mode::Exact:Mode::Tuned;o.solver=sv?Solver::Ckmeans:Solver::Wilber;run(p.x,p.w,p.k,o);}
  printf("guardcases thr=%d hash=%016llx cells=%d guard_fires=%d cand0=%d cand1=%d cand2=%d exc=%d\n",thr,(unsigned long long)H,cells,fires,cand[0],cand[1],cand[2],excs);
}
