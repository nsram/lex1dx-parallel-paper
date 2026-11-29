// Floating-point environment of this build, for the CI identity summary: compiler, long double format,
// evaluation method and whether the compiler reports fast FMA. Built with the same lex_strict_fp flags as scale_cell.
#include <cfloat>
#include <cstdio>

int main() {
#if defined(_MSC_VER) && !defined(__clang__)
    std::printf("compiler_macro=MSVC _MSC_FULL_VER=%d\n", _MSC_FULL_VER);
#elif defined(__clang__)
    std::printf("compiler_macro=clang %s\n", __clang_version__);
#elif defined(__GNUC__)
    std::printf("compiler_macro=gcc %s\n", __VERSION__);
#else
    std::printf("compiler_macro=unknown\n");
#endif
    std::printf("sizeof_long_double=%zu\n", sizeof(long double));
    std::printf("LDBL_MANT_DIG=%d\n", LDBL_MANT_DIG);
    std::printf("DBL_MANT_DIG=%d\n", DBL_MANT_DIG);
    std::printf("FLT_EVAL_METHOD=%d\n", (int)FLT_EVAL_METHOD);
#if defined(__FP_FAST_FMA)
    std::printf("FP_FAST_FMA_macro=1\n");
#else
    std::printf("FP_FAST_FMA_macro=0\n");
#endif
    return 0;
}
