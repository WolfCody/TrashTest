// Aiwnios registers Platform* as host exports before executing the game boot
// file. Runtime HolyC resolves those names directly from its host symbol table.
// The host transpiler gets its C prototypes from app/src/main/cpp/game_runtime.h.
// The deterministic HCRT gameplay smoke supplies HolyC stubs, so it needs
// declarations before those definitions.
#ifdef AIWNIOS_HCRT_SMOKE
I64 PlatformStart();
U0 PlatformShutdown();
U0 PlatformPresent();
F64 PlatformWidth();
F64 PlatformHeight();
I64 PlatformTicksMs();
I64 PlatformPollEvent(I64 *kind, I64 *pointer, F64 *x, F64 *y);
U0 PlatformClear(U8 r, U8 g, U8 b, U8 a);
U0 PlatformRect(F64 x, F64 y, F64 width, F64 height, U8 r, U8 g, U8 b, U8 a);
U0 PlatformLine(F64 x1, F64 y1, F64 x2, F64 y2, U8 r, U8 g, U8 b, U8 a);
U0 PlatformAudioTone(I64 midiNote, I64 durationMs, I64 volume, I64 waveform);
#endif
