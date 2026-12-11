
U0 GameShutdown() {
    game.joyActive = 0;
}

I64 GameMain(I64 argc, U8 **argv) {
    if (PlatformStart() == 0) return 1;
    if (LauncherWaitForStart() == 0) {
        PlatformShutdown();
        return 0;
    }
    GameInit();

    I64 running = 1;
    I64 previous = PlatformTicksMs();
    I64 eventKind = 0;
    I64 pointer = -1;
    F64 eventX = 0.0;
    F64 eventY = 0.0;

    while (running != 0) {
        I64 now = PlatformTicksMs();
        F64 delta = (F64)(now - previous) / 1000.0;
        previous = now;
        delta = Clamp(delta, 0.0, 0.05);

        while (PlatformPollEvent(&eventKind, &pointer, &eventX, &eventY) != 0) {
            if (eventKind == 5) {
                running = 0;
            } else {
                GameHandleInput(eventKind, pointer, eventX, eventY);
            }
        }
        if (running != 0) {
            GameUpdate(delta);
            GameRender();
        }
    }
    GameShutdown();
    PlatformShutdown();
    return 0;
}
