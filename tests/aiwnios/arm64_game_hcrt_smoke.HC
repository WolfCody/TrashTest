// Execute the real game boot file with deterministic host stubs.
// GameMain receives a quit event immediately after initialization, allowing
// the native Aiwnios runtime to compile and enter the complete game source.
I64 smokeQuitSent = 0;
I64 smokePlatformStartCalled = 0;
I64 smokePlatformShutdownCalled = 0;
I64 smokePlatformPresentCalled = 0;

I64 PlatformStart() {
    smokePlatformStartCalled = 1;
    return 1;
}

U0 PlatformShutdown() {
    smokePlatformShutdownCalled = 1;
}

U0 PlatformPresent() {
    smokePlatformPresentCalled = 1;
}

F64 PlatformWidth() {
    return 480.0;
}

F64 PlatformHeight() {
    return 800.0;
}

I64 PlatformTicksMs() {
    return 16;
}

I64 PlatformPollEvent(I64 *kind, I64 *pointer, F64 *x, F64 *y) {
    // Allow one complete update/render/present frame before quitting.
    if (!smokePlatformPresentCalled || smokeQuitSent) return 0;
    smokeQuitSent = 1;
    *kind = 5;
    *pointer = -1;
    *x = 0.0;
    *y = 0.0;
    return 1;
}

U0 PlatformClear(U8 r, U8 g, U8 b, U8 a) {
}

U0 PlatformRect(F64 x, F64 y, F64 width, F64 height,
                U8 r, U8 g, U8 b, U8 a) {
}

U0 PlatformLine(F64 x1, F64 y1, F64 x2, F64 y2,
                U8 r, U8 g, U8 b, U8 a) {
}

U0 PlatformAudioTone(I64 midiNote, I64 durationMs,
                     I64 volume, I64 waveform) {
}

#include "T:/TrashSurvivors/src/00_types.HC"
#include "T:/TrashSurvivors/src/01_platform.HC"
#include "T:/TrashSurvivors/src/10_primitives.HC"
#include "T:/TrashSurvivors/src/20_game.HC"
#include "T:/TrashSurvivors/src/30_render.HC"
#include "T:/TrashSurvivors/src/99_entry.HC"

"AIWNIOS_GAME_CALL_BEGIN\n";
GameMain(0, 0);
"AIWNIOS_GAME_CALL_END\n";

if (smokePlatformStartCalled) "AIWNIOS_GAME_START_OK\n";
else "AIWNIOS_GAME_START_MISSING\n";
if (smokePlatformPresentCalled) "AIWNIOS_GAME_PRESENT_OK\n";
else "AIWNIOS_GAME_PRESENT_MISSING\n";
if (smokeQuitSent) "AIWNIOS_GAME_QUIT_OK\n";
else "AIWNIOS_GAME_QUIT_MISSING\n";
if (smokePlatformShutdownCalled) "AIWNIOS_GAME_SHUTDOWN_OK\n";
else "AIWNIOS_GAME_SHUTDOWN_MISSING\n";

if (smokePlatformStartCalled && smokePlatformPresentCalled && smokeQuitSent && smokePlatformShutdownCalled) {
    "AIWNIOS_ARM64_GAME_HCRT_SMOKE_OK\n";
} else {
    "AIWNIOS_ARM64_GAME_HCRT_SMOKE_FAILED\n";
}
