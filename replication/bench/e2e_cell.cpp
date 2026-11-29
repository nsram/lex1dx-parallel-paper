// Unsorted end-to-end cell: time one lex1dx::cluster() call on UNSORTED input.
//   e2e_cell {tuned|sig5} UNSORTED.f64 DATASET K REPS --threads N|max --sort serial|parallel
//
// --sort serial   : std::sort inside the library (par_sort off), even if other
//                   phases run in parallel.
// --sort parallel : Boost.Sort block_indirect_sort (par_sort on) when threads>1;
//                   at threads=1 this is the same as serial (all par_* off).
// The wall time is the full cluster() call (canonicalize, sort-or-skip, and
// the post-sort pipeline). sort_phase_s comes from the internal profiler.
// Does not edit library source; only sets the internal lex::par config.
#include "lex1dx/lex1dx.hpp"
#include "par.hpp"

#include <sys/resource.h>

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
    struct rusage ru;
    getrusage(RUSAGE_SELF, &ru);
#if defined(__APPLE__)
    return static_cast<double>(ru.ru_maxrss) / (1024.0 * 1024.0);
#else
    return static_cast<double>(ru.ru_maxrss) / 1024.0;
#endif
}
static std::uint64_t fnv1a(const void* p, std::size_t n) {
    auto b = static_cast<const unsigned char*>(p);
    std::uint64_t h = 14695981039346656037ull;
    for (std::size_t i = 0; i < n; ++i) { h ^= b[i]; h *= 1099511628211ull; }
    return h;
}
static void hex64(char* out, std::uint64_t v) {
    static const char* d = "0123456789abcdef";
    for (int i = 15; i >= 0; --i) { out[i] = d[v & 0xF]; v >>= 4; }
    out[16] = 0;
}
static std::uint64_t bits_of(double x) {
    std::uint64_t u; std::memcpy(&u, &x, 8); return u;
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

// nt<=0 means "max". threads==1 is the serial reference (all par_* off).
// par_sort is independent of the other switches so we can time an 8-thread
// post-sort pipeline with a serial std::sort.
static int set_threads(int nt, bool want_par_sort) {
    auto& c = lex::par::cfg();
    if (nt <= 0) {
        int hw = static_cast<int>(std::thread::hardware_concurrency());
        c.threads = hw < 1 ? 1 : hw;
    } else {
        c.threads = nt < 1 ? 1 : nt;
    }
    const bool par = c.threads > 1;
    c.par_sort = par && want_par_sort;
    c.par_collapse = par;
    c.par_misc = par;
    c.auto_rule = false;
    c.min_par = 1;
    return c.threads;
}

struct LexRun {
    double e2e_s = 0, prelude_s = 0, sort_phase_s = 0, summarize_s = 0;
    double atoms_s = 0, collapse_s = 0, dp_s = 0, refine_s = 0;
    double sse = 0;
    int D = 0, Dprime = 0, k_eff = 0, sig = 0;
    int refine_sweeps = 0, refine_moves = 0;
    std::string solver;
    std::uint64_t bounds_hash = 0, centers_hash = 0, upper_hash = 0, sse_bits = 0;
};

static LexRun run_lex(const std::vector<double>& raw, int k, bool sig5) {
    LexRun r;
    lex1dx::Options o;
    o.mode = sig5 ? lex1dx::Mode::Sig5 : lex1dx::Mode::Tuned;
    o.coarse_groups = 0;
    o.solver = lex1dx::Solver::Wilber;
    lex::par::Prof pf{};
    lex::par::prof() = &pf;
    // cluster() takes a const span/vector and copies internally (prelude). Do not
    // add a second copy in the timed region.
    const auto t0 = clk::now();
    lex1dx::Result res = lex1dx::cluster(raw, k, o);
    r.e2e_s = secs(t0, clk::now());
    lex::par::prof() = nullptr;
    r.prelude_s = pf.prelude;
    r.sort_phase_s = pf.sort;
    r.atoms_s = pf.atoms;
    r.collapse_s = pf.collapse;
    r.dp_s = pf.dp;
    r.refine_s = pf.refine;
    r.summarize_s = pf.summarize;
    r.sse = res.sse;
    r.D = res.D;
    r.Dprime = res.Dprime;
    r.k_eff = res.k();
    r.refine_sweeps = res.sweeps;
    r.refine_moves = res.moves;
    r.sig = res.sig;
    r.solver = res.solver_used;
    r.bounds_hash = fnv1a(res.bounds.data(), res.bounds.size() * sizeof(int));
    r.centers_hash = fnv1a(res.centers.data(), res.centers.size() * sizeof(double));
    r.upper_hash = fnv1a(res.upper.data(), res.upper.size() * sizeof(double));
    r.sse_bits = bits_of(res.sse);
    return r;
}

static void usage() {
    std::fprintf(stderr,
        "usage: e2e_cell {tuned|sig5} UNSORTED.f64 DATASET K REPS "
        "[--threads N|max] [--sort serial|parallel]\n");
}

int main(int argc, char** argv) {
    int threads_req = 1;
    bool threads_max = false;
    std::string sort_mode = "serial";
    std::vector<char*> pos;
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--threads") {
            if (i + 1 >= argc) { usage(); return 2; }
            std::string v = argv[++i];
            if (v == "max") { threads_max = true; threads_req = 0; }
            else {
                char* end = nullptr;
                long t = std::strtol(v.c_str(), &end, 10);
                if (!end || *end || t < 1) {
                    std::fprintf(stderr, "bad --threads %s\n", v.c_str());
                    return 2;
                }
                threads_req = static_cast<int>(t);
            }
        } else if (a == "--sort") {
            if (i + 1 >= argc) { usage(); return 2; }
            sort_mode = argv[++i];
            if (sort_mode != "serial" && sort_mode != "parallel") {
                std::fprintf(stderr, "bad --sort %s (want serial or parallel)\n", sort_mode.c_str());
                return 2;
            }
        } else {
            pos.push_back(argv[i]);
        }
    }
    if (pos.size() < 5) { usage(); return 2; }
    const std::string method = pos[0];
    const char* path = pos[1];
    const char* dataset = pos[2];
    const int k = std::atoi(pos[3]);
    const int reps = std::atoi(pos[4]);
    if ((method != "tuned" && method != "sig5") || k < 1 || reps < 1) { usage(); return 2; }

    const bool want_par_sort = (sort_mode == "parallel");
    const int eff = set_threads(threads_max ? 0 : threads_req, want_par_sort);
    const char* threads_label = threads_max ? "max" : nullptr;
    char threads_buf[16];
    if (!threads_label) {
        std::snprintf(threads_buf, sizeof(threads_buf), "%d", threads_req);
        threads_label = threads_buf;
    }

    const std::vector<double> raw = load_f64(path);
    const std::size_t n = raw.size();
    // Confirm the file is not already the packed sorted work file: we still
    // run either way; is_sorted is informational.
    std::vector<double> tmp = raw;
    for (double& x : tmp) x = x + 0.0;
    const bool already = std::is_sorted(tmp.begin(), tmp.end());

    const bool sig5 = (method == "sig5");
    (void)run_lex(raw, k, sig5); // warm-up
    std::vector<double> e2e, srt, postish;
    LexRun last;
    for (int r = 0; r < reps; ++r) {
        last = run_lex(raw, k, sig5);
        e2e.push_back(last.e2e_s);
        srt.push_back(last.sort_phase_s);
    }
    char bh[17], ch[17], uh[17], sh[17];
    hex64(bh, last.bounds_hash);
    hex64(ch, last.centers_hash);
    hex64(uh, last.upper_hash);
    hex64(sh, last.sse_bits);
    const char* sort_impl = (want_par_sort && eff > 1) ? "boost_block_indirect" : "std_sort";
    std::printf("CELL dataset=%s method=%s k=%d n=%zu status=ok "
                "e2e_s=%.6f sort_phase_s=%.6f prelude_s=%.6f atoms_s=%.6f collapse_s=%.6f "
                "dp_s=%.6f refine_s=%.6f summarize_s=%.6f "
                "sse=%.17g k_eff=%d D=%d Dprime=%d "
                "refine_sweeps=%d refine_moves=%d reps=%d peak_rss_mb=%.1f "
                "threads=%s eff_threads=%d sort_mode=%s sort_impl=%s input_sorted=%d "
                "bounds_hash=%s centers_hash=%s upper_hash=%s sse_bits=%s "
                "solver=%s sig=%d par_sort=%d\n",
                dataset, method.c_str(), k, n,
                median(e2e), median(srt), last.prelude_s, last.atoms_s, last.collapse_s,
                last.dp_s, last.refine_s, last.summarize_s,
                last.sse, last.k_eff, last.D, last.Dprime,
                last.refine_sweeps, last.refine_moves, reps, peak_rss_mb(),
                threads_label, eff, sort_mode.c_str(), sort_impl, already ? 1 : 0,
                bh, ch, uh, sh, last.solver.c_str(), last.sig,
                (want_par_sort && eff > 1) ? 1 : 0);
    std::fflush(stdout);
    return 0;
}
