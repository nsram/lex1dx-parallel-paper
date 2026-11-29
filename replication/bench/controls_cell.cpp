// Replication bench (bench-only; the library is not changed). Built twice: controls_cell links the
// library, controls_relaxed links the same library with bench/relaxed/atoms_relaxed.cpp in place of
// cpp/src/atoms.cpp. Every mode prints one line ending in status=ok.
//
//   controls_cell phases SORTED.f64 {tuned|sig5} K THREADS REPS {par|stock}
//       cluster() phase medians with the Collapse path forced: par = compact + radix select
//       (the multi-thread code), stock = linked list + nth_element. Other switches as the benches.
//   controls_cell e2e UNSORTED.f64 {tuned|sig5} K THREADS REPS {std|boost}
//       whole cluster() on unsorted input; boost = Boost.Sort block_indirect_sort inside the
//       library at THREADS threads (also at 1 thread), std = std::sort.
//   controls_cell wilber UNSORTED.f64 K THREADS REPS {std|boost}
//       sort (std::sort, or Boost.Sort block_indirect_sort at THREADS) + serial Wilber DP.
//   controls_cell fit SORTED.f64 K THREADS REPS        (and controls_relaxed fit ...)
//       Tuned cluster() post-sort time and a hash of every public output.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include "kmeans.h"
#include <boost/sort/block_indirect_sort/block_indirect_sort.hpp>

#include <algorithm>
#include <chrono>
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

static int do_phases(const char* path, const std::string& m, int k, int nt, int reps, const std::string& coll) {
    const auto sorted = load_f64(path);
    set_threads(nt, coll == "par" ? 1 : 0);
    const auto o = opts(m);
    std::vector<double> post, col, cc, cth, cm, ccp, chp;
    lex1dx::Result res;
    for (int r = -1; r < reps; ++r) {
        lex::par::Prof pf{}; lex::par::prof() = &pf;
        const auto t0 = clk::now(); res = lex1dx::cluster(sorted, k, o); const double t = secs(t0, clk::now());
        lex::par::prof() = nullptr;
        if (r >= 0) { post.push_back(t); col.push_back(pf.collapse); cc.push_back(pf.c_cost); cth.push_back(pf.c_thresh);
                      cm.push_back(pf.c_merge); ccp.push_back(pf.c_compact); chp.push_back(pf.c_heap); }
    }
    std::printf("PHASES n=%zu method=%s k=%d threads=%d collapse=%s reps=%d post_s=%.6f collapse_s=%.6f c_cost_s=%.6f "
                "c_thresh_s=%.6f c_merge_s=%.6f c_compact_s=%.6f c_heap_s=%.6f result_hash=%016llx status=ok\n",
                sorted.size(), m.c_str(), k, nt, coll.c_str(), reps, median(post), median(col), median(cc), median(cth),
                median(cm), median(ccp), median(chp), (unsigned long long)result_hash(res));
    return 0;
}

static int do_e2e(const char* path, const std::string& m, int k, int nt, int reps, const std::string& srt) {
    const auto raw = load_f64(path);
    set_threads(nt, -1, srt == "boost" ? 1 : 0);
    const auto o = opts(m);
    std::vector<double> e2e, st; lex1dx::Result res;
    for (int r = -1; r < reps; ++r) {
        lex::par::Prof pf{}; lex::par::prof() = &pf;
        const auto t0 = clk::now(); res = lex1dx::cluster(raw, k, o); const double t = secs(t0, clk::now());
        lex::par::prof() = nullptr;
        if (r >= 0) { e2e.push_back(t); st.push_back(pf.sort); }
    }
    std::printf("E2E n=%zu method=%s k=%d threads=%d sort=%s reps=%d e2e_s=%.6f sort_phase_s=%.6f result_hash=%016llx status=ok\n",
                raw.size(), m.c_str(), k, nt, srt.c_str(), reps, median(e2e), median(st), (unsigned long long)result_hash(res));
    return 0;
}

