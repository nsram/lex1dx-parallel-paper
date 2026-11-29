// Replication timing bench (bench-only; the library is not changed). timing_cell links the library;
// timing_relaxed links the same library with bench/relaxed/atoms_relaxed.cpp in place of cpp/src/atoms.cpp.
// Every mode prints one line ending in status=ok. Per-repetition times are listed, so spread is visible.
//
//   timing_cell rep SORTED.f64 {tuned|sig5} K THREADS REPS {auto|par|stock}
//       REPS timed cluster() calls after one warm-up; coll = Collapse path (auto: library rule; par: compact +
//       radix select forced; stock: linked list + nth_element forced). Prints min/median/max of post_s and of
//       the Collapse phase, the per-call lists, and a hash of every public output.
//   timing_cell guard SORTED.f64 REPS
//       Times, on one thread and outside the library, (a) the serial range pass of check_range (same statements
//       as lex1dx.cpp) and (b) check_finite.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

using clk = std::chrono::steady_clock;
static double secs(clk::time_point a, clk::time_point b) { return std::chrono::duration<double>(b - a).count(); }
static double median(std::vector<double> v) { if (v.empty()) return 0; std::sort(v.begin(), v.end()); return v[v.size() / 2]; }
static std::uint64_t bits(double x) { std::uint64_t u; std::memcpy(&u, &x, 8); return u; }
static std::uint64_t fnv(const void* p, std::size_t n, std::uint64_t h = 14695981039346656037ull) {
    auto q = static_cast<const unsigned char*>(p);
    for (std::size_t i = 0; i < n; ++i) { h ^= q[i]; h *= 1099511628211ull; }
    return h;
}
template <class T> static std::uint64_t vh(const std::vector<T>& v) { return fnv(v.data(), v.size() * sizeof(T)); }

static std::vector<double> load_f64(const char* path) {
    FILE* f = std::fopen(path, "rb");
    if (!f) { std::fprintf(stderr, "cannot open %s\n", path); std::exit(2); }
    std::fseek(f, 0, SEEK_END); const long bytes = std::ftell(f); std::fseek(f, 0, SEEK_SET);
    std::vector<double> v(static_cast<std::size_t>(bytes) / 8);
    if (std::fread(v.data(), 8, v.size(), f) != v.size()) { std::fprintf(stderr, "short read %s\n", path); std::exit(2); }
    std::fclose(f);
    return v;
}
static void set_threads(int nt, int par_collapse = -1, int par_sort = -1) {
    auto& c = lex::par::cfg();
    c.threads = nt < 1 ? 1 : nt;
    const bool par = c.threads > 1;
    c.par_sort = par_sort < 0 ? par : par_sort != 0;
    c.par_collapse = par_collapse < 0 ? par : par_collapse != 0;
    c.par_misc = par;
    c.auto_rule = false;
    c.min_par = 1;
}
static lex1dx::Options opts(const std::string& m) {
    lex1dx::Options o;
    o.mode = m == "sig5" ? lex1dx::Mode::Sig5 : lex1dx::Mode::Tuned;
    o.coarse_groups = 0;
    o.solver = lex1dx::Solver::Wilber;
    return o;
}
static std::uint64_t result_hash(const lex1dx::Result& r) {
    std::uint64_t h = vh(r.bounds);
    h = fnv(r.centers.data(), r.centers.size() * 8, h);
    h = fnv(r.upper.data(), r.upper.size() * 8, h);
    h = fnv(r.sizes.data(), r.sizes.size() * sizeof(r.sizes[0]), h);
    const std::uint64_t sb = bits(r.sse); h = fnv(&sb, 8, h);
    const long long ints[5] = {r.D, r.Dprime, r.sig, r.sweeps, r.moves};
    h = fnv(ints, sizeof ints, h);
    return fnv(r.solver_used.data(), r.solver_used.size(), h);
}


static std::string lst(const std::vector<double>& v, double scale = 1.0) {
    std::string s;
    char b[40];
    for (std::size_t i = 0; i < v.size(); ++i) { std::snprintf(b, sizeof b, "%s%.6f", i ? "," : "", v[i] * scale); s += b; }
    return s;
}
static double vmin(const std::vector<double>& v) { return *std::min_element(v.begin(), v.end()); }
static double vmax(const std::vector<double>& v) { return *std::max_element(v.begin(), v.end()); }

static int do_rep(const char* path, const std::string& m, int k, int nt, int reps, const std::string& coll) {
    const auto sorted = load_f64(path);
    set_threads(nt, coll == "par" ? 1 : coll == "stock" ? 0 : -1);
    const auto o = opts(m);
    std::vector<double> post, col;
    lex1dx::Result res;
    for (int r = -1; r < reps; ++r) {
        lex::par::Prof pf{}; lex::par::prof() = &pf;
        const auto t0 = clk::now(); res = lex1dx::cluster(sorted, k, o); const double t = secs(t0, clk::now());
        lex::par::prof() = nullptr;
        if (r >= 0) { post.push_back(t); col.push_back(pf.collapse); }
    }
#ifdef LEX_RELAXED_ATOMS
    const char* variant = "relaxed";
#else
    const char* variant = "stock";
#endif
    std::printf("REP variant=%s n=%zu method=%s k=%d threads=%d collapse=%s reps=%d post_min_s=%.6f post_med_s=%.6f post_max_s=%.6f "
                "coll_min_s=%.6f coll_med_s=%.6f coll_max_s=%.6f post_list=%s coll_list=%s result_hash=%016llx status=ok\n",
                variant, sorted.size(), m.c_str(), k, nt, coll.c_str(), reps, vmin(post), median(post), vmax(post),
                vmin(col), median(col), vmax(col), lst(post).c_str(), lst(col).c_str(), (unsigned long long)result_hash(res));
    return 0;
}

static int do_guard(const char* path, int reps) {
    const auto x = load_f64(path);
    const std::size_t n = x.size(); const double* xs = x.data();
    std::vector<double> tr, tf; volatile double sink = 0;
    for (int r = -1; r < reps; ++r) {
        const auto t0 = clk::now();
        double lo = xs[0], hi = xs[0], amax = 0;
        for (std::size_t i = 0; i < n; ++i) { lo = std::min(lo, xs[i]); hi = std::max(hi, xs[i]); amax = std::max(amax, std::fabs(xs[i])); }
        const double span = hi - lo, dn = static_cast<double>(n);
        sink = (std::isfinite(span) && std::isfinite(amax * dn) && std::isfinite(span * span * dn)) ? 1 : 0;
        const auto t1 = clk::now();
        bool ok = true; for (std::size_t i = 0; i < n; ++i) if (!std::isfinite(xs[i])) { ok = false; break; }
        sink = ok;
        const auto t2 = clk::now();
        if (r >= 0) { tr.push_back(secs(t0, t1)); tf.push_back(secs(t1, t2)); }
    }
    std::printf("GUARD n=%zu reps=%d range_min_s=%.6f range_med_s=%.6f range_max_s=%.6f finite_med_s=%.6f status=ok\n",
                n, reps, vmin(tr), median(tr), vmax(tr), median(tf));
    return 0;
}

int main(int argc, char** argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: see header of bench/timing_cell.cpp\n"); return 2; }
    const std::string md = argv[1];
    auto I = [&](int i) { return std::atoi(argv[i]); };
    if (md == "rep" && argc == 8) return do_rep(argv[2], argv[3], I(4), I(5), I(6), argv[7]);
    if (md == "guard" && argc == 4) return do_guard(argv[2], I(3));
    std::fprintf(stderr, "bad arguments; see header of bench/timing_cell.cpp\n");
    return 2;
}
