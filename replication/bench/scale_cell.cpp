// One scaling cell, one process (so peak RSS is per cell).
//   scale_cell sort IN.f64 OUT.f64 DATASET REPS
//   scale_cell {tuned|sig5|wilber} SORTED.f64 DATASET K REPS [EXACT_SSE] [--threads N|max]
//
// tuned  lex1dx::cluster(), Mode::Tuned, default M = max(4096, 32k), Wilber DP, Refine
// sig5   lex1dx::cluster(), Mode::Sig5 (library k-preserving fallback may raise precision)
// wilber Grønlund wilber-interp on the raw sorted points (serial baseline)
//
// Comparison is POST-SORT ONLY: input is sorted once (std::sort, timed separately as
// sort_s). Every method gets the same sorted array. --threads is honored for tuned/sig5
// via the internal lex::par config (not a public API). threads=1 is the serial path;
// threads>1 turns on parallel sort, Collapse, prelude, atoms and summarize. min_par is
// set to 1 so an explicit thread count is used even at small N. "max" is
// std::thread::hardware_concurrency() (at least 1).
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"
#include "kmeans.h"

#ifndef _WIN32
#include <sys/resource.h>
#endif

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

using clk = std::chrono::steady_clock;
static double secs(clk::time_point a, clk::time_point b) {
    return std::chrono::duration<double>(b - a).count();
}
static double median(std::vector<double> v) {
    if (v.empty()) return 0;
    std::sort(v.begin(), v.end());
    return v[v.size() / 2];
}
static double peak_rss_mb() {
#if defined(_WIN32)
    return -1.0;   // not measured on Windows; only the CI identity job builds here
#else
    struct rusage ru;
    getrusage(RUSAGE_SELF, &ru);
#if defined(__APPLE__)
    return static_cast<double>(ru.ru_maxrss) / (1024.0 * 1024.0); // bytes
#else
    return static_cast<double>(ru.ru_maxrss) / 1024.0;            // KiB
#endif
#endif
}

static std::uint64_t fnv1a(const void* p, std::size_t n) {
    auto b = static_cast<const unsigned char*>(p);
    std::uint64_t h = 14695981039346656037ull;
    for (std::size_t i = 0; i < n; ++i) {
        h ^= b[i];
        h *= 1099511628211ull;
    }
    return h;
}
static void hex64(char* out, std::uint64_t v) {
    static const char* d = "0123456789abcdef";
    for (int i = 15; i >= 0; --i) {
        out[i] = d[v & 0xF];
        v >>= 4;
    }
    out[16] = 0;
}
static std::uint64_t bits_of(double x) {
    std::uint64_t u;
    std::memcpy(&u, &x, 8);
    return u;
}

static std::vector<double> load_f64(const char* path) {
    FILE* fp = std::fopen(path, "rb");
    if (!fp) { std::fprintf(stderr, "cannot read %s\n", path); std::exit(2); }
    std::fseek(fp, 0, SEEK_END);
    const long bytes = std::ftell(fp);
    std::fseek(fp, 0, SEEK_SET);
    if (bytes <= 0 || bytes % 8 != 0) { std::fprintf(stderr, "bad f64 %s\n", path); std::exit(2); }
    const std::size_t n = static_cast<std::size_t>(bytes) / 8;
    std::vector<double> x(n);
    if (std::fread(x.data(), 8, n, fp) != n) { std::fprintf(stderr, "short read %s\n", path); std::exit(2); }
    std::fclose(fp);
    for (double v : x)
        if (!std::isfinite(v)) { std::fprintf(stderr, "non-finite value in %s\n", path); std::exit(2); }
    return x;
}

static double raw_sse(const std::vector<double>& sorted, const std::vector<int>& b) {
    long double sse = 0;
    for (std::size_t c = 0; c + 1 < b.size(); ++c) {
        const int lo = b[c], hi = b[c + 1];
        if (hi <= lo) continue;
        long double s = 0;
        for (int i = lo; i < hi; ++i) s += sorted[i];
        const long double m = s / (hi - lo);
        for (int i = lo; i < hi; ++i) {
            const long double d = sorted[i] - m;
            sse += d * d;
        }
    }
    return static_cast<double>(sse);
}

