#!/usr/bin/env python3
"""Apply the pinned Aiwnios Android embedding changes with strict anchor checks.

The original checked-in .patch used bare "@@" hunk markers and was rejected by
git apply. This script performs the same small, version-pinned transformations
only when every expected upstream fragment occurs exactly once.
"""
from __future__ import annotations

import argparse
from pathlib import Path


def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    if new in text:
        return  # idempotent when a CI step is retried in the same workspace
    count = text.count(old)
    if count != 1:
        raise RuntimeError(
            f"{path}: expected exactly one upstream anchor, found {count}: "
            f"{old[:100]!r}"
        )
    path.write_text(text.replace(old, new, 1), encoding="utf-8")


def apply(root: Path) -> None:
    cmake = root / "CMakeLists.txt"
    replace_once(
        cmake,
        'option(AIWN_BOOT_DEBUG "Run the bootstrap with -db" ON)\n',
        '''option(AIWN_BOOT_DEBUG "Run the bootstrap with -db" ON)

option(AIWN_EMBEDDED_RUNTIME "Build Aiwnios as an embeddable Android runtime library" OFF)
if (AIWN_EMBEDDED_RUNTIME)
  # Android cross-builds must not execute the target binary as a host bootstrap.
  set(BUILD_HCRT OFF CACHE BOOL "Do not run target bootstrap during cross-build" FORCE)
  set(AIWN_SKIP_BOOTSTRAP ON CACHE BOOL "Do not run target bootstrap during cross-build" FORCE)
  set(CMAKE_POSITION_INDEPENDENT_CODE ON)
endif ()
''',
    )
    replace_once(
        cmake,
        '''else ()
  find_package(SDL2 REQUIRED)
  if (NOT SDL2_FOUND)
''',
        '''else ()
  if (AIWN_EMBEDDED_RUNTIME AND TARGET SDL2)
    # The embedding host may have added SDL2 as a CMake subdirectory.
    if (NOT TARGET SDL2::SDL2)
      add_library(SDL2::SDL2 ALIAS SDL2)
    endif ()
    set(SDL2_FOUND TRUE)
    set(SDL2_INCLUDE_DIRS "${SDL2_SOURCE_DIR}/include")
  else ()
    find_package(SDL2 REQUIRED)
  endif ()
  if (NOT SDL2_FOUND)
''',
    )

    c_cmake = root / "c" / "CMakeLists.txt"
    replace_once(
        c_cmake,
        'add_executable(aiwnios ${C_SOURCES})\n',
        '''if (AIWN_EMBEDDED_RUNTIME)
  add_library(aiwnios STATIC ${C_SOURCES})
  target_compile_definitions(aiwnios PRIVATE AIWN_EMBEDDED_RUNTIME=1 main=AiwniosMain)
  set_target_properties(aiwnios PROPERTIES POSITION_INDEPENDENT_CODE ON)
else ()
  add_executable(aiwnios ${C_SOURCES})
endif ()
''',
    )

    main = root / "c" / "main.c"
    replace_once(
        main,
        '''static void ExitAiwnios(int64_t *);
static void PrsAddSymbolImpl(char *name, void *ptr, int64_t arity, int64_t ret_void) {
  PrsBindCSymbol(name, (int64_t (*)(int64_t *))ptr, arity);
#if defined(__EMSCRIPTEN__)
  AiwnWasmRegisterCImport(ptr, name, arity, 0, ret_void);
#endif
}
''',
        '''static void ExitAiwnios(int64_t *);
static void PrsAddSymbolImpl(char *name, void *ptr, int64_t arity, int64_t ret_void) {
  PrsBindCSymbol(name, (int64_t (*)(int64_t *))ptr, arity);
#if defined(__EMSCRIPTEN__)
  AiwnWasmRegisterCImport(ptr, name, arity, 0, ret_void);
#endif
}
#if defined(AIWN_EMBEDDED_RUNTIME)
extern void AiwniosRegisterGameSymbols(
    void (*register_symbol)(char *, void *, int64_t, int64_t));
static int aiwnios_game_symbols_registered;
#endif
''',
    )
    replace_once(
        main,
        '''    PrsAddSymbol("CSPRNG", STK_CSPRNG, 2);
  }
''',
        '''    PrsAddSymbol("CSPRNG", STK_CSPRNG, 2);
#if defined(AIWN_EMBEDDED_RUNTIME)
    if (!aiwnios_game_symbols_registered) {
      AiwniosRegisterGameSymbols(PrsAddSymbolImpl);
      aiwnios_game_symbols_registered = 1;
    }
#endif
  }
''',
    )
    replace_once(
        main,
        '''#endif
#define BOOTSTRAP_FMT''',
        '''#endif
#if defined(AIWN_EMBEDDED_RUNTIME)
#  define AIWN_EMBEDDED_HC_LINE "#define AIWN_EMBEDDED_RUNTIME 1\\n"
#else
#  define AIWN_EMBEDDED_HC_LINE ""
#endif
#define BOOTSTRAP_FMT''',
    )
    replace_once(
        main,
        '  "#define BOOTSTRAP 1\\n" AIWN_SLAB_BOOTSTRAP_LINE                             \\\n',
        '  "#define BOOTSTRAP 1\\n" AIWN_SLAB_BOOTSTRAP_LINE AIWN_EMBEDDED_HC_LINE      \\\n',
    )
    replace_once(
        main,
        '''    fflush(NULL);
    _Exit((int)quit_code);
''',
        '''    fflush(NULL);
#if defined(AIWN_EMBEDDED_RUNTIME)
    return; /* The Android host owns the process lifetime. */
#else
    _Exit((int)quit_code);
#endif
''',
    )
    replace_once(
        main,
        '''  if (arg_cmd_line->count || arg_bootstrap_bin->count) {
    AiwniosBye();
#if defined(__EMSCRIPTEN__)
''',
        '''  if (arg_cmd_line->count || arg_bootstrap_bin->count) {
#if defined(AIWN_EMBEDDED_RUNTIME)
    return; /* Let the Android host entrypoint unwind after the boot file. */
#else
    AiwniosBye();
#if defined(__EMSCRIPTEN__)
''',
    )
    replace_once(
        main,
        '''    exit(stk[0]);
  } else {
''',
        '''    exit(stk[0]);
#endif
  } else {
''',
    )

    package = root / "Src" / "FULL_PACKAGE.HC"
    replace_once(
        package,
        '''  if (CmdLineBootFileCnt)
    ExePrint2("Exit;\\n");
  Fs->task_end_cb=NULL;
''',
        '''  if (CmdLineBootFileCnt)
    ExePrint2("Exit;\\n");
#ifdef AIWN_EMBEDDED_RUNTIME
  if (CmdLineBootFileCnt) {
    Fs->task_end_cb=NULL;
    return;
  }
#endif
  Fs->task_end_cb=NULL;
''',
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("aiwnios_source", type=Path)
    args = parser.parse_args()
    root = args.aiwnios_source.resolve()
    for relative in ("CMakeLists.txt", "c/CMakeLists.txt", "c/main.c", "Src/FULL_PACKAGE.HC"):
        if not (root / relative).is_file():
            raise SystemExit(f"Missing pinned Aiwnios source file: {relative}")
    apply(root)
    print("Applied all guarded Aiwnios Android embedding transformations.")


if __name__ == "__main__":
    main()
