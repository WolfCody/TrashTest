# Aiwnios → Android/Bionic port investigation


> **Historical note:** Sections below record the state of the port at each milestone date. The current verified status is summarized first; it supersedes older statements that describe the Android runtime as not yet embedded or the game HCRT test as static-only.

## Cold-start isolation and diagnostics — 2026-12-12

The launcher now uses a separate `AiwniosBootstrapActivity`:

1. It shows a preparation screen and installs and validates the complete T: drive on a serialized background worker, avoiding a long filesystem copy on Android's UI thread.
2. Only after the asset install succeeds does it launch `MainActivity`.
3. If installation fails, the bootstrap activity displays the actual exception and does not start SDL with a partial runtime.

The embedded Aiwnios entrypoint logs markers for its own entry, argument parsing, resolved T: drive, boot entry/return, exit request and function return. The Android dual-map allocator logs the exact failing operation and errno for `memfd_create`, `ftruncate`, the RW mapping and the RX mapping. These markers distinguish an asset-install failure, a native loader/SDL failure, an Aiwnios argument/bootstrap failure, and an executable-memory mapping failure.

A successful build still does not identify the cause of a physical-device crash. Capture the complete log immediately after one launch attempt:

```sh
adb logcat -c
# Launch Trash Survivors (Aiwnios) once.
adb logcat -d -v threadtime > aiwnios-cold-start.txt
adb shell getconf PAGE_SIZE >> aiwnios-cold-start.txt
adb shell getprop ro.build.version.sdk >> aiwnios-cold-start.txt
adb shell dumpsys activity exit-info com.wolfcody.trashsurvivors.aiwnios >> aiwnios-cold-start.txt
```

The first missing stage marker is the next code boundary to investigate. Do not treat the dual-map host smoke as proof that the phone permits the same mapping in its app sandbox.

## Current 90% HolyC gate and native boot manifest — 2026-12-12

Both Android workflows now enforce at least **90% HolyC across first-party gameplay/runtime SLOC**. The current game/runtime logic is authored in HolyC; Rust, C and Java remain in the explicitly separate Android/SDL/FFI/audio platform boundary. The gameplay/runtime percentage must not be presented as the whole-app percentage.

The native Aiwnios boot now includes **eight** game modules, including the offline `90_launcher.HC`. A single Rust manifest is shared by the Android runtime preflight and its Rust unit test; the Java T-drive installer requires the same module; and the native APK workflow checks that all eight non-empty modules plus the boot file exist inside the final APK.

The native Aiwnios APK remains a separate opt-in artifact. CI can verify ARM64 HCRT execution, APK construction, native entrypoint exports, asset packaging and 16-KiB alignment, but only a physical Android-device launch can confirm Android JIT permissions and the real SDL/Activity lifecycle.

## HolyC 75% milestone and Run Director — 2026-12-10

The strict production counter now reports **2,406 HolyC SLOC out of 3,196 production SLOC (75.28%)**. The denominator still includes all first-party C/C++ platform/FFI sources and Java/Kotlin Android bootstrap code; only vendored code, generated output, tests, scripts, build configuration and documentation are excluded.

The increase comes from real game systems in `src/15_run_director.HC`, not from moving platform files out of the counter:

- Seven threat tiers scale enemy durability and spawn pacing as the run progresses.
- Three elite affixes add armored Bulwarks, lunging Stalkers and pulse-casting Hexers, with distinct stats, damage rules, visuals and bounty.
- Six rotating run orders cover kills, elite hunts, crystals, survival, bosses and treasure chests; progress and rewards are tracked in HolyC.
- Timed kill combos increase score multipliers and grant milestone rewards.
- Eight one-time achievements grant XP/coin rewards.
- Run finalization calculates a rank and a reward bonus, then shows a full result summary.

At this 2026-12-10 milestone, the boot file included seven source modules, adding `15_run_director.HC` between `10_primitives.HC` and `20_game.HC`. The launcher was added later; the current eight-module manifest is described above.

