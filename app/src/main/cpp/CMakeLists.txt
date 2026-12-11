cmake_minimum_required(VERSION 3.22)
project(trash_survivors LANGUAGES C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

option(AIWNIOS_ANDROID_RUNTIME "Launch the game inside the embedded Aiwnios HolyC runtime" OFF)

# The Android target is intentionally AArch64-only. Rust is a platform-layer
# static library; gameplay and game-state code remain in HolyC.
if(DEFINED ANDROID_ABI)
    set(TRASH_ANDROID_ABI "${ANDROID_ABI}")
else()
    set(TRASH_ANDROID_ABI "${CMAKE_ANDROID_ARCH_ABI}")
endif()
if(NOT TRASH_ANDROID_ABI STREQUAL "arm64-v8a")
    message(FATAL_ERROR "Trash Survivors currently supports only Android arm64-v8a.")
endif()

find_program(CARGO_EXECUTABLE cargo REQUIRED)
if(NOT CMAKE_ANDROID_NDK)
    message(FATAL_ERROR "The Android NDK root is required for the Rust linker.")
endif()
# Android Gradle passes ANDROID_PLATFORM=android-<minSdk>. CMAKE_SYSTEM_VERSION
# may be 1 in this AGP/NDK configuration, so do not use it as the Rust API level.
if(ANDROID_PLATFORM MATCHES "^android-([0-9]+)$")
    set(RUST_ANDROID_API "${CMAKE_MATCH_1}")
elseif(ANDROID_PLATFORM MATCHES "^([0-9]+)$")
    set(RUST_ANDROID_API "${CMAKE_MATCH_1}")
elseif(CMAKE_ANDROID_API MATCHES "^[0-9]+$")
    set(RUST_ANDROID_API "${CMAKE_ANDROID_API}")
else()
    message(FATAL_ERROR "Could not derive the Android minSdk API from ANDROID_PLATFORM.")
endif()
if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Windows")
    set(RUST_NDK_HOST windows-x86_64)
elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Darwin")
    if(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$")
        set(RUST_NDK_HOST darwin-arm64)
    else()
        set(RUST_NDK_HOST darwin-x86_64)
    endif()
else()
    set(RUST_NDK_HOST linux-x86_64)
endif()
set(RUST_ANDROID_LINKER
    "${CMAKE_ANDROID_NDK}/toolchains/llvm/prebuilt/${RUST_NDK_HOST}/bin/aarch64-linux-android${RUST_ANDROID_API}-clang")
if(NOT EXISTS "${RUST_ANDROID_LINKER}")
    message(FATAL_ERROR "NDK AArch64 API-level linker not found: ${RUST_ANDROID_LINKER}")
endif()

set(RUST_AUDIO_DIR "${CMAKE_CURRENT_LIST_DIR}/../rust-audio")
if(AIWNIOS_ANDROID_RUNTIME)
    set(RUST_AUDIO_BUILD_VARIANT aiwnios)
    set(RUST_AUDIO_FEATURE_ARGS --features aiwnios-runtime)
else()
    set(RUST_AUDIO_BUILD_VARIANT compatibility)
    set(RUST_AUDIO_FEATURE_ARGS)
endif()
set(RUST_AUDIO_TARGET_DIR "${CMAKE_CURRENT_BINARY_DIR}/rust-audio-target-${RUST_AUDIO_BUILD_VARIANT}")
set(RUST_AUDIO_LIBRARY "${RUST_AUDIO_TARGET_DIR}/aarch64-linux-android/release/libtrash_audio.a")
add_custom_command(
    OUTPUT "${RUST_AUDIO_LIBRARY}"
    COMMAND "${CMAKE_COMMAND}" -E env
        "CARGO_TARGET_DIR=${RUST_AUDIO_TARGET_DIR}"
        "CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER=${RUST_ANDROID_LINKER}"
        "RUSTFLAGS=-C relocation-model=pic"
        "${CARGO_EXECUTABLE}" build
            --manifest-path "${RUST_AUDIO_DIR}/Cargo.toml"
            --release
            --target aarch64-linux-android
            ${RUST_AUDIO_FEATURE_ARGS}
    WORKING_DIRECTORY "${RUST_AUDIO_DIR}"
    DEPENDS
        "${RUST_AUDIO_DIR}/Cargo.toml"
        "${RUST_AUDIO_DIR}/src/lib.rs"
    COMMENT "Building the Rust SDL audio mixer for Android arm64-v8a"
    VERBATIM
)
add_custom_target(trash_audio_rust_build DEPENDS "${RUST_AUDIO_LIBRARY}")
add_library(trash_audio STATIC IMPORTED GLOBAL)
set_target_properties(trash_audio PROPERTIES IMPORTED_LOCATION "${RUST_AUDIO_LIBRARY}")

# Emit 16-KiB-aligned ELF load segments for Android devices using 16-KiB pages.
add_link_options("-Wl,-z,max-page-size=16384")

set(SDL_SHARED ON CACHE BOOL "Build SDL2 shared library" FORCE)
set(SDL_STATIC OFF CACHE BOOL "Do not build SDL2 static library" FORCE)
set(SDL_TEST OFF CACHE BOOL "Disable SDL2 tests" FORCE)
set(SDL_TESTS OFF CACHE BOOL "Disable SDL2 tests" FORCE)
set(SDL_INSTALL OFF CACHE BOOL "Disable SDL2 installation targets" FORCE)

set(SDL2_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../../../libs/SDL2")
if(NOT EXISTS "${SDL2_SOURCE_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "SDL2 source is missing. Run scripts/prepare_sdl2.sh first.")
endif()
add_subdirectory("${SDL2_SOURCE_DIR}" SDL2 EXCLUDE_FROM_ALL)

# Aiwnios is pinned and patched by the APK workflow before Gradle configures
# this project. Build it as a PIC static library so libmain.so can host the
# same HolyC runtime instead of shipping a separate Linux executable.
set(AIWNIOS_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../../../libs/Aiwnios")
if(NOT EXISTS "${AIWNIOS_SOURCE_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "Aiwnios source is missing. Run the pinned Aiwnios preparation step first.")
endif()

set(AIWN_BACKEND "MIR" CACHE STRING "Aiwnios code generator" FORCE)
set(AIWN_LTO OFF CACHE BOOL "Keep Android Aiwnios static runtime link deterministic" FORCE)
set(AIWN_EMBEDDED_RUNTIME ON CACHE BOOL "Build Aiwnios as an embeddable runtime" FORCE)
set(BUILD_HCRT OFF CACHE BOOL "Do not run an Android target bootstrap at build time" FORCE)
set(AIWN_SKIP_BOOTSTRAP ON CACHE BOOL "Do not run an Android target bootstrap at build time" FORCE)
add_subdirectory("${AIWNIOS_SOURCE_DIR}" Aiwnios EXCLUDE_FROM_ALL)

set(MAIN_SOURCES
    sdl_bridge.c
    aiwnios_game_symbols.c
)

if(AIWNIOS_ANDROID_RUNTIME)
    # Native HolyC execution is the production path for the experimental APK.
    # Do not include the generated C translation of the game.
else()
    set(HOLYC_GAME_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../build/generated/holyc/game.c")
    if(NOT EXISTS "${HOLYC_GAME_SOURCE}")
        message(FATAL_ERROR "Generated HolyC C file is missing. Build the legacy APK with scripts/holyc_transpile.py or enable AIWNIOS_ANDROID_RUNTIME.")
    endif()
    list(APPEND MAIN_SOURCES "${HOLYC_GAME_SOURCE}")
endif()

add_library(main SHARED ${MAIN_SOURCES})
add_dependencies(main trash_audio_rust_build)

target_include_directories(main PRIVATE "${CMAKE_CURRENT_LIST_DIR}")
target_compile_definitions(main PRIVATE SDL_MAIN_HANDLED=1)
if(AIWNIOS_ANDROID_RUNTIME)
    target_compile_definitions(main PRIVATE AIWNIOS_ANDROID_RUNTIME=1)
endif()
target_compile_options(main PRIVATE -Wall -Wextra -Werror=return-type)
target_link_libraries(main PRIVATE SDL2 SDL2main aiwnios trash_audio android log m dl)

# Aiwnios' MIR backend is C++, while the game and SDL bridge are C. CMake
# would otherwise select clang (the C linker driver) for this mixed static
# dependency graph and omit libc++ symbols from the Android shared object.
set_target_properties(main PROPERTIES LINKER_LANGUAGE CXX)
# Force extraction of the Aiwnios entrypoint from its static archive. The
# runtime is linked now; the existing SDL_main remains the default boot path.
target_link_options(main PRIVATE "-Wl,-u,AiwniosMain")
