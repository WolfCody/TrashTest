cmake_minimum_required(VERSION 3.22)
project(trash_survivors LANGUAGES C)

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

set(HOLYC_GAME_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../build/generated/holyc/game.c")
if(NOT EXISTS "${HOLYC_GAME_SOURCE}")
    message(FATAL_ERROR "Generated HolyC C file is missing. Run scripts/holyc_lint.py and scripts/holyc_transpile.py first.")
endif()

add_library(main SHARED
    sdl_bridge.c
    aiwnios_game_symbols.c
    "${HOLYC_GAME_SOURCE}"
)

target_include_directories(main PRIVATE "${CMAKE_CURRENT_LIST_DIR}")
target_compile_definitions(main PRIVATE SDL_MAIN_HANDLED=1)
target_compile_options(main PRIVATE -Wall -Wextra -Werror=return-type)
target_link_libraries(main PRIVATE SDL2 SDL2main android log m)
