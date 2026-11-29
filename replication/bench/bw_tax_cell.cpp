// Bandwidth and determinism-tax bench for the lex1dx v2 TOMS paper. Bench-only code; the library is
// not changed. Uses the library's own thread pool (lex::par::shared_pool) for every parallel kernel.
//
//   bw_tax_cell stream LOG2N THREADS REPS
//       STREAM-style copy (a=b) and triad (a=b+3*c) on three arrays of 2^LOG2N doubles, first-touch
//       initialised by the same static partition. One untimed warm-up, then REPS timed runs.
//       Bytes counted as in STREAM (copy 16 B/elem, triad 24 B/elem; no write-allocate traffic).
//   bw_tax_cell phases SORTED.f64 {tuned|sig5} K THREADS REPS
//       lex1dx::cluster() on sorted input with the library profiler on; one warm-up, REPS timed;
//       medians of every phase and sub-phase, plus input-normalised throughput 8N/time.
//   bw_tax_cell tax SORTED.f64 THREADS REPS
//       The two order-preserving serial passes of the unweighted Atoms build (the centre chains and
//       the double-double TwoSum prefix sums) timed as they are in the library (serial, stock order),
//       against a relaxed chunked-parallel version of the same passes at THREADS threads. The relaxed
//       version changes the order of additions, so its bits may differ; mismatches are counted.
//       The stock kernel is checked bit for bit against the library's own Atoms output first.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include "detail.hpp"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <string>
#include <thread>
#include <vector>

using clk = std::chrono::steady_clock;
static double secs(clk::time_point a, clk::time_point b) { return std::chrono::duration<double>(b - a).count(); }
static double median(std::vector<double> v) {
    if (v.empty()) return 0;
    std::sort(v.begin(), v.end());
    return v[v.size() / 2];
}
static double best(const std::vector<double>& v) { return v.empty() ? 0 : *std::min_element(v.begin(), v.end()); }

static std::vector<double> load_f64(const char* path) {
    FILE* f = std::fopen(path, "rb");
    if (!f) { std::fprintf(stderr, "cannot open %s\n", path); std::exit(2); }
    std::fseek(f, 0, SEEK_END);
    const long bytes = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    std::vector<double> v(static_cast<std::size_t>(bytes) / 8);
    if (std::fread(v.data(), 8, v.size(), f) != v.size()) { std::fprintf(stderr, "short read %s\n", path); std::exit(2); }
    std::fclose(f);
    return v;
}

static int set_threads(int nt) {  // same settings as bench/scale_cell.cpp in the gaps pack
    auto& c = lex::par::cfg();
    c.threads = nt < 1 ? 1 : nt;
    const bool par = c.threads > 1;
    c.par_sort = par;
    c.par_collapse = par;
    c.par_misc = par;
    c.auto_rule = false;
    c.min_par = 1;
    return c.threads;
}

static std::uint64_t bits(double x) { std::uint64_t u; std::memcpy(&u, &x, 8); return u; }

