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

U0 DrawTriangleOutline(F64 ax, F64 ay, F64 bx, F64 by, F64 cx, F64 cy, U8 r, U8 g, U8 b) {
    PlatformLine(ax, ay, bx, by, r, g, b, 255);
    PlatformLine(bx, by, cx, cy, r, g, b, 255);
    PlatformLine(cx, cy, ax, ay, r, g, b, 255);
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

U0 DrawJackPlayer(F64 centerX, F64 centerY) {
    DrawRing(centerX, centerY + 6.0, 31.0, 48, 67, 91);

    PlatformRect(centerX - 18.0, centerY + 8.0, 36.0, 25.0, 2, 3, 7, 255);
    PlatformRect(centerX - 14.0, centerY + 11.0, 28.0, 19.0, 28, 30, 38, 255);
    PlatformRect(centerX - 9.0, centerY + 17.0, 18.0, 13.0, 15, 17, 23, 255);

    DrawTriangleOutline(centerX - 17.0, centerY - 13.0, centerX - 24.0, centerY - 48.0,
                        centerX - 2.0, centerY - 31.0, 2, 3, 7);
    DrawTriangleOutline(centerX - 16.0, centerY - 18.0, centerX - 21.0, centerY - 42.0,
                        centerX - 7.0, centerY - 31.0, 48, 51, 60);
    DrawTriangleOutline(centerX + 17.0, centerY - 13.0, centerX + 24.0, centerY - 48.0,
                        centerX + 2.0, centerY - 31.0, 2, 3, 7);
    DrawTriangleOutline(centerX + 16.0, centerY - 18.0, centerX + 21.0, centerY - 42.0,
                        centerX + 7.0, centerY - 31.0, 48, 51, 60);

    PlatformRect(centerX - 22.0, centerY - 30.0, 44.0, 39.0, 1, 2, 5, 255);
    PlatformRect(centerX - 18.0, centerY - 27.0, 36.0, 32.0, 24, 27, 34, 255);
    PlatformRect(centerX - 13.0, centerY - 23.0, 26.0, 24.0, 35, 38, 46, 255);

    DrawTriangleOutline(centerX - 14.0, centerY - 28.0, centerX - 5.0, centerY - 38.0,
                        centerX - 2.0, centerY - 24.0, 2, 3, 7);
    DrawTriangleOutline(centerX - 5.0, centerY - 29.0, centerX + 5.0, centerY - 36.0,
                        centerX + 7.0, centerY - 24.0, 2, 3, 7);

    PlatformLine(centerX - 17.0, centerY - 3.0, centerX - 23.0, centerY + 5.0, 2, 3, 7, 255);
    PlatformLine(centerX - 23.0, centerY + 5.0, centerX - 13.0, centerY + 3.0, 2, 3, 7, 255);
    PlatformLine(centerX + 17.0, centerY - 3.0, centerX + 23.0, centerY + 5.0, 2, 3, 7, 255);
    PlatformLine(centerX + 23.0, centerY + 5.0, centerX + 13.0, centerY + 3.0, 2, 3, 7, 255);

    PlatformRect(centerX - 12.0, centerY - 13.0, 9.0, 5.0, 190, 30, 58, 255);
    PlatformRect(centerX + 3.0, centerY - 13.0, 9.0, 5.0, 190, 30, 58, 255);
    PlatformRect(centerX - 10.0, centerY - 12.0, 3.0, 2.0, 255, 105, 112, 255);
    PlatformRect(centerX + 5.0, centerY - 12.0, 3.0, 2.0, 255, 105, 112, 255);

    PlatformRect(centerX - 8.0, centerY - 1.0, 16.0, 8.0, 63, 66, 74, 255);
    PlatformRect(centerX - 3.0, centerY - 5.0, 6.0, 4.0, 2, 3, 7, 255);
    PlatformRect(centerX + 5.0, centerY + 5.0, 2.0, 5.0, 242, 244, 248, 255);
    PlatformLine(centerX - 4.0, centerY + 9.0, centerX + 4.0, centerY + 9.0, 4, 5, 9, 255);

    PlatformLine(centerX - 8.0, centerY + 21.0, centerX, centerY + 25.0, 170, 28, 51, 255);
    PlatformLine(centerX, centerY + 25.0, centerX + 8.0, centerY + 21.0, 170, 28, 51, 255);
}

U0 DrawBoss(F64 centerX, F64 centerY) {
    if (boss.alive == 0) return;
    F64 x = centerX + boss.x - game.player.x;
    F64 y = centerY + boss.y - game.player.y;
    if (x < -70.0 || x > game.screenW + 70.0 || y < -70.0 || y > game.screenH + 70.0) return;

    U8 cr = 210;
    U8 cg = 62;
    U8 cb = 76;
    if (boss.type == 1) {
        cr = 154;
        cg = 74;
        cb = 218;
    } else if (boss.type == 2) {
        cr = 220;
        cg = 151;
        cb = 55;
    }

    DrawRing(x, y, 39.0, cr, cg, cb);
    if (boss.pulseLife > 0.0) {
        DrawRing(x, y, boss.pulseRadius, 255, 98, 118);
    }
    PlatformRect(x - 27.0, y - 25.0, 54.0, 50.0, 2, 3, 7, 255);
    PlatformRect(x - 22.0, y - 20.0, 44.0, 40.0, cr, cg, cb, 255);
    PlatformRect(x - 14.0, y - 12.0, 28.0, 24.0, 38, 23, 34, 255);
    DrawTriangleOutline(x - 17.0, y - 14.0, x - 27.0, y - 34.0,
                        x - 5.0, y - 22.0, 2, 3, 7);
    DrawTriangleOutline(x + 17.0, y - 14.0, x + 27.0, y - 34.0,
                        x + 5.0, y - 22.0, 2, 3, 7);
    PlatformRect(x - 13.0, y - 5.0, 8.0, 5.0, 255, 217, 120, 255);
    PlatformRect(x + 5.0, y - 5.0, 8.0, 5.0, 255, 217, 120, 255);
    PlatformRect(x - 5.0, y + 7.0, 10.0, 6.0, 5, 5, 9, 255);
    if (boss.enraged != 0) {
        DrawRing(x, y, 47.0, 255, 35, 66);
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

    DrawBoss(centerX, centerY);

    i = 0;
    while (i < 64) {
        if (sparks[i].alive != 0) {
            F64 x = centerX + sparks[i].x - game.player.x;
            F64 y = centerY + sparks[i].y - game.player.y;
            PlatformRect(x - 4.0, y - 4.0, 8.0, 8.0, 112, 218, 255, 255);
        }
        i++;
    }
    DrawJackPlayer(centerX, centerY);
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

    if (boss.alive != 0) {
        if (boss.type == 0) DrawText("SCRAP TITAN", margin, margin + 43.0, 2.0, 255, 132, 139);
        else if (boss.type == 1) DrawText("ASH STALKER", margin, margin + 43.0, 2.0, 207, 151, 255);
        else DrawText("IRON WARDEN", margin, margin + 43.0, 2.0, 255, 196, 104);
        F64 bossRatio = Clamp(boss.hp / boss.maxHp, 0.0, 1.0);
        F64 bossBarWidth = game.screenW - margin * 2.0;
        PlatformRect(margin, margin + 60.0, bossBarWidth, 9.0, 45, 29, 39, 255);
        PlatformRect(margin, margin + 60.0, bossBarWidth * bossRatio, 9.0, 210, 55, 79, 255);
        if (boss.enraged != 0) DrawText("ENRAGED", game.screenW - 92.0, margin + 42.0, 1.8, 255, 80, 96);
    } else {
        F64 bossWait = game.bossNextTime - game.elapsed;
        if (bossWait > 0.0 && bossWait <= 3.5) {
            DrawText("BOSS INCOMING", game.screenW * 0.5 - 54.0, margin + 42.0, 2.0, 255, 112, 126);
        }
    }

    if (game.bossBannerWait > 0.0 && game.bossBannerState != 0) {
        F64 bannerY = game.screenH * 0.19;
        PlatformRect(game.screenW * 0.5 - 112.0, bannerY - 8.0, 224.0, 31.0, 9, 11, 19, 225);
        if (game.bossBannerState == 1) {
            DrawText("BOSS INCOMING", game.screenW * 0.5 - 54.0, bannerY, 2.0, 255, 112, 126);
        } else if (game.bossBannerState == 2) {
            DrawText("BOSS DEFEATED", game.screenW * 0.5 - 54.0, bannerY, 2.0, 145, 255, 177);
        } else if (game.bossBannerState == 3) {
            DrawText("BOSS ENRAGED", game.screenW * 0.5 - 52.0, bannerY, 2.0, 255, 76, 93);
        }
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
