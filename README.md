# Trash Survivors — HolyC Android Prototype

A touch-controlled 2D top-down survival game for Android. Gameplay rules, simulation state, combat, progression, bosses, weapons, the merchant, treasure chests, player drawing and in-game UI are authored in HolyC-style `.HC` files. The checked-in build currently transpiles the documented HolyC subset to C before the Android NDK builds the APK.

## Gameplay

- **Jack is the playable character.** His dark angular wolf avatar is drawn from HolyC primitives: pointed ears, layered charcoal head/ruff, bright red eyes, dark muzzle and a small fang. No external image assets are required.
- A floating virtual joystick appears at the first finger touch; drag to move. The camera follows Jack over an endless grid.
- Jack automatically targets nearby enemies and bosses.
- Nine weapon families are available: Scrap Bolt, Orbit Blades, Arc Pulse, Shard Burst, Flame Ring, Frost Nova, Meteor Strike, Thunder Chain and the new Void Lance. Void Lance fires a piercing projectile that can pass through several enemies. Weapon levels improve counts, power, radius, pierce opportunities or cooldowns.
- Experience crystals grant level-ups with damage, attack-speed and movement upgrades. Weapon drops from chests and the merchant provide a second progression path.
- **Treasure chests** appear on a timer and are guaranteed boss rewards. Walking close opens a chest, grants a weapon upgrade and adds coins.
- **The trader** periodically appears near Jack. When close, tap SHOP to pause the action and choose between the existing progression offers, a health refill, or one of five passive survival perks. Perks include damage reduction, movement speed, experience pickup range, periodic healing and bonus coins. Enemy defeats and bosses award coins.
- **Monster archetypes:** four distinct HolyC enemy types now spawn: baseline crawlers, sprinting hunters with timed lunges, heavy brutes with high health and contact damage, and weaving wraiths that strafe as they approach. Each has a dedicated procedural sprite silhouette.
- **Boss encounters:** the first boss arrives at 60 seconds; after each defeat, the next encounter is scheduled 75 seconds later. Three archetypes rotate: Scrap Titan, Ash Stalker and Iron Warden. Their HolyC-drawn silhouettes now have distinct armor, proportions and ornaments; each retains different health/speed/attack timing, a visible health bar, a radial shockwave and an enrage phase at half health.
- Health, XP, level, timer, kills, coins, active progression and passive perk levels, boss warnings/health and restart state are rendered with primitive SDL2 shapes and the built-in bitmap glyph table.
- **Original procedural soundtrack:** HolyC schedules a four-bar minor-key arcade motif with bass pulses, sustained chord tones and a repeating lead. Boss encounters add a lower rhythmic layer. No third-party song or audio recording is bundled.
- **Gameplay sound effects:** HolyC triggers distinct abstract synth cues for attacks, crystal pickups, chest rewards, boss arrival/defeat/enrage, damage, merchant arrival, purchases and level-ups. SDL2 provides optional low-level audio playback; gameplay and musical sequencing remain in `.HC`.

## Controls

- Touch and drag anywhere to move Jack with the floating joystick.
- Release to stop.
- Walk over crystals and treasure chests to collect them.
- When the trader is nearby, tap SHOP, then tap one of the three offers. Tap CLOSE to leave without buying.
- During level-up, tap one of the three upgrade cards.
- After defeat, tap to restart.

## Language boundary and runtime status

- `src/**/*.HC`: all game state, simulation, movement, spawning, enemy/boss AI, collision math, existing attack logic, passive perk effects, merchant/chest economy, progression, input interpretation, original music sequencing, event-to-sound mapping, Jack/boss/effect drawing and in-game UI.
- `scripts/holyc_transpile.py`: build-time source transformation only. It maps the documented subset (`U0`, `I64`, `F64`, `U8`, named class blocks, implicit standalone string output and bare zero-argument calls) to C equivalents. It is not a full TempleOS HolyC compiler.
- `scripts/holyc_lint.py`: rejects accidental C-style type spellings, C headers, `struct` and `void main()` in the HolyC game source.
- `app/src/main/cpp/sdl_bridge.c`: platform-only SDL2 adapter (window/lifecycle support, primitive drawing calls, touch/mouse event conversion, SDL entry point and a small polyphonic tone mixer). It contains no game rules or musical sequence.
- `app/src/main/java/.../MainActivity.java`: the only project-authored Java file; it only subclasses SDLActivity.
- `sdl2/` compiles the Java Android support classes distributed by SDL2 itself.

