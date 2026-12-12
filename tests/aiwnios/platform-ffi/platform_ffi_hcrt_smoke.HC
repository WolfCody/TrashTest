// The production platform source intentionally has no prototypes in runtime
// mode: the embedded host registered these names before compiling this file.
#include "T:/TrashSurvivors/src/01_platform.HC"

// These calls resolve through the registered Aiwnios host-export table. The host runner
// validates every argument and the values written through the event pointers.
I64 eventKind = 0;
I64 pointer = 0;
F64 eventX = 0.0;
F64 eventY = 0.0;

"AIWNIOS_PLATFORM_FFI_BEGIN\n";
if (PlatformStart() != 1) PlatformClear(0, 0, 0, 0);
"AIWNIOS_PLATFORM_FFI_START_OK\n";
PlatformClear(11, 22, 33, 44);
PlatformRect(PlatformWidth(), PlatformHeight(),
             300.75, 44.5, 101, 102, 103, 104);
if (PlatformPollEvent(&eventKind, &pointer, &eventX, &eventY) != 1)
    PlatformClear(0, 0, 0, 0);
PlatformLine(eventKind, pointer, eventX, eventY,
             201, 202, 203, 204);
PlatformAudioTone(PlatformTicksMs(), 240, 65, 3);
PlatformPresent();
PlatformShutdown();

"AIWNIOS_ARM64_PLATFORM_FFI_HCRT_SCRIPT_FINISHED\n";
ExitAiwnios(0);
