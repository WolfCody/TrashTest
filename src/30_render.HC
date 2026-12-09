U0 DrawRing(F64 centerX, F64 centerY, F64 radius, U8 r, U8 g, U8 b) {
    I64 i = 0;
    F64 oldX = centerX + radius;
    F64 oldY = centerY;
    while (i <= 32) {
        F64 angle = (F64)i * 6.28318530718 / 32.0;
        F64 newX = centerX + cos(angle) * radius;
        F64 newY = centerY + sin(angle) * radius;
        PlatformLine(oldX, oldY, newX, newY, r, g, b, 230);
        oldX = newX;
        oldY = newY;
        i++;
    }
}

U0 DrawDiamond(F64 x, F64 y, F64 size, U8 r, U8 g, U8 b) {
    PlatformLine(x, y - size, x + size, y, r, g, b, 255);
    PlatformLine(x + size, y, x, y + size, r, g, b, 255);
    PlatformLine(x, y + size, x - size, y, r, g, b, 255);
    PlatformLine(x - size, y, x, y - size, r, g, b, 255);
    PlatformLine(x, y - size * 0.45, x + size * 0.45, y, 165, 255, 185, 255);
}

U0 DrawGrid() {
    F64 spacing = 56.0;
    F64 offsetX = fmod(game.screenW * 0.5 - game.player.x, spacing);
    F64 offsetY = fmod(game.screenH * 0.5 - game.player.y, spacing);
    F64 x = offsetX;
    while (x < game.screenW) {
        if (x >= 0.0) PlatformLine(x, 0.0, x, game.screenH, 27, 36, 54, 255);
        x += spacing;
    }
    F64 y = offsetY;
    while (y < game.screenH) {
        if (y >= 0.0) PlatformLine(0.0, y, game.screenW, y, 27, 36, 54, 255);
        y += spacing;
    }
}

U0 DrawWorld() {
    F64 centerX = game.screenW * 0.5;
    F64 centerY = game.screenH * 0.5;
    I64 i = 0;
    while (i < 96) {
        if (crystals[i].alive != 0) {
            F64 x = centerX + crystals[i].x - game.player.x;
            F64 y = centerY + crystals[i].y - game.player.y;
            if (x > -20.0 && x < game.screenW + 20.0 && y > -20.0 && y < game.screenH + 20.0) {
                DrawDiamond(x, y, 8.0, 80, 245, 132);
            }
        }
        i++;
    }

    i = 0;
    while (i < 96) {
        if (enemies[i].alive != 0) {
            F64 x = centerX + enemies[i].x - game.player.x;
            F64 y = centerY + enemies[i].y - game.player.y;
            if (x > -30.0 && x < game.screenW + 30.0 && y > -30.0 && y < game.screenH + 30.0) {
                PlatformRect(x - 12.0, y - 12.0, 24.0, 24.0, 224, 65, 82, 255);
                PlatformRect(x - 5.0, y - 5.0, 10.0, 10.0, 126, 36, 57, 255);
            }
        }
        i++;
    }

    i = 0;
    while (i < 64) {
        if (sparks[i].alive != 0) {
            F64 x = centerX + sparks[i].x - game.player.x;
            F64 y = centerY + sparks[i].y - game.player.y;
            PlatformRect(x - 4.0, y - 4.0, 8.0, 8.0, 112, 218, 255, 255);
        }
        i++;
    }
    PlatformRect(centerX - 14.0, centerY - 14.0, 28.0, 28.0, 65, 151, 255, 255);
    PlatformRect(centerX - 7.0, centerY - 7.0, 14.0, 14.0, 175, 221, 255, 255);
}

