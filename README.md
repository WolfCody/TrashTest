# Trash Survivors — HolyC Android Prototype

A minimal 2D top-down survival game for Android. Gameplay and all in-game rendering/UI logic are authored in .HC files; a small, documented HolyC-subset transpiler converts those sources to C before the Android NDK compiles them.

## Game controls and loop

- A floating virtual joystick appears wherever the first finger touches; drag to move the blue player square.
- The camera follows the player over an endless grid.
- The player automatically targets the nearest red square every 1.2 seconds.
- Defeated enemies leave green experience crystals.
- On level-up, gameplay pauses until one of three upgrade cards is tapped: damage, attack speed, or movement speed.
- Health, experience, level, timer, and restart state are rendered from primitive SDL2 shapes and a tiny bitmap glyph table. No external images or font files are used.

## Language boundary

- src/**/*.HC: all game state, movement, spawning, collision math, auto-targeting, progression, input interpretation, drawing composition, and in-game UI.
- scripts/holyc_transpile.py: build-time source transformation only. It maps U0, I64, F64, U8, named class blocks, implicit standalone string output, and bare no-argument function references to their C equivalents.
- app/src/main/cpp/sdl_bridge.c: platform-only SDL2 adapter (window creation, primitive drawing calls, touch/mouse event conversion, and the SDL entry point). It contains no gameplay rules.
- app/src/main/java/.../MainActivity.java: the only project-authored Java file; it only subclasses SDLActivity.
- sdl2/ compiles the Java Android support classes distributed by SDL2 itself. These upstream classes are required by SDL2's Android lifecycle/input bridge; no game logic is placed in them.

The transpiler intentionally implements a small explicit HolyC subset, not the whole TempleOS language. The linter rejects C-style type spellings, C headers, struct, and void main() inside .HC sources.

## Build locally

Requirements: JDK 17, Android SDK, Android NDK 30.0.16248370, CMake 3.31.6, Gradle 9.6.0, and Python 3.

    bash scripts/prepare_sdl2.sh
    python3 -m unittest discover -s scripts -p 'test_*.py' -v
    python3 scripts/holyc_lint.py --src src
    python3 scripts/holyc_transpile.py --src src --out app/build/generated/holyc/game.c
    gradle :app:assembleDebug

APK output: app/build/outputs/apk/debug/app-debug.apk.

## GitHub Actions

.github/workflows/build-apk.yml runs on pushes to main, pull requests targeting main, and manual dispatch. It installs the Android toolchain, downloads the pinned SDL2 source, tests and lints the HolyC frontend, transpiles .HC sources, builds assembleDebug, and uploads artifacts/game.apk as the game-apk workflow artifact.
