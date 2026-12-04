// Seven weighted cases at 1 and 8 threads, built against a library copy whose
// weighted range check has been removed (the two overflow_error throws in
// lex1dx.cpp). Section 3.7 of the paper: of the four cases the range check
// rejects, three return a non-finite SSE (one NaN, two infinite) and the
// fourth returns an SSE of 0. The weight-sum overflow still throws, and the
// two ordinary finite cases still return finite results.
// Built and run by run/range_check_removed.sh.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include <cmath>
#include <cstdio>
#include <vector>
int main() {
  const double H = 1e308;
  struct C { const char* n; std::vector<double> x, w; };
  C cs[] = {
    {"weights sum overflows", {2, 3, 10, 11}, {H, H, 1, 1}},
    {"1e308 weight times 2", {2, 3, 10, 11}, {H, 1, 1, 1}},
    {"1e308 weight, zeros", {2, 3, 10, 11}, {H, 0, 0, 1}},
    {"w*x^2 overflow", {1e150, -1e150, 5e149, 7e149, 3, 4}, {1e200, 1e200, 1e200, 1e200, 1e200, 1e200}},
    {"w=1e300, span 3e10", {0, 1e10, 2e10, 3e10}, {1e300, 1, 1, 1}},
    {"w=1e100, x to 3e100", {0, 1e100, 2e100, 3e100}, {1e100, 1e100, 1e100, 1e100}},
    {"ordinary weighted", {1, 2, 3, 4, 5, 6}, {1, 2, 1, 2, 1, 2}}};
  for (auto& c : cs)
    for (int t : {1, 8}) {
      auto& g = lex::par::cfg();
      g.threads = t;
      g.par_sort = g.par_collapse = g.par_misc = t > 1;
      g.min_par = 1;
      g.auto_rule = false;
      try {
        auto r = lex1dx::cluster(c.x.data(), c.x.size(), 2, c.w.data(), lex1dx::Options{});
        bool bad = !std::isfinite(r.sse);
        for (double v : r.centers) bad |= !std::isfinite(v);
        std::printf("%-24s thr=%d RETURN sse=%.6g %s\n", c.n, t, r.sse, bad ? "NONFINITE" : "finite");
      } catch (const std::exception& e) {
        std::printf("%-24s thr=%d THROW %s\n", c.n, t, e.what());
      }
    }
}
