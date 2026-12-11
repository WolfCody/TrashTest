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
- **Run Director:** seven escalating threat tiers tighten the spawn cadence and improve enemy stats. Three elite affixes add armored Bulwarks, lunging Stalkers and pulse-casting Hexers, each with a distinct sprite treatment, damage pattern and bounty.
- **Run orders and streaks:** six rotating contracts challenge kills, elite hunts, crystal collection, survival time, bosses and chests. Kill chains build a timed combo multiplier; contract completion and combo milestones award coins, XP and score.
- **Achievements and run ranks:** eight run milestones award one-time rewards. The game-over report shows score, elite kills, best combo, completed orders, rank and the final run bonus.
- **Boss encounters:** the first boss arrives at 60 seconds; after each defeat, the next encounter is scheduled 75 seconds later. Three archetypes rotate: Scrap Titan, Ash Stalker and Iron Warden. Their HolyC-drawn silhouettes now have distinct armor, proportions and ornaments; each retains different health/speed/attack timing, a visible health bar, a radial shockwave and an enrage phase at half health.
- Health, XP, level, timer, kills, coins, active progression and passive perk levels, boss warnings/health and restart state are rendered with primitive SDL2 shapes and the built-in bitmap glyph table.
- **Original procedural soundtrack:** HolyC schedules a four-bar minor-key arcade motif with bass pulses, sustained chord tones and a repeating lead. Boss encounters add a lower rhythmic layer. No third-party song or audio recording is bundled.
- **Gameplay sound effects:** HolyC triggers distinct abstract synth cues for attacks, crystal pickups, chest rewards, boss arrival/defeat/enrage, damage, merchant arrival, purchases and level-ups. SDL2 provides optional low-level audio playback; gameplay and musical sequencing remain in `.HC`.

## Offline launcher

The app opens with a native, browser-style launcher panel drawn entirely by HolyC. Tap **START GAME** to enter the survival run. The panel is local UI, not an Android WebView: it loads no HTML, JavaScript, remote page or network content. Aiwnios executes the same HolyC launcher and gameplay modules.

## Controls

- Touch and drag anywhere to move Jack with the floating joystick.
- Release to stop.
- Walk over crystals and treasure chests to collect them.
- When the trader is nearby, tap SHOP, then tap one of the three offers. Tap CLOSE to leave without buying.
- During level-up, tap one of the three upgrade cards.
- After defeat, tap to restart.

## Language boundary and runtime status

- `src/**/*.HC`: all game state, simulation, movement, spawning, enemy/boss/elite AI, collision math, weapon and passive effects, merchant/chest economy, Run Director threat tiers, contracts, combo scoring, achievements, run ranking, input interpretation, original music sequencing, event-to-sound mapping, Jack/boss/effect drawing and in-game UI.
- `scripts/holyc_transpile.py`: build-time source transformation only. It maps the documented subset (`U0`, `I64`, `F64`, `U8`, named class blocks, implicit standalone string output and bare zero-argument calls) to C equivalents. It is not a full TempleOS HolyC compiler.
- `scripts/holyc_lint.py`: rejects accidental C-style type spellings, C headers, `struct` and `void main()` in the HolyC game source.
- `app/src/main/cpp/sdl_bridge.c`: minimal SDL2 host adapter for window/device lifecycle, primitive drawing calls, touch/mouse event conversion and the SDL entrypoint. It contains no game rules, music sequence, audio DSP or T-drive validation logic.
- `app/src/main/rust-audio/`: Rust `staticlib` for the allocation-free 32-voice audio DSP/mixer and the feature-gated Aiwnios Android bootstrap. HolyC still schedules every note and sound event; Rust validates the staged T-drive and launches Aiwnios only in the experimental runtime build; SDL C owns the Android audio-device lifecycle and callback lock.
- `app/src/main/java/.../MainActivity.java` and `AiwniosAssetInstaller.java`: Android activity bootstrap and the platform-required T: asset copy/atomic install/verification; they do not implement gameplay rules.
- `sdl2/` compiles the Java Android support classes distributed by SDL2 itself.

