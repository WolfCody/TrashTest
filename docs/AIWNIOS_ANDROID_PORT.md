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
