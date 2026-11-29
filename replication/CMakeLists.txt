cmake_minimum_required(VERSION 3.21)
project(lex1dx_replication LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

set(THREADS_PREFER_PTHREAD_FLAG ON)
find_package(Threads REQUIRED)

# Vendored Boost.Sort headers (no system Boost required). Must be set before
# add_subdirectory(lex1dx) so lex1dx's find_path / include path sees them.
set(LEX1DX_BOOST_SORT_INCLUDE "${CMAKE_CURRENT_SOURCE_DIR}/vendor/boost_sort"
    CACHE PATH "Boost.Sort include root (contains boost/sort/...)" FORCE)
list(PREPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_SOURCE_DIR}/vendor/boost_sort")

set(LEX1DX_BUILD_TESTS OFF CACHE BOOL "Do not build lex1dx tests in this pack" FORCE)
set(LEX1DX_BUILD_CLI OFF CACHE BOOL "Do not build lex1dx_dump in this pack" FORCE)
add_subdirectory(lex1dx)

# Ensure the vendored header is on the compile line even if find_path used a cache hit.
target_include_directories(lex1dx PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/vendor/boost_sort")

add_executable(scale_cell bench/scale_cell.cpp
  bench/weighted_wilber/interval_sum.cpp
  bench/weighted_wilber/kmeans_wilber.cpp)
target_include_directories(scale_cell PRIVATE
  lex1dx/cpp/include
  lex1dx/cpp/src
  bench
  bench/weighted_wilber)
target_link_libraries(scale_cell PRIVATE lex1dx::lex1dx Threads::Threads)
lex_strict_fp(scale_cell)

add_executable(fp_env bench/fp_env.cpp)
lex_strict_fp(fp_env)
# Record the floating-point-relevant flags of each build for the CI summary (build/fp_flags_<config>.txt).
file(GENERATE OUTPUT "${CMAKE_BINARY_DIR}/fp_flags_$<CONFIG>.txt" CONTENT
"compiler=${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION}
CMAKE_CXX_FLAGS=${CMAKE_CXX_FLAGS}
config_flags=$<$<CONFIG:Release>:${CMAKE_CXX_FLAGS_RELEASE}>
lex1dx_options=$<TARGET_PROPERTY:lex1dx,COMPILE_OPTIONS>
scale_cell_options=$<TARGET_PROPERTY:scale_cell,COMPILE_OPTIONS>
")
add_executable(f32_to_f64 bench/f32_to_f64.cpp)
add_executable(txt_to_f64 bench/txt_to_f64.cpp)
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(scale_cell PRIVATE -Wall -Wextra)
  target_compile_options(f32_to_f64 PRIVATE -Wall -Wextra)
  target_compile_options(txt_to_f64 PRIVATE -Wall -Wextra)
endif()

add_executable(e2e_cell bench/e2e_cell.cpp)
target_include_directories(e2e_cell PRIVATE
  lex1dx/cpp/include
  lex1dx/cpp/src)
target_link_libraries(e2e_cell PRIVATE lex1dx::lex1dx Threads::Threads)
lex_strict_fp(e2e_cell)

add_executable(timer_check bench/timer_check.cpp)
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(e2e_cell PRIVATE -Wall -Wextra)
  target_compile_options(timer_check PRIVATE -Wall -Wextra)
endif()

# ---- controls (bench-only) --------------------------------------------------
set(CTRL_WW bench/weighted_wilber/interval_sum.cpp bench/weighted_wilber/kmeans_wilber.cpp)
set(CTRL_INC lex1dx/cpp/include lex1dx/cpp/src bench bench/weighted_wilber vendor/boost_sort)
add_executable(controls_cell bench/controls_cell.cpp ${CTRL_WW})
target_include_directories(controls_cell PRIVATE ${CTRL_INC})
target_link_libraries(controls_cell PRIVATE lex1dx::lex1dx Threads::Threads)
lex_strict_fp(controls_cell)

# The same library sources with the Atoms build replaced by the relaxed bench copy.
add_library(lex1dx_relaxed STATIC
  bench/relaxed/atoms_relaxed.cpp
  lex1dx/cpp/src/collapse.cpp lex1dx/cpp/src/refine.cpp lex1dx/cpp/src/exact.cpp
  lex1dx/cpp/src/sort.cpp lex1dx/cpp/src/lex.cpp lex1dx/cpp/src/lex1dx.cpp
  lex1dx/third_party/kmeans1d/interval_sum.cpp lex1dx/third_party/kmeans1d/kmeans_wilber.cpp)
target_include_directories(lex1dx_relaxed PUBLIC lex1dx/cpp/include
  PRIVATE lex1dx/cpp/src lex1dx/third_party/kmeans1d vendor/boost_sort)
target_link_libraries(lex1dx_relaxed PUBLIC Threads::Threads)
lex_strict_fp(lex1dx_relaxed)
add_executable(controls_relaxed bench/controls_cell.cpp ${CTRL_WW})
target_include_directories(controls_relaxed PRIVATE ${CTRL_INC})
target_compile_definitions(controls_relaxed PRIVATE LEX_RELAXED_ATOMS=1)
target_link_libraries(controls_relaxed PRIVATE lex1dx_relaxed Threads::Threads)
lex_strict_fp(controls_relaxed)

# ---- timing cell (bench-only) -----------------------------------------------------
add_executable(timing_cell bench/timing_cell.cpp)
target_include_directories(timing_cell PRIVATE lex1dx/cpp/include lex1dx/cpp/src)
target_link_libraries(timing_cell PRIVATE lex1dx::lex1dx Threads::Threads)
lex_strict_fp(timing_cell)
add_executable(timing_relaxed bench/timing_cell.cpp)
target_include_directories(timing_relaxed PRIVATE lex1dx/cpp/include lex1dx/cpp/src)
target_compile_definitions(timing_relaxed PRIVATE LEX_RELAXED_ATOMS=1)
target_link_libraries(timing_relaxed PRIVATE lex1dx_relaxed Threads::Threads)
lex_strict_fp(timing_relaxed)

# ---- bandwidth/tax/phases cell (bench-only) -----------------------------
add_executable(bw_tax_cell bench/bw_tax_cell.cpp)
target_include_directories(bw_tax_cell PRIVATE lex1dx/cpp/include lex1dx/cpp/src)
target_link_libraries(bw_tax_cell PRIVATE lex1dx::lex1dx Threads::Threads)
lex_strict_fp(bw_tax_cell)
