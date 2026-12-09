# Aiwnios → Android/Bionic port investigation

## What the upstream source confirms

The pinned Aiwnios revision is `1ae442151fabef32d3ca43604ecb6470d6da9e23`.

Its own platform table explicitly lists AArch64 Linux and AArch64 macOS, not Android. Its developer notes say the AArch64 backend follows AAPCS64 and reserves `x28` for HolyC TLS. The compiler has a self-hosted HolyC frontend and an AOT bootstrap, but the stage-0 frontend/backend and runtime bridge include C/C++ code.

The native bootstrap command emits Aiwnios' `HCRT2.BIN` and debug metadata. That file is an Aiwnios boot image, not an Android-loadable ELF shared library. It cannot be renamed to `libmain.so` or placed directly in an APK and expected to run.

## Why “Android is Linux” is only partly enough

Android uses the Linux kernel and ARM64 machine instructions, so much of the AArch64 code generator and AAPCS64 calling convention are reusable. However Android user space is Bionic, not glibc; it also has its own dynamic linker, app sandbox, NativeActivity lifecycle and native library loading rules.

This means an ordinary AArch64 Linux/glibc executable is not automatically an Android executable. The relevant system libraries and loader ABI must be built for Android/Bionic.

## First proof being attempted

`.github/workflows/probe-aiwnios-android.yml` is a separate, non-release experiment. It:

1. Checks out a pinned Aiwnios revision and pinned SDL2 source.
2. Builds SDL2 as a static Android ARM64 dependency (no SDL Java activity is compiled).
3. Applies a small Bionic adjustment: Android exports pthread APIs from libc, so the build must not request a separate glibc-style `-lpthread`.
4. Cross-builds the Aiwnios command-line compiler with the Android NDK toolchain.
5. Verifies the resulting ELF machine type and dynamic dependencies.

This experiment deliberately uses the NDK only as a temporary cross-compilation tool. It does not change the game architecture or claim that an APK has been produced. A successful result would prove that Aiwnios' native runtime can at least be compiled against Bionic; it would not yet prove NativeActivity startup, JIT memory permissions, HolyC game execution, or APK packaging.

## Remaining port milestones

- Add an Android NativeActivity host entry point to the Aiwnios runtime. The current upstream executable entry point is `main()` and the GUI/event loop is SDL-based.
- Separate Aiwnios' headless compiler/runtime initialization from desktop SDL window startup.
- Validate Aiwnios JIT/AOT memory management under Android's page size and executable-memory policy.
- Export the narrow Android platform API to HolyC (window buffer, touch events, monotonic clock and lifecycle).
- Execute a HolyC smoke test in the Android process, then load Trash Survivors' HC game code.
- Produce a real `libmain.so`, package the binary manifest and sign an APK; finally install and launch it on an Android device.

Until those milestones pass, the existing SDL2 APK remains the last verified playable build. The probe artifact is a compiler-port experiment, not a replacement APK.
