# HolyC-first architecture and Rust platform boundary

## Non-negotiable ownership

**HolyC is the source of truth for the game.** Files under `src/**/*.HC` and
`runtime/**/*.HC` own game state, simulation, movement, enemy and boss AI,
collision and damage, weapons and weapon evolution recipes, XP and level-up,
contracts, rewards, economy, game-specific input interpretation, drawing
commands, soundtrack sequencing and gameplay sound-event selection.

Rust may implement platform services and performance-sensitive host plumbing.
It must not become a second gameplay implementation. In particular, do not put
enemy rules, weapon cooldowns, attack selection, damage, progression, balance,
boss phases, contracts or game UI decisions in Rust.

The C/Java layer remains the narrow OS/SDL/FFI boundary where Android or SDL
requires those native entry points. It should forward events and commands,
not decide game rules.

## First Rust boundary

`app/src/main/rust-audio` contains the allocation-free audio DSP/mixer and the
feature-gated Aiwnios Android bootstrap. HolyC still schedules notes and
chooses MIDI note, duration, volume, waveform and sound-event timing. SDL C
opens/closes the Android audio device and locks its callback; Rust renders the
samples and manages the 32-voice synth bus.

The crate builds as an Android `staticlib` for
`aarch64-linux-android`. The C boundary calls three stable audio C ABI
functions: `trash_audio_tone`, `trash_audio_render` and `trash_audio_reset`.
When `AIWNIOS_ANDROID_RUNTIME=ON`, Cargo also enables the
`aiwnios-runtime` feature: Rust resolves Android internal storage, validates
the complete staged T-drive (HCRT, compiler, vocabulary and game sources),
opens the HCRT/boot files and invokes `AiwniosMain`. The C `SDL_main` stays a
small SDL entrypoint that forwards to `trash_run_aiwnios_game`; the normal
compatibility APK does not enable that Rust feature. Do not move the
sequencer, sound-event mapping or musical composition out of HolyC when
changing the platform services.

## How the 75% target is measured

The enforced gameplay/runtime share is:

```text
H = comment/literal-stripped SLOC in src/**/*.HC and runtime/**/*.HC
N = comment/literal-stripped SLOC in first-party gameplay/runtime code
    written in any other language (C, C++, Java, Kotlin, Rust, ...)
HolyC share = 100 * H / (H + N)
```

The gate is `python3 scripts/holyc_sloc.py --min-holyc-pct 75`. It runs in the
APK and ARM64 HCRT workflows. The script reports two ratios separately:

- **Gameplay/runtime share** — the enforced 75% target. This denominator
  includes every non-HolyC gameplay/runtime source file. Rust gameplay code is
  not exempt.
- **Whole-app share** — additionally includes the explicit OS/SDL/FFI boundary.
  This is a transparency metric, not the gameplay target.

The platform allowlist is exact-path based. It contains the SDL
device/window/input adapter, Aiwnios C ABI marshalling, Android activity and
T-drive installer, and the Rust audio DSP/Aiwnios bootstrap implementation.
The allowlist must
never include a file that makes gameplay decisions. Every new app-owned source
file outside it is counted as non-HolyC automatically. A test proves that an
unlisted `.rs` gameplay file reduces the HolyC share just like C gameplay code.

Do not inflate the ratio by moving code into scripts, generated C, headers or
new directories. Production gameplay logic belongs in `.HC`; tests, build
configuration and host-only tooling are excluded as development infrastructure.

## Migration sequence

1. Preserve the current HolyC modules and native HCRT source order. Add gameplay
   features in `.HC` and cover their behavior in the native game smoke test.
2. Move only pure platform services from C/Java to Rust behind small C ABI
   functions. The audio DSP and Aiwnios T-drive validation/bootstrap are now
   Rust-owned. Keep SDL/Android lifecycle entry points in the minimal host shim.
3. For each migration, add a Rust unit test, an ABI smoke test where relevant,
   and a source-count test. Never count a migrated gameplay implementation as
   platform glue.
4. Keep both APK build paths compiling: the default compatibility APK and the
   opt-in Aiwnios/HolyC APK. Do not make Aiwnios the default based only on a
   cross-build or Linux HCRT smoke.
5. Validate the exact APK on a physical ARM64 Android device: startup, JIT
   memory permissions, SDL lifecycle, touch, audio, pause/resume and shutdown.
   Keep the default path unchanged until this device test passes.

## Android compatibility

The application targets the `arm64-v8a` ABI and builds the Rust platform
library for Android's AArch64 target. CMake adds a 16-KiB maximum ELF page-size
link option. CI must still inspect the final packaged shared libraries and
verify both ELF load-segment alignment and APK ZIP alignment; a linker flag is
not a substitute for inspecting the produced artifact.

The experimental Aiwnios runtime has not yet passed physical-device validation.
Do not describe the Linux AArch64 HCRT smoke, C wrapper smoke, or successful
Android cross-build as an end-to-end Android JIT/FFI run.