U0 DrawHud() {
    F64 margin = 16.0;
    F64 barWidth = game.screenW * 0.38;
    F64 hpRatio = Clamp(game.hp / game.maxHp, 0.0, 1.0);
    PlatformRect(margin, margin, barWidth, 13.0, 40, 47, 64, 255);
    PlatformRect(margin, margin, barWidth * hpRatio, 13.0, 235, 75, 94, 255);
    DrawText("HP", margin, margin + 19.0, 2.2, 238, 241, 250);
    DrawText("LV", margin + barWidth + 12.0, margin + 1.0, 2.2, 160, 180, 205);
    DrawInt(game.level, margin + barWidth + 42.0, margin + 1.0, 2.2, 255, 255, 255);

    I64 minutes = (I64)(game.elapsed / 60.0);
    I64 seconds = (I64)game.elapsed - minutes * 60;
    DrawText("TIME", game.screenW - 112.0, margin + 1.0, 2.2, 160, 180, 205);
    DrawInt(minutes, game.screenW - 58.0, margin + 1.0, 2.2, 255, 255, 255);
    DrawText(":", game.screenW - 43.0, margin + 1.0, 2.2, 255, 255, 255);
    if (seconds < 10) {
        DrawInt(0, game.screenW - 34.0, margin + 1.0, 2.2, 255, 255, 255);
        DrawInt(seconds, game.screenW - 19.0, margin + 1.0, 2.2, 255, 255, 255);
    } else {
        DrawInt(seconds, game.screenW - 34.0, margin + 1.0, 2.2, 255, 255, 255);
    }

    F64 xpRatio = Clamp(game.xp / game.xpNeed, 0.0, 1.0);
    F64 xpY = game.screenH - 24.0;
    PlatformRect(0.0, xpY, game.screenW, 12.0, 36, 46, 61, 255);
    PlatformRect(0.0, xpY, game.screenW * xpRatio, 12.0, 74, 220, 126, 255);
    DrawText("XP", margin, xpY - 16.0, 2.0, 160, 235, 181);
    DrawInt(game.kills, game.screenW - 54.0, xpY - 16.0, 2.0, 190, 203, 222);

    if (game.joyActive != 0) {
        F64 knobX = game.joyBaseX + game.joyX * 48.0;
        F64 knobY = game.joyBaseY + game.joyY * 48.0;
        DrawRing(game.joyBaseX, game.joyBaseY, 52.0, 120, 155, 190);
        DrawRing(knobX, knobY, 22.0, 178, 210, 245);
        PlatformRect(knobX - 5.0, knobY - 5.0, 10.0, 10.0, 158, 207, 255, 230);
    }
}

U0 DrawLevelChoice() {
    PlatformRect(0.0, 0.0, game.screenW, game.screenH, 5, 8, 15, 225);
    DrawText("LEVEL UP", game.screenW * 0.5 - 61.0, game.screenH * 0.25, 4.0, 247, 250, 255);
    DrawText("PICK ONE", game.screenW * 0.5 - 42.0, game.screenH * 0.25 + 36.0, 2.4, 150, 174, 205);
    F64 cardY = game.screenH * 0.42;
    F64 gap = 10.0;
    F64 cardW = (game.screenW - 4.0 * gap) / 3.0;
    I64 i = 0;
    while (i < 3) {
        F64 cardX = gap + i * (cardW + gap);
        PlatformRect(cardX, cardY, cardW, game.screenH * 0.25, 25, 34, 51, 255);
        PlatformRect(cardX, cardY, cardW, 4.0, 76, 164, 245, 255);
        if (i == 0) {
            DrawText("DAMAGE", cardX + 8.0, cardY + 28.0, 2.1, 255, 153, 155);
            DrawText("POWER", cardX + 8.0, cardY + 48.0, 1.8, 186, 197, 216);
        } else if (i == 1) {
            DrawText("RAPID", cardX + 8.0, cardY + 28.0, 2.1, 143, 217, 255);
            DrawText("ATTACK", cardX + 8.0, cardY + 48.0, 1.8, 186, 197, 216);
        } else {
            DrawText("MOVE", cardX + 8.0, cardY + 28.0, 2.1, 151, 243, 174);
            DrawText("SPEED", cardX + 8.0, cardY + 48.0, 1.8, 186, 197, 216);
        }
        i++;
    }
    DrawText("TAP A CARD", game.screenW * 0.5 - 50.0, cardY + game.screenH * 0.25 + 28.0, 2.2, 215, 224, 241);
}

U0 DrawGameOver() {
    PlatformRect(0.0, 0.0, game.screenW, game.screenH, 5, 8, 15, 230);
    DrawText("GAME OVER", game.screenW * 0.5 - 78.0, game.screenH * 0.40, 4.0, 255, 104, 116);
    DrawText("TIME", game.screenW * 0.5 - 30.0, game.screenH * 0.49, 2.5, 176, 194, 221);
    I64 seconds = (I64)game.elapsed;
    DrawInt(seconds, game.screenW * 0.5 - 12.0, game.screenH * 0.49 + 26.0, 3.0, 255, 255, 255);
    DrawText("TAP TO RESTART", game.screenW * 0.5 - 78.0, game.screenH * 0.61, 2.4, 157, 207, 255);
}

U0 GameRender() {
    game.screenW = PlatformWidth;
    game.screenH = PlatformHeight;
    PlatformClear(9, 13, 22, 255);
    DrawGrid;
    DrawWorld;
    DrawHud;
    if (game.levelUp != 0) DrawLevelChoice;
    if (game.dead != 0) DrawGameOver;
    PlatformPresent;
}
