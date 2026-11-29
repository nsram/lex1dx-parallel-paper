// Weighted range guard: does the guard cover weighted inputs? Huge weights, finite x.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include <cfloat>
#include <cmath>
#include <cstdio>
#include <exception>
#include <vector>
static void run(const char* name, std::vector<double> x, std::vector<double> w, int k, int thr) {
    lex1dx::Options o; {auto& c = lex::par::cfg(); c.threads = thr; c.par_sort = c.par_collapse = c.par_misc = thr > 1; c.auto_rule = false; c.min_par = 1;} o.mode = lex1dx::Mode::Tuned;
    try {
        auto r = lex1dx::cluster(x.data(), x.size(), k, w.data(), o);
        bool bad = !std::isfinite(r.sse);
        for (double c : r.centers) bad |= !std::isfinite(c);
        std::printf("%-34s thr=%d k=%d  RETURNED  sse=%.17g c0=%.17g bounds=%zu  %s\n", name, thr, k, r.sse, r.centers[0], r.bounds.size(), bad ? "NONFINITE" : "finite");
    } catch (const std::exception& e) { std::printf("%-34s thr=%d k=%d  THROW  %s\n", name, thr, k, e.what()); }
}
int main() {
    const double H = 1e308;
    for (int thr : {1, 8}) {
        run("w=1e308,x={2,3,10,11} k=2", {2, 3, 10, 11}, {H, H, 1, 1}, 2, thr);       // sum w overflows? 2e308 -> inf: expected throw
        run("w={1e308,1,1,1},x={2,3,10,11}", {2, 3, 10, 11}, {H, 1, 1, 1}, 2, thr);   // sum finite, w*x=2e308
        run("w={1e308,0,0,1},x={2,3,10,11}", {2, 3, 10, 11}, {H, 0, 0, 1}, 2, thr);
        run("w={1e200,1e200,..},x=1e150 range", {1e150, -1e150, 5e149, 7e149, 3, 4}, {1e200, 1e200, 1e200, 1e200, 1e200, 1e200}, 2, thr); // w*x^2 = 1e500
        run("w=1e100 all, x in 0..1e100", {0, 1e100, 2e100, 3e100}, {1e100, 1e100, 1e100, 1e100}, 2, thr);
        run("w=1e300 (one), x=1e10 range", {0, 1e10, 2e10, 3e10}, {1e300, 1, 1, 1}, 2, thr);
        run("w={1e300,1,1,1},x=1e5 (w*x^2)", {0, 1e5, 2e5, 3e5}, {1e300, 1, 1, 1}, 2, thr);
        run("ordinary weighted", {1, 2, 3, 4, 5, 6}, {1, 2, 1, 2, 1, 2}, 2, thr);
    }
}
