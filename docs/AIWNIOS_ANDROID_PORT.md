# Aiwnios → Android/Bionic port investigation


> **Historical note:** Sections below record the state of the port at each milestone date. The current verified status is summarized first; it supersedes older statements that describe the Android runtime as not yet embedded or the game HCRT test as static-only.

## HolyC 75% milestone and Run Director — 2026-12-10

The strict production counter now reports **2,406 HolyC SLOC out of 3,196 production SLOC (75.28%)**. The denominator still includes all first-party C/C++ platform/FFI sources and Java/Kotlin Android bootstrap code; only vendored code, generated output, tests, scripts, build configuration and documentation are excluded.

The increase comes from real game systems in `src/15_run_director.HC`, not from moving platform files out of the counter:

- Seven threat tiers scale enemy durability and spawn pacing as the run progresses.
- Three elite affixes add armored Bulwarks, lunging Stalkers and pulse-casting Hexers, with distinct stats, damage rules, visuals and bounty.
- Six rotating run orders cover kills, elite hunts, crystals, survival, bosses and treasure chests; progress and rewards are tracked in HolyC.
- Timed kill combos increase score multipliers and grant milestone rewards.
- Eight one-time achievements grant XP/coin rewards.
- Run finalization calculates a rank and a reward bonus, then shows a full result summary.

The boot file now includes seven source modules, adding `15_run_director.HC` between `10_primitives.HC` and `20_game.HC`. The native source-order guard checks 90 functions for forward calls, duplicate definitions and internal prototype stubs. Android T-drive installation and native preflight validation both require the new module.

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

The smoke runs the same app boot file, not a copied approximation. `tests/aiwnios/arm64_game_hcrt_smoke.HC` defines the test-only `AIWNIOS_HCRT_SMOKE` macro and includes `T:/TrashSurvivors/AiwniosGameBoot.HC`. The real boot file loads the seven game sources in dependency order; only in this test mode does it include `AiwniosPlatformSmoke.HC`, immediately after `01_platform.HC`. The stub permits one completed frame and then sends a quit event. A separate verifier asserts all lifecycle markers.

Aiwnios resolves project functions as it parses them. Internal C-style forward declarations had created empty placeholder functions, so the game and renderer definitions have been reordered by dependency instead. `scripts/holyc_native_order.py` now guards all 90 functions across the seven game modules against duplicate definitions, internal prototype stubs and calls before definitions. The CI guard runs in both the HCRT and Android build workflows.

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
headers, the God vocabulary file, the boot script and all seven game sources. Missing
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