// nt<=0 means "max". threads==1 is the serial reference (all par_* off).
static int set_threads(int nt) {
    auto& c = lex::par::cfg();
    if (nt <= 0) {
        int hw = static_cast<int>(std::thread::hardware_concurrency());
        c.threads = hw < 1 ? 1 : hw;
    } else {
        c.threads = nt < 1 ? 1 : nt;
    }
    const bool par = c.threads > 1;
    c.par_sort = par;
    c.par_collapse = par;
    c.par_misc = par;
    c.auto_rule = false;
    c.min_par = 1; // honor an explicit count even at small N
    return c.threads;
}

struct LexRun {
    double group_s = 0, atoms_s = 0, collapse_s = 0, dp_s = 0, refine_s = 0, post_s = 0;
    double prelude_s = 0, sort_phase_s = 0, summarize_s = 0;
    double sse = 0;
    int D = 0, Dprime = 0, atoms = 0, G = 0, k_eff = 0;
    int refine_sweeps = 0, refine_moves = 0;
    int collapse_rounds = 0;
    long long collapse_merges = 0;
    int sig = 0;
    std::string solver;
    std::uint64_t bounds_hash = 0, centers_hash = 0, upper_hash = 0, sse_bits = 0;
};

static void hash_result(LexRun& r, const lex1dx::Result& res) {
    r.bounds_hash = fnv1a(res.bounds.data(), res.bounds.size() * sizeof(int));
    r.centers_hash = fnv1a(res.centers.data(), res.centers.size() * sizeof(double));
    r.upper_hash = fnv1a(res.upper.data(), res.upper.size() * sizeof(double));
    r.sse_bits = bits_of(res.sse);
}

static LexRun run_lex(const std::vector<double>& sorted, int k, bool sig5) {
    LexRun r;
    lex1dx::Options o;
    o.mode = sig5 ? lex1dx::Mode::Sig5 : lex1dx::Mode::Tuned;
    o.coarse_groups = 0; // default M = max(4096, 32k)
    o.solver = lex1dx::Solver::Wilber;
    lex::par::Prof pf{};
    lex::par::prof() = &pf;
    const auto t_all = clk::now();
    lex1dx::Result res = lex1dx::cluster(sorted, k, o);
    r.post_s = secs(t_all, clk::now());
    lex::par::prof() = nullptr;
    r.prelude_s = pf.prelude;
    r.sort_phase_s = pf.sort;
    r.atoms_s = pf.atoms;
    r.collapse_s = pf.collapse;
    r.dp_s = pf.dp;
    r.refine_s = pf.refine;
    r.summarize_s = pf.summarize;
    r.group_s = 0; // grouping is inside the library Sig5 path; not split out
    r.sse = res.sse;
    r.D = res.D;
    r.Dprime = res.Dprime;
    r.atoms = res.Dprime;
    r.G = 0;
    r.k_eff = res.k();
    r.refine_sweeps = res.sweeps;
    r.refine_moves = res.moves;
    r.collapse_rounds = pf.rounds;
    r.collapse_merges = pf.merges;
    r.sig = res.sig;
    r.solver = res.solver_used;
    hash_result(r, res);
    return r;
}

static void usage() {
    std::fprintf(stderr,
        "usage: scale_cell sort IN.f64 OUT.f64 DATASET REPS\n"
        "       scale_cell {tuned|sig5|wilber} SORTED.f64 DATASET K REPS [EXACT_SSE] [--threads N|max]\n");
}