CI still has to confirm the measured 75% threshold, host gameplay smoke and native ARM64 HCRT game smoke on this branch before merging.

---

## Current status — 2026-12-10

The pinned Aiwnios revision `1ae442151fabef32d3ca43604ecb6470d6da9e23` has now passed the following CI milestones:

1. **Native AArch64 HolyC execution:** the Linux ARM64 HCRT workflow bootstraps `HCRT2.BIN`, loads the real `runtime/AiwniosGameBoot.HC`, and executes the actual Trash Survivors `GameMain` through a deterministic platform stub. The smoke verifies platform start, at least one completed render/present frame, a quit event, and platform shutdown. All four markers and `AIWNIOS_ARM64_GAME_HCRT_SMOKE_OK` are required.
2. **Android/Bionic build:** Aiwnios cross-compiles for Android `arm64-v8a`; its ELF ABI and dynamic dependencies are checked. The embeddable PIC static runtime core also builds successfully.
3. **Separate experimental APK:** CI packages the generated ARM64 HCRT and game T: drive, builds the Android app with `-PaiwniosRuntime=true`, and verifies that `libmain.so` contains the statically linked `AiwniosMain` entrypoint and exports `AiwniosRegisterGameSymbols`, while omitting the transpiled game `GameMain`.
4. **Existing build preserved:** the regular Android APK path continues to pass its legacy gameplay smoke and Android build checks. The native Aiwnios variant is opt-in and does not replace the default app configuration.

