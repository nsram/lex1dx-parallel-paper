// 0.1.7 identity: paper.cpp from lex015_collapse_perf with M and k as arguments. Same dump().
// argv: <f64> <tuned|sig5> <sorted|shuffled> <wilber|ckmeans> <M> <k> <out-path>
#include <lex1dx/lex1dx.hpp>
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <random>
#include <string>
#include <vector>

using lex1dx::Options;
using lex1dx::Result;
using lex1dx::Mode;
using lex1dx::Solver;

static void dump(FILE* out, const char* name, const Result& r) {
  std::fprintf(out, "#CELL %s\n", name);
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

int main(int argc, char** argv) {
  if (argc != 8) {
    std::fprintf(stderr, "usage: paper <f64> <tuned|sig5> <sorted|shuffled> <wilber|ckmeans> <M> <k> <out>\n");
    return 2;
  }
  const char* path = argv[1];
  const std::string mode = argv[2];
  const std::string order = argv[3];
  const std::string solver = argv[4];
  const std::size_t Marg = std::strtoull(argv[5], nullptr, 10);
  const int karg = std::atoi(argv[6]);
  const char* out_path = argv[7];

  FILE* f = std::fopen(path, "rb");
  if (!f) { std::perror(path); return 2; }
  constexpr std::size_t NEXPECT = 8388608;
  std::vector<double> x(NEXPECT);
  const std::size_t got = std::fread(x.data(), 8, x.size(), f);
  std::fclose(f);
  if (got != NEXPECT) {
    std::fprintf(stderr, "error: %s: expected %zu doubles, got %zu\n", path, NEXPECT, got);
    return 2;
  }

  if (order == "sorted") {
    // Explicit presort is outside the timer.
    std::sort(x.begin(), x.end());
  } else if (order == "shuffled") {
    std::mt19937_64 g(20261201);
    std::shuffle(x.begin(), x.end(), g);
  } else {
    std::fprintf(stderr, "error: order must be sorted or shuffled, got %s\n", order.c_str());
    return 2;
  }

  Options o;
  if (mode == "sig5") o.mode = Mode::Sig5;
  else if (mode == "tuned") o.mode = Mode::Tuned;
  else { std::fprintf(stderr, "error: mode must be tuned or sig5, got %s\n", mode.c_str()); return 2; }
  o.coarse_groups = Marg;
  if (solver == "ckmeans") o.solver = Solver::Ckmeans;
  else if (solver == "wilber") o.solver = Solver::Wilber;
  else { std::fprintf(stderr, "error: solver must be wilber or ckmeans, got %s\n", solver.c_str()); return 2; }

  const auto t0 = std::chrono::steady_clock::now();
  Result r = lex1dx::cluster(x, karg, o);
  const double secs = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
#ifdef HAS_GUARD
  std::fprintf(stderr, "guarded=%d candidate=%d\n", (int)r.guarded, r.candidate);
#endif
  std::fprintf(stderr, "time_s=%.6f n=%zu mode=%s order=%s solver=%s (cluster only; presort excluded)\n",
               secs, got, mode.c_str(), order.c_str(), solver.c_str());

  FILE* out = std::fopen(out_path, "w");
  if (!out) { std::perror(out_path); return 2; }
  char name[256];
  std::snprintf(name, sizeof name, "paper/%s/%s/%s", mode.c_str(), order.c_str(), solver.c_str());
  // Include the basename of the data file so the cell name is unique per dist.
  const char* base = std::strrchr(path, '/');
  base = base ? base + 1 : path;
  std::snprintf(name, sizeof name, "paper/%s/%s/%s/%s/M%zu/k%d", base, mode.c_str(), order.c_str(), solver.c_str(), Marg, karg);
  dump(out, name, r);
  std::fputs("#END\n", out);
  if (std::fflush(out) != 0) { std::perror("fflush"); std::fclose(out); return 2; }
  std::fclose(out);
  return 0;
}
