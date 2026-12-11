/*
 * Offline native launcher for Trash Survivors.
 *
 * This deliberately uses only HolyC drawing/input primitives: it resembles a
 * compact browser window, but it is not a WebView and does not load HTML,
 * JavaScript, remote content or network resources.
 */

I64 LauncherWaitForStart() {
    F64 screenW = PlatformWidth();
    F64 screenH = PlatformHeight();
    I64 eventKind = 0;
    I64 pointer = -1;
    F64 eventX = 0.0;
    F64 eventY = 0.0;

    while (1) {
        F64 centerX = screenW * 0.5;
        F64 buttonX = centerX - 116.0;
        F64 buttonY = screenH * 0.70;

        PlatformClear(6, 8, 14, 255);

        /* Window frame and browser-like top bar. */
        PlatformRect(12.0, 12.0, screenW - 24.0, screenH - 24.0,
                     24, 31, 45, 255);
        PlatformRect(16.0, 16.0, screenW - 32.0, 46.0,
                     37, 46, 64, 255);
        PlatformRect(30.0, 34.0, 10.0, 10.0, 211, 75, 90, 255);
        PlatformRect(47.0, 34.0, 10.0, 10.0, 226, 174, 79, 255);
        PlatformRect(64.0, 34.0, 10.0, 10.0, 91, 174, 132, 255);
        PlatformRect(91.0, 25.0, screenW - 119.0, 28.0,
                     16, 21, 32, 255);
        DrawText("OFFLINE://HOLYC", 103.0, 31.0, 1.5,
                 154, 174, 204);

        /* The page is fully local and rendered by the game's HolyC renderer. */
        PlatformRect(24.0, 70.0, screenW - 48.0, screenH - 94.0,
                     10, 13, 21, 255);
        PlatformLine(42.0, 79.0, screenW - 42.0, 79.0,
                     56, 78, 109, 255);

        DrawText("TRASH SURVIVORS", centerX - 96.0, screenH * 0.19,
                 3.0, 225, 234, 248);
        DrawText("AIWNIOS HOLYC EDITION", centerX - 78.0, screenH * 0.25,
                 1.5, 119, 164, 224);

        /* Jack is drawn with the same native HolyC sprite used in the game. */
        DrawJackPlayer(centerX, screenH * 0.45);

        PlatformRect(buttonX - 3.0, buttonY - 3.0, 238.0, 72.0,
                     47, 105, 160, 255);
        PlatformRect(buttonX, buttonY, 232.0, 66.0,
                     35, 75, 116, 255);
        DrawText("START GAME", buttonX + 56.0, buttonY + 25.0,
                 2.8, 244, 248, 255);

        DrawText("NO NETWORK REQUIRED", centerX - 72.0,
                 buttonY + 88.0, 1.8, 113, 130, 154);
        DrawText("HOLYC GAMEPLAY  /  RUST PLATFORM",
                 centerX - 102.0, screenH - 52.0, 1.2,
                 84, 99, 122);

        PlatformPresent();

        while (PlatformPollEvent(&eventKind, &pointer, &eventX, &eventY) != 0) {
            if (eventKind == 5) return 0;

            if (eventKind == 4) {
                if (eventX > 0.0) screenW = eventX;
                if (eventY > 0.0) screenH = eventY;
            } else if (eventKind == 1) {
                buttonX = screenW * 0.5 - 116.0;
                buttonY = screenH * 0.70;
                if (eventX >= buttonX && eventX <= buttonX + 232.0 &&
                    eventY >= buttonY && eventY <= buttonY + 66.0) {
                    return 1;
                }
            }
        }
    }

    return 0;
}