// ------------------------------------------------------------------ stream
static int do_stream(int log2n, int nt, int reps) {
    const std::size_t n = std::size_t(1) << log2n;
    // Uninitialised allocations, so the first write (below, by the thread that later reads that
    // chunk) places the pages: STREAM's first-touch rule.
    std::unique_ptr<double[]> A(new double[n]), Bv(new double[n]), C(new double[n]);
    double* a = A.get(); double* b = Bv.get(); double* c = C.get();
    lex::par::Pool& pool = lex::par::shared_pool(nt);
    pool.run(nt, [&](int t) {
        std::size_t lo, hi; lex::par::part(n, nt, t, lo, hi);
        for (std::size_t i = lo; i < hi; ++i) { a[i] = 0.0; b[i] = 1.0; c[i] = 2.0; }
    });
    std::vector<double> tc, tt;
    for (int r = -1; r < reps; ++r) {
        auto t0 = clk::now();
        pool.run(nt, [&](int t) {
            std::size_t lo, hi; lex::par::part(n, nt, t, lo, hi);
            double* pa = a; const double* pb = b;
            for (std::size_t i = lo; i < hi; ++i) pa[i] = pb[i];
        });
        auto t1 = clk::now();
        pool.run(nt, [&](int t) {
            std::size_t lo, hi; lex::par::part(n, nt, t, lo, hi);
            double* pa = a; const double* pb = b; const double* pc = c;
            for (std::size_t i = lo; i < hi; ++i) pa[i] = pb[i] + 3.0 * pc[i];
        });
        auto t2 = clk::now();
        if (r >= 0) { tc.push_back(secs(t0, t1)); tt.push_back(secs(t1, t2)); }
    }
    double chk = 0;
    for (std::size_t i = 0; i < n; i += 4096) chk += a[i];
    const double gb = 1e-9;
    std::printf("STREAM log2n=%d n=%zu threads=%d reps=%d copy_best_gbs=%.2f copy_med_gbs=%.2f "
                "triad_best_gbs=%.2f triad_med_gbs=%.2f triad_best_s=%.6f check=%.1f status=ok\n",
                log2n, n, nt, reps, 16.0 * n * gb / best(tc), 16.0 * n * gb / median(tc),
                24.0 * n * gb / best(tt), 24.0 * n * gb / median(tt), best(tt), chk);
    return 0;
}

// ------------------------------------------------------------------ phases
static std::uint64_t fnv1a(const void* p, std::size_t n) {
    auto q = static_cast<const unsigned char*>(p);
    std::uint64_t h = 14695981039346656037ull;
    for (std::size_t i = 0; i < n; ++i) { h ^= q[i]; h *= 1099511628211ull; }
    return h;
}
static int do_phases(const char* path, const std::string& method, int k, int nt, int reps) {
    const std::vector<double> sorted = load_f64(path);
    const std::size_t n = sorted.size();
    set_threads(nt);
    lex1dx::Options o;
    o.mode = method == "sig5" ? lex1dx::Mode::Sig5 : lex1dx::Mode::Tuned;
    o.coarse_groups = 0;
    o.solver = lex1dx::Solver::Wilber;
    std::vector<lex::par::Prof> ps;
    std::vector<double> post;
    lex1dx::Result res;
    for (int r = -1; r < reps; ++r) {
        lex::par::Prof pf{};
        lex::par::prof() = &pf;
        auto t0 = clk::now();
        res = lex1dx::cluster(sorted, k, o);
        const double t = secs(t0, clk::now());
        lex::par::prof() = nullptr;
        if (r >= 0) { ps.push_back(pf); post.push_back(t); }
    }
    auto med = [&](double lex::par::Prof::*f) { std::vector<double> v; for (auto& p : ps) v.push_back(p.*f); return median(v); };
    const double atoms = med(&lex::par::Prof::atoms), coll = med(&lex::par::Prof::collapse);
    std::printf("PHASES n=%zu method=%s k=%d threads=%d reps=%d post_s=%.6f prelude_s=%.6f atoms_s=%.6f "
                "a_center_s=%.6f a_alloc_s=%.6f a_fill_s=%.6f a_prefix_s=%.6f sg_group_s=%.6f sg_pairs_s=%.6f sg_ctor_s=%.6f "
                "collapse_s=%.6f c_cost_s=%.6f c_thresh_s=%.6f c_merge_s=%.6f c_compact_s=%.6f c_heap_s=%.6f c_walk_s=%.6f "
                "dp_s=%.6f refine_s=%.6f summarize_s=%.6f rounds=%d merges=%lld atoms_in_gbs=%.2f collapse_in_gbs=%.2f "
                "Dprime=%d bounds_hash=%016llx sse_bits=%016llx status=ok\n",
                n, method.c_str(), k, nt, reps, median(post), med(&lex::par::Prof::prelude), atoms,
                med(&lex::par::Prof::a_center), med(&lex::par::Prof::a_alloc), med(&lex::par::Prof::a_fill), med(&lex::par::Prof::a_prefix),
                med(&lex::par::Prof::sg_group), med(&lex::par::Prof::sg_pairs), med(&lex::par::Prof::sg_ctor),
                coll, med(&lex::par::Prof::c_cost), med(&lex::par::Prof::c_thresh), med(&lex::par::Prof::c_merge),
                med(&lex::par::Prof::c_compact), med(&lex::par::Prof::c_heap), med(&lex::par::Prof::c_walk),
                med(&lex::par::Prof::dp), med(&lex::par::Prof::refine), med(&lex::par::Prof::summarize),
                ps.back().rounds, ps.back().merges, atoms > 0 ? 8.0 * n * 1e-9 / atoms : 0.0, coll > 0 ? 8.0 * n * 1e-9 / coll : 0.0,
                res.Dprime, static_cast<unsigned long long>(fnv1a(res.bounds.data(), res.bounds.size() * sizeof(res.bounds[0]))),
                static_cast<unsigned long long>(bits(res.sse)));
    return 0;
}

