// Compact Collapse identity battery vs lex1dx 0.1.5.
// Writes every public Result field (or EXC) as #CELL records, then #END.
//
// Cells (also listed in README.txt):
//   kinds: normal, uniform, lognormal, grid (equal costs), intties,
//          subn (subnormal costs), signedwide, split (tiny+huge),
//          ovf (Inf-cost fallback), pow2 (exponent-bucket boundaries)
//   n=25000: heap-only at k=512 with default M=16384 (D-M=8616<=16384);
//            batch path when M=2000 (D-M=23000>16384)
//   n=70000: batch path at default M and at M=2000 (D-M>16384)
//   unweighted: k={1,2,16,64,512}, modes tuned/sig5/sig2,
//               solvers wilber/ckmeans, M={0,2000}, presorted and shuffled
//   weights: w_zero (every 5th weight 0), w_wide (10^{-12}..10^{12});
//            k={1,16,128}, modes tuned/sig5, wilber, M=0;
//            both orders at n=25000, presorted only at n=70000
//   tiny n={1,2,3,7,50}: includes exact and exact+sig=3; k={1,2,3,8},
//                        M={0,4}, both solvers, both orders
// Exact DP is NOT run at n=25000 or 70000.
#include <lex1dx/lex1dx.hpp>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <random>
#include <string>
#include <vector>

using namespace lex1dx;
using std::string;
using std::vector;

static FILE* out = nullptr;
static long ncells = 0;

static void dump(const string& name, const Result& r) {
  ++ncells;
#ifdef HAS_GUARD
  // 0.1.7 only: guard flags go to stderr so the identity dump format is unchanged.
  std::fprintf(stderr, "GUARD %s guarded=%d candidate=%d\n", name.c_str(), (int)r.guarded, r.candidate);
#endif
  std::fprintf(out, "#CELL %s\n", name.c_str());
  std::fprintf(out,
      "k=%d D=%d Dp=%d sig=%d sw=%d mv=%d pre=%d sol=%s sse=%a\n",
      r.k(), r.D, r.Dprime, r.sig, r.sweeps, r.moves, (int)r.presorted,
      r.solver_used.c_str(), r.sse);
  std::fputs("b=", out);
  for (int v : r.bounds) std::fprintf(out, "%d,", v);
  std::fputs("\ns=", out);
  for (int v : r.sizes) std::fprintf(out, "%d,", v);
  std::fputs("\nc=", out);
  for (double v : r.centers) std::fprintf(out, "%a,", v);
  std::fputs("\nu=", out);
  for (double v : r.upper) std::fprintf(out, "%a,", v);
  std::fputc('\n', out);
}

static void dump_exc(const string& name, const char* msg) {
  ++ncells;
  std::fprintf(out, "#CELL %s\nEXC %s\n", name.c_str(), msg);
}

static void run(const string& nm, vector<double> x, const vector<double>* w,
                const vector<int>& ks, bool exact_ok, const vector<std::size_t>& Ms) {
  struct Md { const char* n; Mode m; int sig; };
  const Md mds[] = {
      {"tuned", Mode::Tuned, -1},
      {"sig5", Mode::Sig5, -1},
      {"sig2", Mode::Tuned, 2},
      {"exact", Mode::Exact, -1},
      {"exsig3", Mode::Exact, 3},
  };
  for (int pass = 0; pass < 2; ++pass) {
    vector<double> xx = x;
    vector<double> ww;
    if (w) ww = *w;
    if (pass == 1) {
      std::mt19937_64 g(99);
      vector<std::size_t> p(xx.size());
      for (std::size_t i = 0; i < p.size(); ++i) p[i] = i;
      std::shuffle(p.begin(), p.end(), g);
      vector<double> a(xx.size()), b(ww.size());
      for (std::size_t i = 0; i < p.size(); ++i) {
        a[i] = xx[p[i]];
        if (w) b[i] = ww[p[i]];
      }
      xx.swap(a);
      ww.swap(b);
    } else if (w) {
      vector<std::size_t> p(xx.size());
      for (std::size_t i = 0; i < p.size(); ++i) p[i] = i;
      std::stable_sort(p.begin(), p.end(), [&](std::size_t a, std::size_t b) { return xx[a] < xx[b]; });
      vector<double> a(xx.size()), b(ww.size());
      for (std::size_t i = 0; i < p.size(); ++i) {
        a[i] = xx[p[i]];
        b[i] = ww[p[i]];
      }
      xx.swap(a);
      ww.swap(b);
    } else {
      std::sort(xx.begin(), xx.end());
    }
    for (int k : ks) {
      for (const auto& m : mds) {
        for (int s = 0; s < 2; ++s) {
          for (std::size_t M : Ms) {
            if (m.m == Mode::Exact && (!exact_ok || M != 0)) continue;
            Options o;
            o.mode = m.m;
            o.sig = m.sig;
            o.solver = s ? Solver::Ckmeans : Solver::Wilber;
            o.coarse_groups = M;
            const string name = nm + (pass ? "/unsorted" : "/sorted") +
                                "/k" + std::to_string(k) + "/" + m.n +
                                (s ? "/ck" : "/wi") + "/M" + std::to_string(M);
            try {
              Result r = w ? cluster(xx, ww, k, o) : cluster(xx, k, o);
              dump(name, r);
            } catch (const std::exception& e) {
              dump_exc(name, e.what());
            }
          }
        }
      }
    }
  }
}

