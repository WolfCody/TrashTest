#!/usr/bin/env python3
"""Apply guarded, revision-pinned Aiwnios changes for the Android embedding target.

The former .patch contained incomplete bare "@@" hunk headers, which git apply
cannot parse. Each transformation below requires one exact upstream anchor.
"""
from __future__ import annotations

import argparse
from pathlib import Path


def replace_once(path: Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    if new in source:
        return
    count = source.count(old)
    if count != 1:
        raise RuntimeError(
            f"{path}: expected one upstream anchor, found {count}: {old[:100]!r}"
        )
    path.write_text(source.replace(old, new, 1), encoding="utf-8")


def apply(root: Path) -> None:
    replace_once(
        root / "CMakeLists.txt",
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
        root / "CMakeLists.txt",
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
    replace_once(
        root / "c" / "CMakeLists.txt",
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
        '''int main(int argc, char **argv) {
  SDL_SetMainReady();
''',
        '''int main(int argc, char **argv) {
#if defined(AIWN_EMBEDDED_RUNTIME) && defined(__ANDROID__)
  SDL_Log("AIWNIOS_STAGE=aiwnios_main_enter argc=%d", argc);
#endif
  SDL_SetMainReady();
''',
    )
    replace_once(
        main,
        '''  errors = arg_parse(argc, argv, argtable);
''',
        '''  errors = arg_parse(argc, argv, argtable);
#if defined(AIWN_EMBEDDED_RUNTIME) && defined(__ANDROID__)
  SDL_Log("AIWNIOS_STAGE=aiwnios_args_parsed errors=%lld", (long long)errors);
#endif
''',
    )
    replace_once(
        main,
        '''  if (arg_new_boot_dir->count)
    exit(EXIT_SUCCESS);
''',
        '''#if defined(AIWN_EMBEDDED_RUNTIME) && defined(__ANDROID__)
  SDL_Log("AIWNIOS_STAGE=aiwnios_t_drive_resolved path=%s",
          t_drive ? t_drive : "(null)");
#endif
  if (arg_new_boot_dir->count)
    exit(EXIT_SUCCESS);
''',
    )
    replace_once(
        main,
        '''    Boot(argv[0]);
  }
  AiwniosBye(); // My RISCV(and presumably others) dont like atexit with
''',
        '''    SDL_Log("AIWNIOS_STAGE=aiwnios_boot_enter mode=command_line");
    Boot(argv[0]);
    SDL_Log("AIWNIOS_STAGE=aiwnios_boot_return");
  }
  AiwniosBye(); // My RISCV(and presumably others) dont like atexit with
''',
    )
    replace_once(
        main,
        '''  arg_freetable(argtable, sizeof(argtable) / sizeof(*argtable));
  return quit_code;
''',
        '''  arg_freetable(argtable, sizeof(argtable) / sizeof(*argtable));
#if defined(AIWN_EMBEDDED_RUNTIME) && defined(__ANDROID__)
  SDL_Log("AIWNIOS_STAGE=aiwnios_main_return code=%lld", (long long)quit_code);
#endif
  return quit_code;
''',
    )
    replace_once(
        main,
        '''static void ExitAiwnios(int64_t *stk) {
  quit = 1, quit_code = stk[0];
''',
        '''static void ExitAiwnios(int64_t *stk) {
  quit = 1, quit_code = stk[0];
#if defined(AIWN_EMBEDDED_RUNTIME) && defined(__ANDROID__)
  SDL_Log("AIWNIOS_STAGE=aiwnios_exit_requested code=%lld", (long long)stk[0]);
#endif
''',
    )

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
        '''static void AiwniosBye() {
  static int64_t done = 0;
  if (!done) {
    done = 1;
    AiwniosTUIDisable();
    DeinitVideo();
    DeinitSound();
    SDL_Quit();
    // SDL cleanup can still leave a worker core winding down or an SDL thread
    // holding a lock; returning from main/atexit has been observed to hang with
    // the window already gone.  Once the surfaces are released, terminate the
    // process outright so a close always completes.
#if defined(_WIN32) || defined(WIN32)
    while (1)
      TerminateProcess(GetCurrentProcess(), (UINT)quit_code);
#else
    fflush(NULL);
    _Exit((int)quit_code);
#endif
  }
}
''',
        '''static void AiwniosBye() {
  static int64_t done = 0;
  if (!done) {
    done = 1;
#if defined(AIWN_EMBEDDED_RUNTIME)
    /* SDL and audio are owned by the embedding Android host. */
    fflush(NULL);
#else
    AiwniosTUIDisable();
    DeinitVideo();
    DeinitSound();
    SDL_Quit();
    // SDL cleanup can still leave a worker core winding down or an SDL thread
    // holding a lock; returning from main/atexit has been observed to hang with
    // the window already gone.  Once the surfaces are released, terminate the
    // process outright so a close always completes.
#if defined(_WIN32) || defined(WIN32)
    while (1)
      TerminateProcess(GetCurrentProcess(), (UINT)quit_code);
#else
    fflush(NULL);
    _Exit((int)quit_code);
#endif
#endif
  }
}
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
    fflush(NULL);
    exit(stk[0]); /* End embedded command-line runs after their HCRT returns. */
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
    # Android must not inherit MIR's upstream default RWX mappings.
    # _MIR_set_code brackets relocation writes with WRITE_EXEC and READ_EXEC,
    # while mir.cc flushes the instruction cache after publishing code.
    # Map pages RW first, then enforce RW -> RX with mprotect.
    mir_allocator = root / "vendor" / "mir" / "mir-code-alloc-default.c"
    replace_once(
        mir_allocator,
        """#if !defined(__APPLE__) || !defined(__aarch64__)
  return 0;
#elif defined(AIWN_MIR_APPLE_JIT)""",
        """#if defined(__ANDROID__)
  native_prot = prot == PROT_WRITE_EXEC ? (PROT_READ | PROT_WRITE)
                                       : (PROT_READ | PROT_EXEC);
  if (mprotect (addr, len, native_prot) != 0) {
    perror ("Aiwnios Android JIT mprotect");
    abort ();
  }
  if (prot == PROT_READ_EXEC)
    __builtin___clear_cache ((char *) addr, (char *) addr + len);
  return 0;
#elif !defined(__APPLE__) || !defined(__aarch64__)
  return 0;
#elif defined(AIWN_MIR_APPLE_JIT)""",
    )
    replace_once(
        mir_allocator,
        """  return rx != NULL ? rx : MAP_FAILED;
#else
  /* AIWN: RWX from the start -- no W^X flip needed when relocations land. */""",
        """  return rx != NULL ? rx : MAP_FAILED;
#elif defined(__ANDROID__)
  /* Keep JIT pages writable but non-executable until MIR publishes them. */
  return mmap (NULL, len, PROT_READ | PROT_WRITE,
               MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
#else
  /* AIWN: RWX from the start -- no W^X flip needed when relocations land. */""",
    )
    replace_once(
        root / "Src" / "FULL_PACKAGE.HC",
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
    for relative in ("CMakeLists.txt", "c/CMakeLists.txt", "c/main.c", "Src/FULL_PACKAGE.HC", "vendor/mir/mir-code-alloc-default.c"):
        if not (root / relative).is_file():
            raise SystemExit(f"Missing pinned Aiwnios source file: {relative}")
    apply(root)
    print("Applied all guarded Aiwnios Android embedding transformations.")


if __name__ == "__main__":
    main()
