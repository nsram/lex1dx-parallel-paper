// Timer validation for a TOMS RCR artifact.
// Measures std::chrono::steady_clock resolution (minimum non-zero delta
// over many now() pairs) and checks a short busy-wait and a nanosleep
// against the same clock.
#include <chrono>
#include <cmath>
#include <cstdio>
#include <ctime>
#include <thread>
#include <vector>
#include <algorithm>

using clk = std::chrono::steady_clock;

static double secs(clk::time_point a, clk::time_point b) {
    return std::chrono::duration<double>(b - a).count();
}

int main() {
    // Resolution: smallest positive delta among many consecutive now() calls.
    double min_pos = 1e9;
    int zeros = 0, samples = 0;
    auto a = clk::now();
    for (int i = 0; i < 200000; ++i) {
        auto b = clk::now();
        const double d = secs(a, b);
        ++samples;
        if (d <= 0) ++zeros;
        else if (d < min_pos) min_pos = d;
        a = b;
    }

    // Busy-wait roughly 50 ms.
    const double target_busy = 0.050;
    const auto t0 = clk::now();
    volatile double acc = 0;
    while (secs(t0, clk::now()) < target_busy) acc += 1.0;
    const double busy = secs(t0, clk::now());

    // nanosleep 20 ms.
    const double target_sleep = 0.020;
    const auto s0 = clk::now();
    std::this_thread::sleep_for(std::chrono::duration<double>(target_sleep));
    const double slept = secs(s0, clk::now());

    std::printf("TIMER clock=std::chrono::steady_clock\n");
    std::printf("TIMER samples=%d zero_deltas=%d min_positive_s=%.3e (%.1f ns)\n",
                samples, zeros, min_pos, min_pos * 1e9);
    std::printf("TIMER busy_target_s=%.3f busy_measured_s=%.6f rel_err=%.3f\n",
                target_busy, busy, (busy - target_busy) / target_busy);
    std::printf("TIMER sleep_target_s=%.3f sleep_measured_s=%.6f rel_err=%.3f\n",
                target_sleep, slept, (slept - target_sleep) / target_sleep);
    // Pass if we saw a positive resolution below 1 us (typical for steady_clock)
    // and the busy-wait is within 50% of the request (very loose; this is a
    // sanity check, not a calibration of the sleep path).
    const bool ok = (min_pos > 0 && min_pos < 1e-6 && busy > 0.5 * target_busy && busy < 2.0 * target_busy);
    std::printf("TIMER status=%s\n", ok ? "ok" : "fail");
    return ok ? 0 : 1;
}
