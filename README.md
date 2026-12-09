# Trash Survivors — HolyC Android Prototype

A touch-controlled 2D top-down survival game for Android. Game state, combat, progression, boss AI, player character drawing and all in-game UI are authored in HolyC-style `.HC` files. A small documented HolyC-subset transpiler converts those files to C before the Android NDK builds the APK.

## Gameplay

- **Jack is the playable character.** His dark angular wolf avatar is drawn from HolyC primitives: pointed ears, layered charcoal head/ruff, bright red eyes, dark muzzle and a small fang. No external image assets are required.
- A floating virtual joystick appears at the first finger touch; drag to move. The camera follows Jack over an endless grid.
- Jack automatically fires at the nearest target. Projectiles can hit regular enemies or the active boss.
- Regular enemies approach Jack and deal contact damage. Defeated enemies drop green experience crystals.
- Collecting enough crystals pauses the game for one of three upgrades: damage, attack speed or movement speed.
- **Boss encounters:** the first boss arrives at 60 seconds; after each defeat, the next encounter is scheduled 75 seconds later. Three archetypes rotate: Scrap Titan, Ash Stalker and Iron Warden. Each has different health/speed/attack timing, a visible health bar, a radial shockwave and an enrage phase at half health. Bosses drop a ring of experience crystals and increase the difficulty of later encounters.
- Health, XP, level, timer, kill count, boss warnings, boss health and restart state are rendered with primitive SDL2 shapes and the built-in bitmap glyph table.

## Controls

- Touch and drag anywhere to move Jack with the floating joystick.
- Release to stop.
- During level-up, tap one of the three upgrade cards.
- After defeat, tap to restart.

## Language boundary

- `src/**/*.HC`: all game state, movement, spawning, enemy/boss AI, collision math, auto-targeting, projectile simulation, progression, input interpretation, Jack/boss drawing and in-game UI.
- `scripts/holyc_transpile.py`: build-time source transformation only. It maps the documented subset (`U0`, `I64`, `F64`, `U8`, named class blocks, implicit standalone string output and bare zero-argument calls) to C equivalents.
- `scripts/holyc_lint.py`: rejects accidental C-style type spellings, C headers, `struct` and `void main()` in the HolyC game source.
- `app/src/main/cpp/sdl_bridge.c`: platform-only SDL2 adapter (window/lifecycle support, primitive drawing calls, touch/mouse event conversion and the SDL entry point). It contains no gameplay rules.
- `app/src/main/java/.../MainActivity.java`: the only project-authored Java file; it only subclasses SDLActivity.
- `sdl2/` compiles the Java Android support classes distributed by SDL2 itself. These upstream classes provide SDL2's Android lifecycle/input bridge; no game logic is placed in them.

The transpiler intentionally implements a small explicit HolyC subset, not the whole TempleOS language. All gameplay logic and the procedural Jack/boss visuals remain in `.HC`; generated C is a build product.

## Build locally

Requirements: JDK 17, Android SDK, Android NDK 30.0.16248370, CMake 3.31.6, Gradle 9.6.0 and Python 3.

    bash scripts/prepare_sdl2.sh
    python3 -m unittest discover -s scripts -p 'test_*.py' -v
    python3 scripts/holyc_lint.py --src src
    python3 scripts/holyc_transpile.py --src src --out app/build/generated/holyc/game.c
    gradle :app:assembleDebug

APK output: `app/build/outputs/apk/debug/app-debug.apk`.

## GitHub Actions

`.github/workflows/build-apk.yml` runs on pushes to main, pull requests targeting main and manual dispatch. It installs the Android toolchain, downloads pinned SDL2 sources, runs transpiler and gameplay feature tests, lints the HolyC tree, transpiles `.HC` sources, builds `:app:assembleDebug`, and uploads `artifacts/game.apk` as the `game-apk` workflow artifact.

## Aiwnios Android port status

The separate `probe-aiwnios-android.yml` workflow has successfully cross-built the pinned Aiwnios compiler/runtime as an Android Bionic AArch64 ELF and verified its ELF header/dependencies. That is a compiler-port milestone, not yet the runtime used by this APK. The current APK still uses the documented HolyC-subset transpiler + Android NDK path. NativeActivity embedding, in-process HolyC execution and JIT/AOT policy validation remain separate milestones.
