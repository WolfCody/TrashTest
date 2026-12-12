// Android resolves these declarations through the registered STK C imports.
// The deterministic gameplay HCRT smoke replaces them with HolyC stubs instead.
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
#else
import I64 PlatformStart();
import U0 PlatformShutdown();
import U0 PlatformPresent();
import F64 PlatformWidth();
import F64 PlatformHeight();
import I64 PlatformTicksMs();
import I64 PlatformPollEvent(I64 *kind, I64 *pointer, F64 *x, F64 *y);
import U0 PlatformClear(U8 r, U8 g, U8 b, U8 a);
import U0 PlatformRect(F64 x, F64 y, F64 width, F64 height, U8 r, U8 g, U8 b, U8 a);
import U0 PlatformLine(F64 x1, F64 y1, F64 x2, F64 y2, U8 r, U8 g, U8 b, U8 a);
import U0 PlatformAudioTone(I64 midiNote, I64 durationMs, I64 volume, I64 waveform);
#endif