Successful validation runs:
- [Native ARM64 HCRT and experimental Android APK — run 48462947894](https://github.com/WolfCody/TrashTest/actions/runs/48462947894)
- [Android/Bionic Aiwnios static runtime core — run 48462947761](https://github.com/WolfCody/TrashTest/actions/runs/48462947761)
- [Regular Android APK regression build — run 48462947784](https://github.com/WolfCody/TrashTest/actions/runs/48462947784)

The experimental APK is uploaded as the workflow artifact **`game-aiwnios-experimental-apk`** on run 48462947894. The matching packaged runtime T: drive is the **`aiwnios-android-T-drive`** artifact from the same run.

### Latest diagnostic APK — run 48562383119

The diagnostic branch build [48562383119](https://github.com/WolfCody/TrashTest/actions/runs/48562383119) completed successfully: the ARM64 HCRT smoke and the experimental Android APK job both passed. The artifact named game-aiwnios-experimental-apk is available from that run. A post-build inspection of that exact APK confirmed that both packaged ARM64 shared libraries have 16-KiB-aligned ELF load segments and that their uncompressed ZIP data starts at 16-KiB boundaries. The required HCRT and game files are present in the APK. This is a packaging/ABI audit only; it does not prove that Android JIT execution or the SDL/game lifecycle works on a physical device.

### What the native HCRT smoke actually proves

The smoke runs the same app boot file, not a copied approximation. `tests/aiwnios/arm64_game_hcrt_smoke.HC` defines the test-only `AIWNIOS_HCRT_SMOKE` macro and includes `T:/TrashSurvivors/AiwniosGameBoot.HC`. The real boot file loads all eight game sources in dependency order; only in this test mode does it include `AiwniosPlatformSmoke.HC`, immediately after `01_platform.HC`. The stub permits one completed frame and then sends a quit event. A separate verifier asserts all lifecycle markers.

Aiwnios resolves project functions as it parses them. Internal C-style forward declarations had created empty placeholder functions, so the game and renderer definitions have been reordered by dependency instead. `scripts/holyc_native_order.py` now guards all 93 functions across the eight game modules against duplicate definitions, internal prototype stubs and calls before definitions. The CI guard runs in both the HCRT and Android build workflows.

### Android startup diagnostics after the first device crash

The experimental APK from run [48559840509](https://github.com/WolfCody/TrashTest/actions/runs/48559840509)
was built and passed static/link checks, but the user reported that it crashes on a
physical POCO F6. CI did not execute that APK on Android. A diagnostics branch now
logs each boundary separately:

- Java activity creation and T: drive installation/validation;
- native SDL entry, Android internal-storage path and every required T: drive file;
- HCRT and game boot-file open;
- entry into `AiwniosMain`;
- `PlatformStart`, SDL initialization, window and renderer creation;
- first rendered frame and clean runtime return.

The required payload is checked before entering Aiwnios: HCRT2, Aiwnios kernel/compiler
headers, the God vocabulary file, the boot script and all eight game sources. Missing
or empty required files are reported with their exact path instead of being mistaken
for a successful runtime launch.

To capture the device-side failure from the diagnostic APK, clear Logcat, launch
the app once, then export the log:

```sh
adb logcat -c
# Launch "Trash Survivors (Aiwnios)" on the device, wait for the failure.
adb logcat -d -v threadtime > aiwnios-crash-log.txt
```

The useful records contain tags `TrashSurvivors`, `AiwniosAssets`, `SDL`,
`AndroidRuntime`, `libc` and `DEBUG`. Keep the crash-buffer/tombstone section too;
it includes the native signal and stack trace when Android kills the process.

### Remaining device validation

The CI pipeline has **not** installed or launched the experimental APK on a physical Android device. The native HCRT smoke runs on Linux AArch64, and the Android jobs cross-build and package the runtime; neither is equivalent to executing JIT-generated code inside Android's app sandbox.

Before switching the default app path or removing the legacy transpiler, test the experimental APK on an ARM64 Android device and verify:
- the packaged T: drive is installed into app-private storage and HCRT loads;
- the W^X `RW → RX` JIT transitions and instruction-cache flush work under the device's Android version;
- SDL window creation, rendering, touch input, audio, pause/resume and clean shutdown work in the app process;
- the game can be closed and relaunched without stale runtime state.

Until that device-level validation passes, keep the normal APK on the existing default path and treat the Aiwnios APK as experimental.

---


## Follow-up investigation — Android executable-memory policy — 2026-12-10

This section records a source-level risk found after the native APK still crashed on a
physical device. It is a **candidate cause, not a confirmed diagnosis**; a device
tombstone is still required.

### Important gap in the current W^X patch

The Android patch in `scripts/apply_aiwnios_android_embed.py` changes MIR's
`vendor/mir/mir-code-alloc-default.c` allocator to map RW pages and later switch
them to RX with `mprotect`. That does not cover Aiwnios' separate HolyC code heap.

At the pinned Aiwnios revision
`1ae442151fabef32d3ca43604ecb6470d6da9e23`, `c/mem.c`'s
`MemPagTaskAlloc` still has a POSIX non-Apple code-heap path that calls
`mmap(PROT_EXEC | PROT_READ | PROT_WRITE, ...)` whenever
`hc->is_code_heap` is true. The AArch64 bootstrap path selects the generic
non-Apple SysV target; there is no Android-specific W^X branch in this allocator.
Aiwnios also deliberately retains AArch64 code-heap mappings after compilation.
Therefore the present APK has two distinct executable-memory paths:

1. MIR's default allocator: RW mapping followed by RX `mprotect` (the path patched
   for Android in this repository).
2. Aiwnios' own HolyC code heap: still requests anonymous RWX mappings in the pinned
   upstream source.

This is a concrete gap in the port, but it does **not** prove which allocation the
device rejects or that the device's policy rejects it. The upstream Aiwnios platform
matrix lists Linux AArch64, Apple Silicon, BSD, Windows and WebAssembly, but not
Android; this Android/Bionic support remains a local port that needs device testing.

### Relevant external reports

- Flutter issue
  [#191385](https://github.com/flutter/flutter/issues/191385) documents a crash under
  GrapheneOS Dynamic Code Loading restrictions when anonymous code pages are switched
  to RX with `mprotect(PROT_READ | PROT_EXEC)`. The discussion traces the failure to
  `EACCES/EPERM` from the permission change and discusses dual RW/RX aliases. This is
  relevant to our MIR path, but is specific to execmem-restricted environments and
  cannot be generalized to every Android ROM.
- GrapheneOS forum thread
  [“mprotect failed 13 (Permission Denied)”](https://discuss.grapheneos.org/d/11077-mprotect-failed-13-permission-denied)
  reports an Android 14 Flutter app that worked on a pure AOSP build but failed in a
  hardened build. This reinforces that policy can differ by Android distribution.
- SDL forum thread
  [“Android app stability”](https://discourse.libsdl.org/t/android-app-stability/66406)
  describes SIGSEGV during background/restore after a GLES context change. It is a
  lifecycle failure, not evidence for an immediate cold-start crash in this project.
- SDL forum thread
  [“SLD2 on Android ‘Failed, there is no JavaVM’”](https://discourse.libsdl.org/t/sdl2-on-android-failed-there-is-no-javavm/38031)
  documents a separate SDL/JNI startup failure class. It becomes relevant only if
  Logcat shows the corresponding SDL JavaVM/JNI messages.

### How to classify tomorrow's Logcat

Keep the complete crash buffer and tombstone. The last project marker narrows the
boundary:

- Last marker `AIWNIOS_STAGE=runtime_call`, with no
  `platform_start_enter`: investigate Aiwnios bootstrap/JIT first. Search the
  tombstone for `mprotect`, `mmap`, `SIGABRT`, `SIGSEGV`, `abort`,
  `mir` and `aiwnios`. A log message containing
  `Aiwnios Android JIT mprotect` would directly identify the MIR protection path.
- Last marker `platform_start_enter`: focus on SDL initialization, Android JNI,
  window creation and renderer creation.
- `platform_start_ready` appears but
  `first_frame_presented` does not: inspect the HolyC-to-C platform imports and
  first frame path.
- `first_frame_presented` appears: startup succeeded; investigate later lifecycle,
  input, render or audio behavior instead.

The Linux AArch64 HCRT smoke still uses test-only `Platform*` stubs, and the C
symbol-wrapper smoke only invokes the wrapper functions directly. Neither exercises
the complete Aiwnios HolyC runtime calling the registered Android SDL imports. The
current CI results must not be described as an end-to-end Android FFI/JIT runtime test.

### Next engineering step

Do not change gameplay HolyC to work around an unproven platform memory-policy failure.
Use the tombstone to identify whether the failure is at MIR's RW→RX transition, the
Aiwnios RWX code-heap mapping, SDL/JNI startup, or after the first frame. If executable
memory is the confirmed failure, the next platform-port task is to make **both**
Aiwnios executable-memory allocators use a supported W^X strategy (preferably dual
RW/RX aliases where available), then add an Android-targeted allocation/execute smoke
that exercises the real registered imports. Do not treat a successful cross-build or
Linux HCRT smoke as a substitute for that test.


## SDL2/JNI and Android lifecycle audit — 2026-12-10

This is a second, independent investigation track. It does not replace the
executable-memory investigation above.

### What the repository actually ships

- `scripts/prepare_sdl2.sh` pins SDL to **release-2.32.10**. SDL3 issue reports
  must not be treated as direct evidence for this SDL2 build.
- `AiwniosBootstrapActivity` installs and verifies the Aiwnios T: drive before
  it launches `MainActivity`. The SDL Activity class is not loaded until the
  installer has succeeded; a failed install stays on a diagnostic screen rather
  than starting SDL with an incomplete T: drive.
- SDL2's Android activity initializes its JNI bindings before its native application
  thread calls `SDL_main`. The entrypoint then calls `RunAiwniosGame()`; the
  `Platform*` bridge is called synchronously by the HolyC game loop on that SDL
  application thread.
- The current game bridge does not install an SDL event filter or an event watch.
  The current SDL2 forum reports involving `GLES_RunCommandQueue` and custom
  event filters therefore do not identify a matching bug in this repository.

### Concrete lifecycle gap for background/foreground transitions

The current `PlatformPollEvent` translates quit, touch, mouse and resize events,
but does not expose Android application lifecycle events to HolyC. `GameMain`
continues calling `GameUpdate` and `GameRender` on every loop iteration unless
it receives the quit event.

SDL2's Android README explicitly says not to use the renderer after
`SDL_APP_WILLENTERBACKGROUND`, because the GL context is backed up, and says
renderer use is available again after `SDL_APP_DIDENTERFOREGROUND` (unless a
render-device-reset event is received). The game currently has no pause/resume
state for this transition.

This is a credible candidate for a crash **after the user backgrounds and resumes
the app**, or during screen-off/Activity transitions. It is not evidence for a
cold-start crash. The SDL2 Android documentation also recommends SDL-managed
threads for any worker thread that calls SDL/JNI; the project bridge currently
calls SDL from the SDL main thread, but a tombstone showing an Aiwnios worker
thread inside SDL/JNI would require a separate thread-attachment audit.

### Related reports and their relevance

- SDL forum report
  [Android app stability — February 25–27, 2026](https://discourse.libsdl.org/t/android-app-stability/66406)
  reports SDL2 Android GLES crashes and renderer/lifecycle instability. One
  reproduced case was associated with a custom event filter, which this project
  does not currently install. Treat it as lifecycle context, not as a matching
  root cause.
- SDL issue
  [#14925 — native SDL code on the Activity thread — January 30, 2026](https://github.com/libsdl-org/SDL/issues/14925)
  describes concurrency hazards when callbacks execute native SDL/user code on
  the Android Activity thread rather than the main SDL C thread. It targets SDL3;
  our bridge does not currently register such callbacks, so it is not direct
  evidence for this SDL2 startup failure.
- SDL2's
  [Android README](https://wiki.libsdl.org/SDL2/README-android)
  documents the background/foreground renderer restriction, Java-VM thread
  attachment guidance, Logcat and native tombstone/addr2line workflow.

### Logcat interpretation update

- A crash before `AIWNIOS_STAGE=sdl_main_enter` points to library loading,
  Activity/JNI setup or native entrypoint dispatch.
- A crash after `runtime_call` and before `platform_start_enter` still points
  first to Aiwnios bootstrap/HCRT/JIT, not SDL window lifecycle.
- A crash after `platform_start_ready` but before `first_frame_presented`
  narrows the problem to the first HolyC frame or platform bridge.
- A crash after `first_frame_presented` immediately on home/back/screen-off,
  or after restoring the app, makes the unhandled Android lifecycle events a
  higher-priority suspect.

Do not make a renderer or thread change based only on these reports. First preserve
the full Logcat and native tombstone, then add HolyC pause/resume state and the
smallest necessary platform event mapping only if the observed failure matches
this lifecycle path.


### Distinguish AOSP's default policy from hardened execmem restrictions

Do not assume that every Android app process is denied executable anonymous memory.

- AOSP's shared app-domain SELinux policy contains
  `allow appdomain self:process execmem;` for application-specific JIT compilers.
  OEM kernels and additional policy layers can differ, but the default AOSP rule
  does not establish that ordinary Android denies our mappings.
- GrapheneOS has a separate per-app **Dynamic code loading via memory** control.
  Its reports show that, when this restriction is enabled, anonymous executable
  mappings/protection changes can be denied and can abort otherwise working apps.
  That is a specific hardened configuration, not a universal Android 14/15/16 rule.
- Android 14's official safer-DCL behavior requires dynamically loaded files such
  as DEX/JAR/APK files to be read-only. This is a file immutability rule and is not
  itself a general ban on anonymous native JIT mappings.
- Android 17 extends the read-only rule to native libraries loaded with
  `System.load()` for apps targeting API 37+. This APK currently targets API 35,
  and its SDL/Aiwnios libraries are packaged native libraries loaded by SDL's
  normal startup path; this newer target-37 rule is not the cause of the present
  build's crash.

Therefore, the remaining RWX HolyC-heap mapping is a real Android-port portability
and hardening gap, but should be treated as a **lower-confidence cause on a normal
AOSP-derived ROM** until the device log shows an AVC/DENY_EXECMEM event, an
`mprotect` permission failure, or a crash stack inside the allocator. If no such
evidence appears, prioritize the exact tombstone stack instead of rewriting the
memory allocator speculatively.


### Post-build checks against the exact native APK — 2026-12-10

The APK from main commit `983e7192e3e94f710cc8dfcf45efaa9c0a8fd76e`
was extracted and inspected directly, rather than relying only on the build script.

- `libmain.so`'s **dynamic symbol table** contains
  `SDL_main` as `GLOBAL DEFAULT FUNC`. SDL's Android `SDLActivity` asks
  `nativeRunMain` to resolve exactly that symbol with `dlsym`; the well-known
  SDL launch failure where `SDL_main` is missing is therefore not present in
  this APK.
- `AiwniosMain` is a local text symbol in the final shared object, which is
  sufficient for the direct same-library call from `RunAiwniosGame()`. The
  game import registration entrypoint `AiwniosRegisterGameSymbols` is global.
- Both packaged libraries have `PT_LOAD.p_align = 0x4000`.
- Their uncompressed APK data offsets are 16-KiB aligned:
  `libSDL2.so` at `0x0e0000`, `libmain.so` at `0x2c8000`.
- Both libraries have a non-16-KiB-aligned `GNU_RELRO` end, but that fact alone
  is **not** a failure. For each library, the `GNU_RELRO` segment exactly
  occupies the remainder of its containing writable `LOAD` segment:
  `LOAD.VirtAddr + LOAD.MemSiz == RELRO.VirtAddr + RELRO.MemSiz`.
  This meets Android's documented third RELRO-compliance condition; there is no
  writable data later in that same `LOAD` segment for page-rounded RELRO to
  accidentally protect. The next writable `LOAD` begins in the following
  16-KiB page.

Thus, the common missing-`SDL_main` startup failure and the specific 16-KiB
RELRO-overlap failure are ruled out for this exact artifact. This still does not
prove that the app runs on the device: it does not exercise Android's runtime
loader, HCRT JIT mappings, the live FFI call path, or the actual device page-size
configuration.


### Device-specific page size: measure it, do not infer it from Android version

Android 15 and later can run with a 16-KiB kernel, but AOSP documents this as an
available device/OEM configuration rather than something guaranteed by the Android
version alone. On the affected phone, capture the actual value tomorrow:

```sh
adb shell getconf PAGE_SIZE
```

A result of `4096` means the 16-KiB ELF/RELRO path is not the immediate launch
blocker on that boot. A result of `16384` means the 16-KiB ELF and RELRO checks
above apply. The APK already passes the corresponding static layout checks, but
the device page-size value should still be preserved with the crash log.

The complete log capture can also include:

```sh
adb shell getprop ro.build.version.sdk
adb shell dumpsys activity exit-info com.wolfcody.trashsurvivors.aiwnios
```

The first value records the API level; the second may preserve Android's recorded
process exit reason and status after the crash. Availability/details of exit-info
depend on the Android release and device build.

### HolyC-to-C import ABI audit — AArch64

The pinned Aiwnios revision has two different paths for non-naked C imports, and
they should not be confused:

1. **MIR JIT path** in `c/backend/lower.inc`: a non-naked import is lowered by
   allocating an `int64_t[nargs]` stack array, copying each HolyC 64-bit value
   into it, and calling the original `STK_*` C wrapper with one pointer
   argument. This is the documented STK ABI. F64 values remain their 64-bit
   IEEE-754 bit patterns in that array; the wrappers decode them with
   `memcpy`. They are not incorrectly expected in AAPCS64 `v0-v7` registers.
2. **AArch64 AOT path** in `c/cl_bridge/ffi_thunks.inc`: the generated thunk
   captures HolyC's `x0-x7` argument convention into the same array and
   dispatches the wrapper. It dual-publishes the i64 result into `x0` and
   `d0`, so an F64 return can be consumed by the AOT HolyC caller.

This source audit did **not** identify a proven GPR/FP-register mismatch in the
current Android bridge. The existing C wrapper smoke checks every wrapper and
its array decoding directly, but it does not enter the runtime-generated
AArch64 thunk from a compiled HolyC call. The Linux ARM64 game HCRT smoke uses
HolyC `Platform*` stubs, so it also does not exercise that path.

The remaining test gap is an end-to-end ARM64 HCRT smoke in which a real HolyC
script calls registered `Platform*` C imports and validates arguments, F64
round-trips, pointer writes, one present frame and shutdown. This should be added
as a dedicated bridge test before treating the Android FFI path as fully covered.
It is not a reason to rewrite the ABI speculatively or to alter gameplay HolyC.

## ARM64 HCRT-to-platform FFI integration smoke — 2026-12-12

The ARM64 HCRT workflow now has a second, independent integration test for the
registered platform imports. Unlike the game smoke (which deliberately provides
HolyC platform stubs), this test builds the pinned Aiwnios source as the same
embedded static-library shape used by Android, starts its real MIR JIT, and
executes a small HolyC script against the production
`AiwniosRegisterGameSymbols` and `aiwnios_game_symbols.c` bridge.

The script calls all eleven registered `Platform*` host exports directly.
They are resolved by name from Aiwnios' runtime symbol table; HolyC `import`
declarations are intentionally not used here because Aiwnios reserves those
for AOT compilation. The host verifies the calls and checks the STK ABI end to
end: integer arguments, F64 arguments and return-value round trips, and pointer
writes from `PlatformPollEvent` observed by a subsequent HolyC-to-C call. It
also verifies present/shutdown calls and a clean headless command-line exit.
In embedded Android mode,
Aiwnios does not tear down SDL/audio owned by the Android host; command-line
smoke runs still terminate explicitly so the host-side ABI assertions execute.
The existing gameplay smoke and both Android APK paths remain unchanged.

This is an ARM64 Linux HCRT/JIT/FFI integration check, not a substitute for
launching the experimental APK on a physical Android device. Android JIT
permissions, SDL Activity lifecycle, touch, audio-device behavior and
pause/resume still require device validation.

---

## Android ARM64 dual-map W^X port — 2026-12-11

The earlier Android patch protected only MIR's default allocator. The pinned Aiwnios
revision also allocates HolyC code-heap pages in `c/mem.c`, so the previous
`RW -> RX` MIR check did not cover the memory used for Aiwnios' own JIT output.

The Android embedded-runtime patch now opts into the existing dual-code-map
abstraction for both Aiwnios and MIR:

- `c/platform/mem_bsd_wx.inc` creates one memfd-backed object and maps it twice:
  a writable `PROT_READ | PROT_WRITE` alias and an executable
  `PROT_READ | PROT_EXEC` alias. `MFD_EXEC` is requested where supported, with a
  compatibility retry for kernels that reject that flag.
- `c/mem.c` stores and updates HolyC code-heap metadata through the RW alias,
  publishes generated function addresses through the RX alias, and keeps normal
  data-heap mappings non-executable. The AArch64 runtime's intentional code-page
  lifetime is retained; this change does not unmap code that the HolyC symbol table
  may still reference.
- MIR's Android allocator now uses the same registered pair mapping. The compiler
  writes through `MemGetWritePtr()`, the runtime publishes RX addresses through
  `MemGetExecPtr()`, and the I-cache is flushed before execution. The previous
  anonymous RWX / single-address `mprotect` route is no longer selected for the
  embedded Android build.
- `scripts/aiwnios_android_wx_smoke.c` creates both aliases, checks their
  `/proc/self/maps` permissions, writes a small native function through RW, and
  executes it through RX. It runs on both x86-64 and AArch64 CI runners.
- `scripts/verify_aiwnios_android_wx.py` checks the patched upstream source so
  neither JIT allocator silently falls back to the previous Android RWX path.

This is a source-level portability and hardening fix, not proof of the physical
device's crash cause. CI can compile the Android ARM64 runtime and exercise the
host kernel's dual-map mechanism, but it does not run the APK inside the phone's
Android app sandbox. A device tombstone is still required to confirm whether the
previous RWX mapping was the observed failure. Existing game HolyC sources under
`src/` and `runtime/` are not modified by this port.
