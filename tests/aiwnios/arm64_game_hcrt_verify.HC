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
