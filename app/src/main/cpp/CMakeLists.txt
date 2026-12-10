cmake_minimum_required(VERSION 3.22)
project(trash_survivors LANGUAGES C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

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

option(AIWNIOS_ANDROID_RUNTIME "Launch the game inside the embedded Aiwnios HolyC runtime" OFF)

set(MAIN_SOURCES
    sdl_bridge.c
    aiwnios_game_symbols.c
)

if(AIWNIOS_ANDROID_RUNTIME)
    # Native HolyC execution is the production path for the experimental APK.
    # Do not include the generated C translation of the game.
    list(APPEND MAIN_SOURCES)
else()
    set(HOLYC_GAME_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../build/generated/holyc/game.c")
    if(NOT EXISTS "${HOLYC_GAME_SOURCE}")
        message(FATAL_ERROR "Generated HolyC C file is missing. Build the legacy APK with scripts/holyc_transpile.py or enable AIWNIOS_ANDROID_RUNTIME.")
    endif()
    list(APPEND MAIN_SOURCES "${HOLYC_GAME_SOURCE}")
endif()

add_library(main SHARED ${MAIN_SOURCES})

target_include_directories(main PRIVATE "${CMAKE_CURRENT_LIST_DIR}")
target_compile_definitions(main PRIVATE SDL_MAIN_HANDLED=1)
if(AIWNIOS_ANDROID_RUNTIME)
    target_compile_definitions(main PRIVATE AIWNIOS_ANDROID_RUNTIME=1)
endif()
target_compile_options(main PRIVATE -Wall -Wextra -Werror=return-type)
target_link_libraries(main PRIVATE SDL2 SDL2main android log m aiwnios)

# Aiwnios' MIR backend is C++, while the game and SDL bridge are C. CMake
# would otherwise select clang (the C linker driver) for this mixed static
# dependency graph and omit libc++ symbols from the Android shared object.
set_target_properties(main PROPERTIES LINKER_LANGUAGE CXX)
# Force extraction of the Aiwnios entrypoint from its static archive. The
# runtime is linked now; the existing SDL_main remains the default boot path.
target_link_options(main PRIVATE "-Wl,-u,AiwniosMain")
