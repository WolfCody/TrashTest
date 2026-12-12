cmake_minimum_required(VERSION 3.22)
project(trash_aiwnios_platform_ffi_smoke LANGUAGES C CXX ASM)

if(NOT DEFINED AIWNIOS_SOURCE_DIR OR NOT IS_DIRECTORY "${AIWNIOS_SOURCE_DIR}")
    message(FATAL_ERROR "AIWNIOS_SOURCE_DIR must point to the pinned Aiwnios checkout")
endif()
if(NOT DEFINED TRASH_REPOSITORY_ROOT OR NOT IS_DIRECTORY "${TRASH_REPOSITORY_ROOT}")
    message(FATAL_ERROR "TRASH_REPOSITORY_ROOT must point to the TrashTest checkout")
endif()

# Build the same embedded runtime shape that Android links, but execute it on
# the native ARM64 runner so the smoke reaches the real Aiwnios JIT/FFI path.
set(AIWN_EMBEDDED_RUNTIME ON CACHE BOOL "Build Aiwnios as an embeddable runtime" FORCE)
set(BUILD_HCRT OFF CACHE BOOL "Do not build a second bootstrap image" FORCE)
set(AIWN_SKIP_BOOTSTRAP ON CACHE BOOL "Do not run the target bootstrap" FORCE)
set(AIWN_BACKEND MIR CACHE STRING "Use the MIR JIT backend" FORCE)
set(AIWN_LTO OFF CACHE BOOL "Keep the smoke link deterministic" FORCE)

add_subdirectory("${AIWNIOS_SOURCE_DIR}" aiwnios-source)

add_executable(aiwnios-platform-ffi-smoke
    platform_ffi_runner.c
    "${TRASH_REPOSITORY_ROOT}/app/src/main/cpp/aiwnios_game_symbols.c"
)
target_include_directories(aiwnios-platform-ffi-smoke PRIVATE
    "${TRASH_REPOSITORY_ROOT}/app/src/main/cpp"
)
target_compile_options(aiwnios-platform-ffi-smoke PRIVATE
    -Wall -Wextra -Werror=return-type
)
target_link_libraries(aiwnios-platform-ffi-smoke PRIVATE aiwnios)