int main(int argc, char** argv) {
    int threads_req = 1; // 0 = max
    bool threads_max = false;
    std::vector<char*> pos;
    for (int i = 1; i < argc; ++i) {
        const std::string a = argv[i];
        if (a == "--threads") {
            if (i + 1 >= argc) { usage(); return 2; }
            const std::string v = argv[++i];
            if (v == "max") { threads_max = true; threads_req = 0; }
            else {
                char* end = nullptr;
                long t = std::strtol(v.c_str(), &end, 10);
                if (end == v.c_str() || *end || t < 1) {
                    std::fprintf(stderr, "bad --threads %s (want a positive int or max)\n", v.c_str());
                    return 2;
                }
                threads_req = static_cast<int>(t);
            }
        } else {
            pos.push_back(argv[i]);
        }
    }
    if (pos.empty()) { usage(); return 2; }
    const std::string method = pos[0];

    if (method == "sort") {
        if (pos.size() < 5) { usage(); return 2; }
        const char* path = pos[1];
        const char* outp = pos[2];
        const char* dataset = pos[3];
        const int reps = std::max(1, std::atoi(pos[4]));
        const std::vector<double> raw = load_f64(path);
        const std::size_t n = raw.size();
        std::vector<double> sort_t, sorted;
        for (int r = -1; r < reps; ++r) {
            std::vector<double> v = raw;
            const auto t0 = clk::now();
            for (double& x : v) x = x + 0.0;
            std::sort(v.begin(), v.end());
            const double t = secs(t0, clk::now());
            if (r >= 0) sort_t.push_back(t);
            if (r == -1) sorted = std::move(v);
        }
        int D = n ? 1 : 0;
        for (std::size_t i = 1; i < n; ++i) if (sorted[i] != sorted[i - 1]) ++D;
        FILE* out = std::fopen(outp, "wb");
        if (!out) { std::fprintf(stderr, "cannot write %s\n", outp); return 2; }
        if (std::fwrite(sorted.data(), 8, n, out) != n) return 2;
        std::fclose(out);
        std::printf("CELL dataset=%s method=sort k=0 M=0 n=%zu D=%d Dprime=%d status=ok "
                    "sort_s=%.6f post_s=0 peak_rss_mb=%.1f\n",
                    dataset, n, D, D, median(sort_t), peak_rss_mb());
        std::fflush(stdout);
        return 0;
    }

    if (pos.size() < 5) { usage(); return 2; }
    const char* path = pos[1];
    const char* dataset = pos[2];
    const int k = std::atoi(pos[3]);
    const int reps = std::max(1, std::atoi(pos[4]));
    const double exact_in = (pos.size() > 5) ? std::strtod(pos[5], nullptr) : 0.0;
    if (method != "tuned" && method != "sig5" && method != "wilber") {
        std::fprintf(stderr, "unknown method %s\n", method.c_str());
        return 2;
    }
    const std::size_t M = lex1dx::default_M(k);
    const int eff = (method == "wilber") ? 1 : set_threads(threads_max ? 0 : threads_req);
    const char* threads_label = (method == "wilber") ? "1" : (threads_max ? "max" : nullptr);
    char threads_buf[16];
    if (!threads_label) {
        std::snprintf(threads_buf, sizeof(threads_buf), "%d", threads_req);
        threads_label = threads_buf;
    }

    std::vector<double> sorted = load_f64(path);
    const std::size_t n = sorted.size();
    for (double& x : sorted) x = x + 0.0;
    if (!std::is_sorted(sorted.begin(), sorted.end())) {
        std::fprintf(stderr, "input is not sorted: %s\n", path);
        return 2;
    }
    int D = n ? 1 : 0;
    for (std::size_t i = 1; i < n; ++i) if (sorted[i] != sorted[i - 1]) ++D;
    const double sort_s = 0; // filled by the orchestrator from the sort cell

    if (method == "wilber") {
        if (static_cast<std::size_t>(k) >= n || k > D) {
            std::printf("CELL dataset=%s method=wilber k=%d M=0 n=%zu D=%d status=skip_k_ge_D "
                        "sort_s=%.6f peak_rss_mb=%.1f threads=1 eff_threads=1\n",
                        dataset, k, n, D, sort_s, peak_rss_mb());
            std::fflush(stdout);
            return 0;
        }
        std::vector<double> ts;
        double cost = 0, sse = 0;
        std::size_t path_n = 0;
        std::uint64_t sse_bits = 0;
        for (int r = -1; r < reps; ++r) {
            const auto t0 = clk::now();
            kmeans_wilber fn(sorted);
            fn.set_search_strategy(search_strategy::INTERPOLATION);
            auto res = fn.compute_and_report(static_cast<std::size_t>(k));
            const double t = secs(t0, clk::now());
            if (!res) {
                std::printf("CELL dataset=%s method=wilber k=%d M=0 n=%zu D=%d status=fail_null "
                            "sort_s=%.6f peak_rss_mb=%.1f threads=1 eff_threads=1\n",
                            dataset, k, n, D, sort_s, peak_rss_mb());
                return 4;
            }
            if (r >= 0) ts.push_back(t);
            if (r == reps - 1) {
                std::vector<int> b;
                for (auto it = res->path.rbegin(); it != res->path.rend(); ++it)
                    b.push_back(static_cast<int>(*it));
                cost = res->cost;
                sse = raw_sse(sorted, b);
                path_n = res->path.size();
                sse_bits = bits_of(sse);
            }
        }
        const int k_eff = static_cast<int>(path_n) - 1;
        char sh[17];
        hex64(sh, sse_bits);
        std::printf("CELL dataset=%s method=wilber k=%d M=0 n=%zu D=%d Dprime=%d status=ok "
                    "sort_s=%.6f post_s=%.6f dp_s=%.6f group_s=0 atoms_s=0 collapse_s=0 refine_s=0 "
                    "sse=%.17g lib_cost=%.17g exact_sse=%.17g ree_pct=0 coarse_sse=%.17g "
                    "k_eff=%d atoms=%zu G=%zu collapse_passes=0 collapse_merges=0 merges_per_pass=0 "
                    "refine_sweeps=0 refine_moves=0 reps=%d peak_rss_mb=%.1f "
                    "threads=1 eff_threads=1 bounds_hash=0 centers_hash=0 upper_hash=0 sse_bits=%s solver=wilber-interp\n",
                    dataset, k, n, D, D, sort_s, median(ts), median(ts),
                    sse, cost, sse, sse, k_eff, n, n, reps, peak_rss_mb(), sh);
        std::fflush(stdout);
        return 0;
    }

    const bool sig5 = (method == "sig5");
    (void)run_lex(sorted, k, sig5); // warm-up
    std::vector<double> post, grp, atm, col, dp, refn;
    LexRun last;
    for (int r = 0; r < reps; ++r) {
        LexRun x = run_lex(sorted, k, sig5);
        post.push_back(x.post_s); grp.push_back(x.group_s); atm.push_back(x.atoms_s);
        col.push_back(x.collapse_s); dp.push_back(x.dp_s); refn.push_back(x.refine_s);
        last = std::move(x);
    }
    const double ree = (exact_in > 0) ? (last.sse - exact_in) / exact_in * 100.0 : NAN;
    char bh[17], ch[17], uh[17], sh[17];
    hex64(bh, last.bounds_hash);
    hex64(ch, last.centers_hash);
    hex64(uh, last.upper_hash);
    hex64(sh, last.sse_bits);
    std::printf("CELL dataset=%s method=%s k=%d M=%zu n=%zu D=%d Dprime=%d status=ok "
                "sort_s=%.6f post_s=%.6f dp_s=%.6f group_s=%.6f atoms_s=%.6f collapse_s=%.6f refine_s=%.6f "
                "sse=%.17g lib_cost=0 exact_sse=%.17g ree_pct=%.6g coarse_sse=0 coarse_ree_pct=nan "
                "k_eff=%d atoms=%d G=%d collapse_passes=%d collapse_merges=%lld merges_per_pass=- "
                "refine_sweeps=%d refine_moves=%d reps=%d peak_rss_mb=%.1f "
                "threads=%s eff_threads=%d bounds_hash=%s centers_hash=%s upper_hash=%s sse_bits=%s "
                "solver=%s sig=%d prelude_s=%.6f sort_phase_s=%.6f summarize_s=%.6f\n",
                dataset, method.c_str(), k, M, n, last.D ? last.D : D, last.Dprime,
                sort_s, median(post), median(dp), median(grp), median(atm), median(col), median(refn),
                last.sse, exact_in, ree,
                last.k_eff, last.atoms, last.G, last.collapse_rounds, last.collapse_merges,
                last.refine_sweeps, last.refine_moves, reps, peak_rss_mb(),
                threads_label, eff, bh, ch, uh, sh, last.solver.c_str(), last.sig,
                last.prelude_s, last.sort_phase_s, last.summarize_s);
    std::fflush(stdout);
    return 0;
}