// ------------------------------------------------------------------ tax
struct DD { double hi, lo; };
static int do_tax(const char* path, int nt, int reps) {
    std::vector<double> sorted = load_f64(path);
    for (double& x : sorted) x = x + 0.0;
    const int n = static_cast<int>(sorted.size());
    // Library reference, serial path (threads=1): centre, value, atom_id, prefix_hi, prefix_lo.
    set_threads(1);
    lex::detail::Atoms ref(sorted, 0.0);
    const double* sv = sorted.data();
    const double* value = ref.value.data();
    const int* atom_id = ref.atom_id.data();
    std::vector<double> ph(n + 1), pl(n + 1), rh(n + 1), rl(n + 1);

    // Stock kernels: same statements and order as atoms.cpp (centre chains, then region 3).
    double s_center = 0;
    auto stock_center = [&] {
        double s = 0;
        for (int i = 0; i < n; ++i) s += sv[i];
        const double m = s / n;
        double c = 0;
        for (int i = 0; i < n; ++i) c += sv[i] - m;
        s_center = m + c / n;
    };
    auto stock_prefix = [&] {
        double* h = ph.data(); double* l = pl.data();
        h[0] = 0.0; l[0] = 0.0;
        double hi = 0, lo = 0;
        for (int e = 0; e < n; ++e) {
            const double x = value[atom_id[e]];
            const double t = hi + x;
            const double bv = t - hi;
            lo += (hi - (t - bv)) + (x - bv);
            hi = t;
            h[e + 1] = hi; l[e + 1] = lo;
        }
    };
    // Relaxed kernels: chunked partial sums, combined in chunk order. Order of additions differs from stock.
    lex::par::Pool& pool = lex::par::shared_pool(nt);
    std::vector<double> part_s(nt), part_c(nt);
    std::vector<DD> tot(nt), off(nt);
    double r_center = 0;
    auto relaxed_center = [&] {
        pool.run(nt, [&](int t) {
            std::size_t lo, hi; lex::par::part(static_cast<std::size_t>(n), nt, t, lo, hi);
            double s = 0; for (std::size_t i = lo; i < hi; ++i) s += sv[i];
            part_s[t] = s;
        });
        double s = 0; for (int t = 0; t < nt; ++t) s += part_s[t];
        const double m = s / n;
        pool.run(nt, [&](int t) {
            std::size_t lo, hi; lex::par::part(static_cast<std::size_t>(n), nt, t, lo, hi);
            double c = 0; for (std::size_t i = lo; i < hi; ++i) c += sv[i] - m;
            part_c[t] = c;
        });
        double c = 0; for (int t = 0; t < nt; ++t) c += part_c[t];
        r_center = m + c / n;
    };
    auto relaxed_prefix = [&] {
        pool.run(nt, [&](int t) {  // pass 1: chunk totals (double-double)
            std::size_t lo, hi; lex::par::part(static_cast<std::size_t>(n), nt, t, lo, hi);
            double h = 0, l = 0;
            for (std::size_t e = lo; e < hi; ++e) {
                const double x = value[atom_id[e]];
                const double s = h + x, bv = s - h;
                l += (h - (s - bv)) + (x - bv); h = s;
            }
            tot[t] = {h, l};
        });
        DD acc{0, 0};  // serial over chunks
        for (int t = 0; t < nt; ++t) {
            off[t] = acc;
            const double s = acc.hi + tot[t].hi, bv = s - acc.hi;
            acc.lo += (acc.hi - (s - bv)) + (tot[t].hi - bv) + tot[t].lo;
            acc.hi = s;
        }
        rh[0] = 0.0; rl[0] = 0.0;
        pool.run(nt, [&](int t) {  // pass 2: local scans from each chunk's offset
            std::size_t lo, hi; lex::par::part(static_cast<std::size_t>(n), nt, t, lo, hi);
            double h = off[t].hi, l = off[t].lo;
            for (std::size_t e = lo; e < hi; ++e) {
                const double x = value[atom_id[e]];
                const double s = h + x, bv = s - h;
                l += (h - (s - bv)) + (x - bv); h = s;
                rh[e + 1] = h; rl[e + 1] = l;
            }
        });
    };
    std::vector<double> t_sc, t_sp, t_rc, t_rp;
    for (int r = -1; r < reps; ++r) {
        auto a0 = clk::now(); stock_center(); auto a1 = clk::now(); stock_prefix(); auto a2 = clk::now();
        relaxed_center(); auto a3 = clk::now(); relaxed_prefix(); auto a4 = clk::now();
        if (r >= 0) { t_sc.push_back(secs(a0, a1)); t_sp.push_back(secs(a1, a2)); t_rc.push_back(secs(a2, a3)); t_rp.push_back(secs(a3, a4)); }
    }
    long stock_vs_lib = (bits(s_center) != bits(ref.center));
    for (int i = 0; i <= n; ++i) stock_vs_lib += (bits(ph[i]) != bits(ref.prefix_hi[i])) + (bits(pl[i]) != bits(ref.prefix_lo[i]));
    long hi_mis = 0, lo_mis = 0, mean_mis = 0;
    for (int i = 0; i <= n; ++i) { hi_mis += bits(rh[i]) != bits(ph[i]); lo_mis += bits(rl[i]) != bits(pl[i]); }
    // Effect on a downstream quantity: the bin mean formula of detail.hpp on 4096 equal-width bins.
    const int B = 4096;
    for (int b = 0; b < B; ++b) {
        const int l = static_cast<int>((static_cast<long long>(n) * b) / B), r2 = static_cast<int>((static_cast<long long>(n) * (b + 1)) / B);
        if (r2 <= l) continue;
        const double ms = ((ph[r2] - ph[l]) + (pl[r2] - pl[l])) / (r2 - l);
        const double mr = ((rh[r2] - rh[l]) + (rl[r2] - rl[l])) / (r2 - l);
        mean_mis += bits(ms) != bits(mr);
    }
    std::printf("TAX n=%d threads=%d reps=%d stock_center_s=%.6f stock_prefix_s=%.6f relaxed_center_s=%.6f relaxed_prefix_s=%.6f "
                "stock_vs_library_mismatch=%ld center_bits_differ=%d prefix_hi_mismatch=%ld prefix_lo_mismatch=%ld "
                "binmean_mismatch_of_4096=%ld status=%s\n",
                n, nt, reps, median(t_sc), median(t_sp), median(t_rc), median(t_rp), stock_vs_lib,
                int(bits(r_center) != bits(s_center)), hi_mis, lo_mis, mean_mis, stock_vs_lib == 0 ? "ok" : "STOCK_KERNEL_MISMATCH");
    return 0;  // a stock-kernel mismatch is reported in the status field, not as a failed run
}

int main(int argc, char** argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: see header\n"); return 2; }
    const std::string mode = argv[1];
    if (mode == "stream" && argc == 5) return do_stream(std::atoi(argv[2]), std::atoi(argv[3]), std::atoi(argv[4]));
    if (mode == "phases" && argc == 7) return do_phases(argv[2], argv[3], std::atoi(argv[4]), std::atoi(argv[5]), std::atoi(argv[6]));
    if (mode == "tax" && argc == 5) return do_tax(argv[2], std::atoi(argv[3]), std::atoi(argv[4]));
    std::fprintf(stderr, "bad arguments\n");
    return 2;
}
