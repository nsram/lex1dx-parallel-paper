// Public-API output dump: one line per case with hashes of bounds, centers, upper and the SSE bits.
#include "lex1dx/lex1dx.hpp"
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <random>
#include <string>
#include <cmath>
static uint64_t fnv(const void* p, size_t n) { uint64_t h = 1469598103934665603ull; auto* b = (const unsigned char*)p; for (size_t i = 0; i < n; ++i) { h ^= b[i]; h *= 1099511628211ull; } return h; }
static std::vector<double> gen(int shape, size_t n, uint64_t seed) {
    std::mt19937_64 g(seed); std::normal_distribution<double> nd(0, 1); std::uniform_real_distribution<double> ud(0, 1);
    std::vector<double> v(n);
    for (size_t i = 0; i < n; ++i) switch (shape) {
        case 0: v[i] = ud(g); break;
        case 1: v[i] = nd(g); break;
        case 2: v[i] = std::exp(nd(g)); break;
        case 3: v[i] = std::round(nd(g) * 20) / 4; break;           // discrete, heavy ties
        case 4: v[i] = (double)(g() % 1000); break;                 // integers
        case 5: v[i] = 1e9 + ud(g); break;                          // large offset
        case 6: v[i] = (i % 3 ? 1.0 : 1e-12) + 1e-13 * ud(g); break;
        case 7: v[i] = ud(g) < 0.5 ? nd(g) * 1e-3 : 1e6 + nd(g); break;
        case 8: v[i] = 42.0; break;
        default: v[i] = (g() % 7) * 1e300 * ud(g); break;
    }
    return v;
}
int main() {
    int line = 0;
    for (int shape = 0; shape < 10; ++shape)
      for (size_t n : {size_t(1000), size_t(20000), size_t(150000)})
        for (int k : {1, 2, 17, 64, 256})
          for (int mode = 0; mode < 3; ++mode)
            for (int weighted = 0; weighted < 2; ++weighted) {
                if (mode == 2 && n > 20000) continue;
                auto x = gen(shape, n, 1000 + shape * 31 + n % 97);
                std::vector<double> w;
                if (weighted) { w.resize(n); std::mt19937_64 g(5 + shape); std::uniform_real_distribution<double> ud(0.1, 3); for (auto& a : w) a = ud(g); }
                lex1dx::Options o; o.mode = mode == 0 ? lex1dx::Mode::Tuned : mode == 1 ? lex1dx::Mode::Sig5 : lex1dx::Mode::Exact;
                if (mode == 2) o.coarse_groups = 0;
                std::string out;
                char buf[256];
                try {
                    lex1dx::Result r = weighted ? lex1dx::cluster(x, w, k, o) : lex1dx::cluster(x, k, o);
                    uint64_t sb; double s = r.sse; std::memcpy(&sb, &s, 8);
                    std::snprintf(buf, sizeof buf, "b=%016llx c=%016llx u=%016llx sse=%016llx nb=%zu", (unsigned long long)fnv(r.bounds.data(), r.bounds.size() * sizeof(int)), (unsigned long long)fnv(r.centers.data(), r.centers.size() * 8), (unsigned long long)fnv(r.upper.data(), r.upper.size() * 8), (unsigned long long)sb, r.bounds.size());
                    out = buf;
                } catch (const std::exception& e) { out = std::string("throw:") + e.what(); }
                std::printf("%d shape=%d n=%zu k=%d mode=%d w=%d %s\n", line++, shape, n, k, mode, weighted, out.c_str());
            }
}