int main(int argc, char** argv) {
  if (argc != 2) {
    std::fprintf(stderr, "usage: battery <out-path>\n");
    return 2;
  }
  out = std::fopen(argv[1], "w");
  if (!out) { std::perror(argv[1]); return 2; }

  std::mt19937_64 g(2026);
  std::normal_distribution<double> nd(0, 1);
  std::uniform_real_distribution<double> ud(0, 1);
  auto gen = [&](int kind, int n) {
    vector<double> x(static_cast<std::size_t>(n));
    for (int i = 0; i < n; ++i) {
      const double z = nd(g);
      switch (kind) {
        case 0: x[i] = z; break;                                 // normal
        case 1: x[i] = ud(g); break;                             // uniform
        case 2: x[i] = std::exp(z); break;                       // lognormal
        case 3: x[i] = static_cast<double>(i); break;            // equal-cost grid
        case 4: x[i] = std::floor(ud(g) * 60000); break;         // integer ties
        case 5: x[i] = i * 1e-160; break;                        // subnormal costs
        case 6: x[i] = (i % 2 ? 1.0 : -1.0) * std::exp(8 * z); break; // signed wide
        case 7: x[i] = (i < n / 2 ? i * 1e-150 : 1e150 + i * 1e135); break;
        case 8: x[i] = i * 1e152; break;                         // overflow / Inf costs
        default: x[i] = std::ldexp(1.0, (i % 2000) - 1000) * (1 + 1e-3 * (i / 2000)); break;
      }
    }
    return x;
  };
  const char* kn[] = {"normal", "uniform", "lognormal", "grid", "intties",
                      "subn", "signedwide", "split", "ovf", "pow2"};

  for (int kind = 0; kind < 10; ++kind) {
    for (int n : {25000, 70000}) {
      auto x = gen(kind, n);
      const string nm = string(kn[kind]) + "_n" + std::to_string(n);
      run(nm, x, nullptr, {1, 2, 16, 64, 512}, false, {0, 2000});
      vector<double> wzero(static_cast<std::size_t>(n)), wwide(static_cast<std::size_t>(n));
      for (int i = 0; i < n; ++i) {
        wzero[static_cast<std::size_t>(i)] = (i % 5 == 2) ? 0.0 : ud(g);
        wwide[static_cast<std::size_t>(i)] = std::pow(10.0, -12.0 + 24.0 * ud(g));
      }
      run(nm + "/w_zero", x, &wzero, {1, 16, 128}, false, {0});
      run(nm + "/w_wide", x, &wwide, {1, 16, 128}, false, {0});
    }
  }
  for (int n : {1, 2, 3, 7, 50}) {
    auto x = gen(0, n);
    run("tiny" + std::to_string(n), x, nullptr, {1, 2, 3, 8}, true, {0, 4});
  }

  std::fprintf(out, "#END cells=%ld\n", ncells);
  if (std::fflush(out) != 0) { std::perror("fflush"); std::fclose(out); return 2; }
  std::fclose(out);
  std::fprintf(stderr, "cells=%ld\n", ncells);
  return 0;
}