**The default Android build still uses the compatibility transpilation path.** It transpiles the supported HolyC subset to C and links that output with the C/SDL2 platform adapter. Separately, the opt-in Aiwnios build executes the same game sources through the native HolyC runtime and omits the generated game C translation unit. CI has verified native ARM64 HCRT execution of the real `AiwniosGameBoot.HC`, including a rendered frame and clean shutdown, and has built the corresponding experimental Android APK. Physical-device validation of JIT memory permissions, SDL lifecycle, touch input and audio is still outstanding; the default build is therefore intentionally unchanged.

The C and Java files remain platform/FFI boundaries: SDL window and device I/O, Aiwnios symbol marshalling, and Android T-drive installation. Game rules, enemy/boss AI, weapons, progression, drawing commands, and music/sound sequencing remain in HolyC.

## Build locally

Requirements: JDK 17, Android SDK, Android NDK 30.0.16248370, CMake 3.31.6, Gradle 9.6.0, Python 3 and a host C compiler.

    bash scripts/prepare_sdl2.sh
    python3 -m unittest discover -s scripts -p 'test_*.py' -v
    python3 scripts/holyc_lint.py --src src
    python3 scripts/holyc_transpile.py --src src --out app/build/generated/holyc/game.c
    cc -std=c11 -Iapp/src/main/cpp -Ilibs/SDL2/include scripts/native_game_smoke.c -lm -o /tmp/trash-survivors-smoke
    /tmp/trash-survivors-smoke
    gradle :app:assembleDebug

APK output: `app/build/outputs/apk/debug/app-debug.apk`.

## GitHub Actions

`.github/workflows/build-apk.yml` runs on pushes to main, pull requests targeting main and manual dispatch. It runs transpiler/gameplay unit tests, lints the HolyC tree, transpiles the source, compiles and executes a native host smoke test against the generated game code, builds `:app:assembleDebug`, and uploads `artifacts/game.apk` as the `game-apk` workflow artifact.

## HolyC 75% target

The repository enforces the 75% target against **all first-party executable production source**, including the native C/C++ SDL/Aiwnios platform adapters and the Java/Kotlin Android bootstrap. This intentionally strict denominator excludes only vendored SDL2/Aiwnios sources, generated C, tests, build scripts, CI configuration and documentation.

The reproducible counter is `scripts/holyc_sloc.py`; it removes comments and quoted literal contents before counting non-empty source lines in `src/**/*.HC`, `runtime/**/*.HC`, `app/src/main/cpp/**/*.{c,cc,cpp,h,hh,hpp}` and `app/src/main/java/**/*.{java,kt}`. CI fails if the HolyC share falls below 75%.

**Current measured result: 1,936 / 2,574 production SLOC = 75.21% HolyC.** The remaining 638 SLOC are platform glue and Android bootstrap, not game rules. All gameplay systems—nine weapon families, four enemy archetypes, three bosses, progression, merchant/chest economy, procedural sprites, music and sound sequencing—are authored in `.HC`.

## Aiwnios Android runtime status

The default APK continues using the compatibility transpilation path. The opt-in experimental APK is built with `-PaiwniosRuntime=true`, includes the ARM64 HCRT/T-drive and omits generated game C. CI verifies that the same `AiwniosGameBoot.HC` executes the actual game entrypoint on native AArch64 HCRT, and that the Android shared library contains the embedded Aiwnios entrypoint. Device installation and runtime validation remain necessary before switching the default app path.

See [docs/AIWNIOS_ANDROID_PORT.md](docs/AIWNIOS_ANDROID_PORT.md) for the port milestones, evidence and remaining device checks.


See [docs/AIWNIOS_ANDROID_PORT.md](docs/AIWNIOS_ANDROID_PORT.md) for the confirmed compiler cross-build and remaining native runtime milestones. The experimental HolyC launcher is `runtime/AiwniosGameBoot.HC`; its required T: drive layout and the remaining shared-library/ARM64-boot milestones are documented there. The Aiwnios artifact is a compiler-port proof, not the runtime used by this APK.