static int do_wilber(const char* path, int k, int nt, int reps, const std::string& srt) {
    const auto raw = load_f64(path);
    std::vector<double> ts, tw, tt; std::uint64_t bh = 0, sb = 0;
    for (int r = -1; r < reps; ++r) {
        const auto t0 = clk::now();
        std::vector<double> v(raw);
        for (double& x : v) x = x + 0.0;
        if (srt == "boost") boost::sort::block_indirect_sort(v.begin(), v.end(), static_cast<std::uint32_t>(nt));
        else std::sort(v.begin(), v.end());
        const auto t1 = clk::now();
        kmeans_wilber fn(v);
        fn.set_search_strategy(search_strategy::INTERPOLATION);
        auto res = fn.compute_and_report(static_cast<std::size_t>(k));
        const auto t2 = clk::now();
        if (!res) { std::printf("WILBER status=fail_null\n"); return 4; }
        if (r >= 0) { ts.push_back(secs(t0, t1)); tw.push_back(secs(t1, t2)); tt.push_back(secs(t0, t2)); }
        bh = fnv(res->path.data(), res->path.size() * sizeof(res->path[0])); sb = bits(res->cost);
    }
    std::printf("WILBER n=%zu k=%d threads=%d sort=%s reps=%d total_s=%.6f sort_s=%.6f dp_s=%.6f path_hash=%016llx cost_bits=%016llx status=ok\n",
                raw.size(), k, nt, srt.c_str(), reps, median(tt), median(ts), median(tw), (unsigned long long)bh, (unsigned long long)sb);
    return 0;
}

static int do_fit(const char* path, int k, int nt, int reps) {
    const auto sorted = load_f64(path);
    set_threads(nt);
    const auto o = opts("tuned");
    std::vector<double> post, atoms; lex1dx::Result res;
    for (int r = -1; r < reps; ++r) {
        lex::par::Prof pf{}; lex::par::prof() = &pf;
        const auto t0 = clk::now(); res = lex1dx::cluster(sorted, k, o); const double t = secs(t0, clk::now());
        lex::par::prof() = nullptr;
        if (r >= 0) { post.push_back(t); atoms.push_back(pf.atoms); }
    }
#ifdef LEX_RELAXED_ATOMS
    const char* variant = "relaxed";
#else
    const char* variant = "stock";
#endif
    std::printf("FIT variant=%s n=%zu method=tuned k=%d threads=%d reps=%d post_s=%.6f atoms_s=%.6f bounds_hash=%016llx "
                "centers_hash=%016llx upper_hash=%016llx sizes_hash=%016llx sse_bits=%016llx D=%d Dprime=%d sig=%d sweeps=%lld moves=%lld solver=%s result_hash=%016llx status=ok\n",
                variant, sorted.size(), k, nt, reps, median(post), median(atoms), (unsigned long long)vh(res.bounds),
                (unsigned long long)vh(res.centers), (unsigned long long)vh(res.upper), (unsigned long long)vh(res.sizes),
                (unsigned long long)bits(res.sse), int(res.D), int(res.Dprime), int(res.sig), (long long)res.sweeps, (long long)res.moves,
                res.solver_used.c_str(), (unsigned long long)result_hash(res));
    return 0;
}

int main(int argc, char** argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: see header of bench/controls_cell.cpp\n"); return 2; }
    const std::string md = argv[1];
    auto I = [&](int i) { return std::atoi(argv[i]); };
    if (md == "phases" && argc == 8) return do_phases(argv[2], argv[3], I(4), I(5), I(6), argv[7]);
    if (md == "e2e" && argc == 8) return do_e2e(argv[2], argv[3], I(4), I(5), I(6), argv[7]);
    if (md == "wilber" && argc == 7) return do_wilber(argv[2], I(3), I(4), I(5), argv[6]);
    if (md == "fit" && argc == 6) return do_fit(argv[2], I(3), I(4), I(5));
    std::fprintf(stderr, "bad arguments; see header of bench/controls_cell.cpp\n");
    return 2;
}