**The default Android build still uses the compatibility transpilation path.** It transpiles the supported HolyC subset to C and links that output with the C/SDL2 platform adapter. Separately, the opt-in Aiwnios build executes the same game sources through the native HolyC runtime and omits the generated game C translation unit. CI has verified native ARM64 HCRT execution of the real `AiwniosGameBoot.HC`, including a rendered frame and clean shutdown, and has built the corresponding experimental Android APK. Physical-device validation of JIT memory permissions, SDL lifecycle, touch input and audio is still outstanding; the default build is therefore intentionally unchanged.

The C and Java files remain narrow platform/FFI boundaries: SDL window and device I/O, Aiwnios symbol marshalling, Android activity and T-drive installation. Runtime asset validation and native Aiwnios launch are handled by the Rust platform crate in the experimental build. Game rules, enemy/boss AI, weapons, progression, drawing commands, and music/sound sequencing remain in HolyC.

## Build locally

Requirements: JDK 17, Android SDK, Android NDK 30.0.16248370, CMake 3.31.6, Gradle 9.6.0, Python 3, a host C compiler, and Rust stable with Cargo (the Android CMake build cross-compiles `aarch64-linux-android`).

    bash scripts/prepare_sdl2.sh
    cargo test --manifest-path app/src/main/rust-audio/Cargo.toml
    python3 -m unittest discover -s scripts -p 'test_*.py' -v
    python3 scripts/holyc_lint.py --src src
    python3 scripts/holyc_transpile.py --src src --out app/build/generated/holyc/game.c
    cc -std=c11 -Iapp/src/main/cpp -Ilibs/SDL2/include scripts/native_game_smoke.c -lm -o /tmp/trash-survivors-smoke
    /tmp/trash-survivors-smoke
    gradle :app:assembleDebug

APK output: `app/build/outputs/apk/debug/app-debug.apk`.

## GitHub Actions

`.github/workflows/build-apk.yml` runs on pushes to main, pull requests targeting main and manual dispatch. It runs transpiler/gameplay unit tests, lints the HolyC tree, transpiles the source, compiles and executes a native host smoke test against the generated game code, builds `:app:assembleDebug`, and uploads `artifacts/game.apk` as the `game-apk` workflow artifact.

## HolyC 75% target and Rust platform boundary

HolyC remains the sole source of gameplay rules. The enforced metric is based on
comment/literal-stripped production SLOC:

```text
H = SLOC in src/**/*.HC and runtime/**/*.HC
N = all first-party non-HolyC gameplay/runtime source under app/src/main
    (C/C++/Java/Kotlin/Rust/etc.), excluding only exact platform-boundary paths
HolyC gameplay/runtime share = 100 * H / (H + N)
```

CI enforces `python3 scripts/holyc_sloc.py --min-holyc-pct 75`. Rust gameplay
code is counted as non-HolyC automatically; only the exact Rust audio DSP file
is allowlisted as platform glue. The platform allowlist is intentionally
restricted to SDL/Android lifecycle and device I/O, Aiwnios ABI marshalling,
Android asset installation and audio sample rendering. It must never contain
gameplay rules.

The script separately reports the **whole-app HolyC share**, which also
includes platform glue. This avoids pretending that SDL/Android entry points
are HolyC while keeping the 75% target strict for all game/runtime logic.
The current measured values are printed by the script and CI; this README does
not repeat stale SLOC snapshots.

The separation is documented in [docs/HOLYC_RUST_ARCHITECTURE.md](docs/HOLYC_RUST_ARCHITECTURE.md).
Current gameplay features include nine weapon families, eight chest-unlocked
weapon evolutions, four base enemy archetypes plus elite variants, three
bosses, seven threat tiers, six rotating contracts, combo progression,
achievements, merchant/chest economy, ranked run summaries, procedural
sprites, music and sound sequencing. All such logic stays in `.HC`.

## Aiwnios Android runtime status

The default APK continues using the compatibility transpilation path. The opt-in experimental APK is built with `-PaiwniosRuntime=true`, includes the ARM64 HCRT/T-drive and omits generated game C. CI verifies that the same `AiwniosGameBoot.HC` executes the actual game entrypoint on native AArch64 HCRT, and that the Android shared library contains the embedded Aiwnios entrypoint. Device installation and runtime validation remain necessary before switching the default app path.

See [docs/AIWNIOS_ANDROID_PORT.md](docs/AIWNIOS_ANDROID_PORT.md) for the port milestones, evidence and remaining device checks.


