# Aiwnios → Android/Bionic port investigation

## Confirmed first milestone — 2026-12-09

The pinned Aiwnios revision `1ae442151fabef32d3ca43604ecb6470d6da9e23` now cross-builds successfully with the Android NDK for `arm64-v8a` / Android API 23.

Successful workflow: [run 48332301640](https://github.com/WolfCody/TrashTest/actions/runs/48332301640)

The CI verification established:

- SDL2 was built as a static Android ARM64 dependency.
- Aiwnios' MIR backend, C/C++ runtime, and AArch64 assembly objects compiled and linked against Android Bionic.
- The resulting file is an ELF64 image with `Type: DYN`, `Machine: AArch64`, and interpreter `/system/bin/linker64`.
- Its dynamic dependencies are Android system libraries (`libc.so`, `libm.so`, `libdl.so`, `libandroid.so`, `liblog.so`, `libOpenSLES.so`, `libGLESv1_CM.so`, `libGLESv2.so`); no separate `libpthread.so` dependency is present.
- The compiler binary was uploaded as the `aiwnios-android-arm64-probe` artifact (4,373,511 bytes; expires 2026-12-23).

The experiment required narrow downstream Android compatibility changes to the pinned upstream tree:

1. Do not link a separate `pthread` library on Android; Bionic provides pthread functions from libc.
2. Map the upstream debugger's `PT_CONTINUE` spelling to Bionic's `PTRACE_CONT` only for `__ANDROID__`.
3. Convert the HolyC runtime's integer-stored memory addresses to explicit `uintptr_t`/pointer casts before calling fortified Bionic `memmove`.

This is a meaningful proof that Aiwnios' AArch64 compiler/runtime can be built as an Android/Bionic ELF. It is **not yet a playable game APK**.

In particular, the output is a PIE-style executable (it has `PT_INTERP` for `/system/bin/linker64`), not the `libmain.so` shared library entry point expected by Android `NativeActivity`. The CI used `AIWN_SKIP_BOOTSTRAP=ON`, so it did not generate or validate `HCRT2.BIN`. No Trash Survivors `.HC` game code has been executed on Android yet.

## What the upstream source confirms

Aiwnios' own platform table explicitly lists AArch64 Linux and AArch64 macOS, not Android. Its developer notes say the AArch64 backend follows AAPCS64 and reserves `x28` for HolyC TLS. The compiler has a self-hosted HolyC frontend and an AOT bootstrap, but the stage-0 frontend/backend and runtime bridge include C/C++ code.

The native bootstrap command emits Aiwnios' `HCRT2.BIN` and debug metadata. That file is an Aiwnios boot image, not an Android-loadable ELF shared library. It cannot be renamed to `libmain.so` or placed directly in an APK and expected to run.

## Why “Android is Linux” is only partly enough

Android uses the Linux kernel and ARM64 machine instructions, so much of the AArch64 code generator and AAPCS64 calling convention are reusable. However Android user space is Bionic, not glibc; it also has its own dynamic linker, app sandbox, NativeActivity lifecycle and native library loading rules.

This means an ordinary AArch64 Linux/glibc executable is not automatically an Android executable. The successful probe is important because it proves this pinned Aiwnios build can be compiled against Android/Bionic rather than merely reusing a generic Linux binary.

## What the probe workflow does

`.github/workflows/probe-aiwnios-android.yml` is a separate, non-release experiment. It:

1. Checks out a pinned Aiwnios revision and pinned SDL2 source.
2. Builds SDL2 as a static Android ARM64 dependency; no SDL Java activity is compiled.
3. Applies the three narrow Bionic compatibility changes described above.
4. Cross-builds Aiwnios with the Android NDK toolchain and MIR backend.
5. Verifies ELF64/AArch64 identity, Android interpreter and dynamic dependencies.
6. Uploads the resulting Android compiler executable as a workflow artifact.

The NDK/CMake/SDL2 build dependencies are temporary porting infrastructure for this experiment. They are not evidence that the desired final HolyC-only build pipeline is already complete.

## Remaining port milestones

- Split Aiwnios' executable entry point from its compiler/runtime so the core can be embedded in an Android native library without launching the desktop SDL event loop.
- Implement/export a NativeActivity entry point (`ANativeActivity_onCreate` or NDK native-app-glue `android_main`) and the narrow Android platform adapter.
- Validate Aiwnios JIT/AOT memory management, page-size assumptions and executable-memory permissions inside an actual Android app process.
- Execute a minimal HolyC smoke test in the Android process, then load Trash Survivors' HC game code.
- Build a genuine `libmain.so` with the required Android native entry point; produce a valid binary manifest, package/sign an APK, and install/launch it on an Android device.

Until those milestones pass, the existing SDL2 APK remains the last verified playable build. The Aiwnios artifact is a successful Android compiler-port proof, not a replacement APK.

## Embedded game boot experiment — 2026-12-09

An experimental HolyC launcher now exists at `runtime/AiwniosGameBoot.HC`. It includes the six game source files from the packaged T: drive in dependency order and calls `GameMain(0, 0)`. The expected layout is:

```text
T:/
  HCRT2.BIN
  HCRT2.DBG.Z              (optional for execution; useful for diagnostics)
  Src/KernelA.HH
  TrashSurvivors/
    src/
      00_types.HC
      01_platform.HC
      10_primitives.HC
      20_game.HC
      30_render.HC
      99_entry.HC
    AiwniosGameBoot.HC
```

Aiwnios' `FULL_PACKAGE.HC` command-line path exposes `CmdLineBootFileCnt` / `CmdLineBootFiles` and includes each supplied boot file through `ExePrint2`. This confirms a source-level route for launching a HolyC game entry file after the runtime is booted. A repository unit test checks the launcher’s include order and entry call; this is a static packaging check, **not yet an execution test**.

### Integration work still required

1. **Shared Android library:** upstream currently defines `add_executable(aiwnios ...)` and a monolithic `main()`. The app needs an Android-loadable shared library and an SDL entry wrapper that invokes an exported Aiwnios runner without starting an unrelated desktop window.
2. **ARM64 boot image:** the successful Android probe used `AIWN_SKIP_BOOTSTRAP=ON`, so it did not create `HCRT2.BIN`. The runtime's `Boot()` reads `HCRT2.BIN` from the T: drive and then loads that image. An ordinary PIE compiler executable cannot stand in for this file.
3. **Packaged T: drive:** include the matching ARM64 `HCRT2.BIN`, `Src/KernelA.HH`, required Aiwnios source/runtime assets, and the game source at the paths expected by the boot script. Map this tree into the Android app's private storage.
4. **Platform ABI bridge:** the game's `Platform*` declarations need verified Aiwnios-compatible C symbol imports or explicit FFI wrappers for SDL window, timing, input, drawing and audio output. The existing SDL adapter cannot simply be assumed to be ABI-compatible with Aiwnios' runtime.
5. **In-process proof:** execute a tiny HolyC smoke function first, then the game boot file, inside the actual Android process. Confirm SDL lifecycle, touch input, audio, JIT executable-memory policy and clean shutdown before replacing the playable transpiler path.

The current APK deliberately remains on the last verified transpiled path. The new launcher is a prepared integration asset, not a claim that Aiwnios already runs the game.


## Verified Aiwnios-to-game platform ABI bridge — 2026-12-09

The embedded-runtime CI milestone now builds a pinned Aiwnios ARM64 static archive. The Android app still uses the existing SDLActivity lifecycle, so the next integration step is to bind the game API to Aiwnios' C-import stack ABI before replacing the transpiled path.

The app now contains `aiwnios_game_symbols.c`, which registers all eleven game `Platform*` imports with Aiwnios through the `AiwniosRegisterGameSymbols` callback. The adapter covers:
- integer return values and the `U0`/void return flag;
- `F64` parameters and return values marshalled as IEEE-754 64-bit slots;
- pointer arguments used by the event polling function;
- drawing, clock, input, lifecycle and audio functions.

A native host smoke test calls each registered wrapper through the same stack-array ABI, checking symbol names, arity, return flags, pointer writes, double bit patterns, colors and audio arguments. The Android build compiles the adapter into `libmain.so`.

**Scope:** this verifies the platform-import ABI adapter and packages it into the existing APK. It does not yet link the Aiwnios archive into `libmain.so`, generate the matching `HCRT2.BIN`, or execute the game boot script through Aiwnios on the device. The production APK remains on the already verified transpiled HolyC path until those runtime steps pass.


## Aiwnios static runtime linked into Android libmain.so — 2026-12-09

The Android APK workflow now fetches the pinned Aiwnios source, applies the tested Bionic/embedding adapters, and builds Aiwnios as an AArch64 PIC static library inside the app's native CMake graph. The library is linked into the Android `libmain.so`, and CI inspects the resulting shared object to require both the `AiwniosMain` entry point and `AiwniosRegisterGameSymbols` host callback.

The Android ABI filter is now `arm64-v8a` only because the pinned Aiwnios compiler/runtime target and its generated code are AArch64; keeping a 32-bit ARM APK slice would create a misleading unsupported build.

**Runtime status:** this change proves that the real Aiwnios core and the game's platform-import bridge coexist in the app's Android shared library. The existing SDL `SDL_main` still starts the tested transpiled game by default. The next proof is to create/load the matching ARM64 `HCRT2.BIN` and invoke `AiwniosMain` with `AiwniosGameBoot.HC` inside the app process. This avoids switching the normal game path before the in-process runtime test is complete.


## Native AArch64 HCRT bootstrap — 2026-12-09

A dedicated GitHub Actions workflow now builds the pinned Aiwnios revision on a native `ubuntu-24.04-arm` runner, invokes the upstream CMake/bootstrap helper, and requires both `HCRT2.BIN` and `HCRT2.DBG.Z` to be produced. It also runs a standalone `.HC` program through `aiwnios -c` and checks its output before uploading the image and provenance manifest.

This proves that the pinned Aiwnios compiler can bootstrap and execute HolyC on native Linux AArch64. It is an important architecture-matched validation step, but it is **not yet proof of Android/Bionic compatibility**: the generated HCRT still needs to be loaded by the embedded runtime inside the Android app, with the app's SDL lifecycle and registered `Platform*` host functions. The normal game entrypoint remains on the tested transpiled path until that device-level step is verified.


## Strict native AArch64 HCRT smoke validation — 2026-12-09

The native ARM64 smoke job now stages a dedicated T: drive rather than relying on whatever happens to be present in the runner user's home directory. It copies the pinned runtime's `Src` tree, root-level `Headers.HH`, `God` directory, generated `HCRT2.BIN`, and the smoke program into that drive, then starts Aiwnios with an explicit `-t` path.

The test requires the HolyC marker **and** rejects any `ERROR:` or `File not found:` diagnostic. This closes a false-green gap found in the earlier run: that run printed the marker but also emitted missing-file errors for `T:/Headers.HH` and `God`. A passing result therefore means the standard boot completed without those missing-drive resources; it still validates native Linux AArch64, not Android/Bionic in-process execution.


The native test now has a second stage that copies the six real game sources and `runtime/AiwniosGameBoot.HC` to the test drive. `arm64_game_hcrt_smoke.HC` provides deterministic no-op `Platform*` functions, waits for `PlatformPresent` to confirm one rendered frame, and then sends a quit event, so the pinned Aiwnios runtime must parse the launcher, compile all game files, enter `GameMain`, update/render once, and return through `GameShutdown`. CI requires the separate marker `AIWNIOS_ARM64_GAME_HCRT_SMOKE_OK` and rejects runtime file/boot errors. This validates the HolyC game entry path on native Linux AArch64 with a mocked host API; it does not validate SDL rendering, audio hardware, Android's activity lifecycle, or Bionic execution.

## Android JIT memory policy hardening — 2026-12-10

The pinned MIR allocator originally used `mmap(PROT_READ | PROT_WRITE | PROT_EXEC)` on ordinary POSIX targets and made `default_mem_protect()` a no-op outside Apple ARM64. That is an RWX policy, not a write-xor-execute lifecycle.

The Android embedding patch now applies an Android-only policy:

- New MIR code mappings begin as `PROT_READ | PROT_WRITE` and are not executable.
- Before relocation writes, MIR changes the affected code pages to RW.
- After writes, MIR changes them to `PROT_READ | PROT_EXEC`.
- The Android branch explicitly flushes the instruction cache with `__builtin___clear_cache`; MIR's existing publish path also flushes its code cache after code generation.
- A failed Android `mprotect()` aborts loudly instead of allowing the runtime to continue with an unusable code page.

This change is applied only to the pinned Aiwnios source used by the Android embedded-runtime build. Other upstream platform branches are left intact.

**Validation boundary:** the Android CI compiles and links this branch of the allocator into `libmain.so`. That does not prove an Android device will permit every JIT transition under its runtime policy, nor does it prove that the HCRT image is loaded successfully in the app process. A device-side runtime smoke remains required before enabling Aiwnios as the default game path.