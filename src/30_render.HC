U0 DrawRing(F64 centerX, F64 centerY, F64 radius, U8 r, U8 g, U8 b) {
    I64 i = 0;
    F64 oldX = centerX + radius;
    F64 oldY = centerY;
    while (i <= 32) {
        F64 angle = (F64)i * 6.28318530718 / 32.0;
        F64 newX = centerX + Cos(angle) * radius;
        F64 newY = centerY + Sin(angle) * radius;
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
    F64 offsetX = game.screenW * 0.5 - game.player.x;
    F64 offsetY = game.screenH * 0.5 - game.player.y;
    offsetX -= Floor(offsetX / spacing) * spacing;
    offsetY -= Floor(offsetY / spacing) * spacing;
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

U0 DrawEnemySprite(F64 x, F64 y, I64 kind, I64 slowed, I64 elite, I64 eliteVariant) {
    U8 bodyR = 205;
    U8 bodyG = 65;
    U8 bodyB = 82;
    if (slowed != 0) {
        bodyR = 83;
        bodyG = 177;
        bodyB = 246;
    } else if (kind == 1) {
        bodyR = 235;
        bodyG = 112;
        bodyB = 54;
    } else if (kind == 2) {
        bodyR = 112;
        bodyG = 139;
        bodyB = 91;
    } else if (kind == 3) {
        bodyR = 104;
        bodyG = 190;
        bodyB = 211;
    }
    if (kind == 2) {
        DrawRing(x, y + 2.0, 19.0, bodyR, bodyG, bodyB);
        PlatformRect(x - 17.0, y - 15.0, 34.0, 31.0, 17, 23, 24, 255);
        PlatformRect(x - 14.0, y - 12.0, 28.0, 25.0, bodyR, bodyG, bodyB, 255);
        PlatformRect(x - 11.0, y - 5.0, 22.0, 13.0, 42, 47, 39, 255);
        PlatformRect(x - 12.0, y - 19.0, 7.0, 8.0, 180, 194, 150, 255);
        PlatformRect(x + 5.0, y - 19.0, 7.0, 8.0, 180, 194, 150, 255);
        PlatformRect(x - 10.0, y + 1.0, 5.0, 4.0, 255, 213, 126, 255);
        PlatformRect(x + 5.0, y + 1.0, 5.0, 4.0, 255, 213, 126, 255);
    } else if (kind == 1) {
        DrawTriangleOutline(x - 9.0, y - 7.0, x - 21.0, y - 21.0, x - 3.0, y - 15.0,
                            bodyR, bodyG, bodyB);
        DrawTriangleOutline(x + 9.0, y - 7.0, x + 21.0, y - 21.0, x + 3.0, y - 15.0,
                            bodyR, bodyG, bodyB);
        PlatformRect(x - 11.0, y - 13.0, 22.0, 25.0, 30, 18, 23, 255);
        PlatformRect(x - 8.0, y - 10.0, 16.0, 19.0, bodyR, bodyG, bodyB, 255);
        PlatformRect(x - 8.0, y - 3.0, 5.0, 4.0, 255, 224, 145, 255);
        PlatformRect(x + 3.0, y - 3.0, 5.0, 4.0, 255, 224, 145, 255);
        DrawRing(x, y, 17.0, bodyR, bodyG, bodyB);
    } else if (kind == 3) {
        DrawRing(x, y, 18.0, bodyR, bodyG, bodyB);
        PlatformRect(x - 10.0, y - 14.0, 20.0, 28.0, 22, 31, 43, 225);
        PlatformRect(x - 7.0, y - 10.0, 14.0, 20.0, bodyR, bodyG, bodyB, 220);
        PlatformLine(x - 16.0, y, x - 8.0, y - 5.0, 174, 235, 255, 255);
        PlatformLine(x + 16.0, y, x + 8.0, y - 5.0, 174, 235, 255, 255);
        PlatformRect(x - 7.0, y - 4.0, 4.0, 3.0, 225, 255, 255, 255);
        PlatformRect(x + 3.0, y - 4.0, 4.0, 3.0, 225, 255, 255, 255);
    } else {
        PlatformRect(x - 12.0, y - 12.0, 24.0, 24.0, 35, 18, 26, 255);
        PlatformRect(x - 9.0, y - 9.0, 18.0, 18.0, bodyR, bodyG, bodyB, 255);
        PlatformRect(x - 6.0, y - 4.0, 4.0, 4.0, 255, 214, 125, 255);
        PlatformRect(x + 2.0, y - 4.0, 4.0, 4.0, 255, 214, 125, 255);
        DrawTriangleOutline(x - 7.0, y - 8.0, x - 14.0, y - 18.0, x - 2.0, y - 12.0,
                            bodyR, bodyG, bodyB);
        DrawTriangleOutline(x + 7.0, y - 8.0, x + 14.0, y - 18.0, x + 2.0, y - 12.0,
                            bodyR, bodyG, bodyB);
    }
    if (kind == 1 && slowed == 0) DrawRing(x, y, 22.0, 255, 151, 74);
    if (elite != 0) {
        if (eliteVariant == 0) {
            DrawRing(x, y, 29.0, 255, 196, 92);
            DrawTriangleOutline(x - 10.0, y - 18.0, x - 3.0, y - 31.0,
                                x + 1.0, y - 17.0, 255, 219, 133);
            DrawTriangleOutline(x + 10.0, y - 18.0, x + 3.0, y - 31.0,
                                x - 1.0, y - 17.0, 255, 219, 133);
        } else if (eliteVariant == 1) {
            DrawRing(x, y, 27.0, 255, 101, 112);
            PlatformLine(x - 23.0, y - 20.0, x - 8.0, y - 8.0, 255, 146, 145, 255);
            PlatformLine(x + 23.0, y - 20.0, x + 8.0, y - 8.0, 255, 146, 145, 255);
        } else {
            DrawRing(x, y, 31.0, 174, 126, 255);
            DrawRing(x, y, 24.0, 218, 191, 255);
            PlatformLine(x - 26.0, y, x + 26.0, y, 218, 191, 255, 255);
        }
    }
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
    if (boss.pulseLife > 0.0) DrawRing(x, y, boss.pulseRadius, 255, 98, 118);
    PlatformRect(x - 27.0, y - 25.0, 54.0, 50.0, 2, 3, 7, 255);
    if (boss.type == 0) {
        PlatformRect(x - 25.0, y - 20.0, 50.0, 43.0, 67, 54, 52, 255);
        PlatformRect(x - 19.0, y - 15.0, 38.0, 33.0, cr, cg, cb, 255);
        PlatformRect(x - 29.0, y - 7.0, 9.0, 22.0, 110, 91, 77, 255);
        PlatformRect(x + 20.0, y - 7.0, 9.0, 22.0, 110, 91, 77, 255);
        DrawTriangleOutline(x - 16.0, y - 18.0, x - 25.0, y - 39.0, x - 5.0, y - 24.0, 224, 174, 112);
        DrawTriangleOutline(x + 16.0, y - 18.0, x + 25.0, y - 39.0, x + 5.0, y - 24.0, 224, 174, 112);
    } else if (boss.type == 1) {
        DrawRing(x, y, 34.0, 192, 112, 244);
        PlatformRect(x - 17.0, y - 27.0, 34.0, 54.0, 45, 25, 68, 245);
        PlatformRect(x - 12.0, y - 22.0, 24.0, 44.0, cr, cg, cb, 255);
        PlatformLine(x - 20.0, y - 9.0, x - 34.0, y + 8.0, 194, 126, 244, 255);
        PlatformLine(x + 20.0, y - 9.0, x + 34.0, y + 8.0, 194, 126, 244, 255);
    } else {
        PlatformRect(x - 26.0, y - 23.0, 52.0, 46.0, 67, 54, 31, 255);
        PlatformRect(x - 21.0, y - 19.0, 42.0, 38.0, cr, cg, cb, 255);
        PlatformRect(x - 31.0, y - 12.0, 10.0, 25.0, 155, 110, 43, 255);
        PlatformRect(x + 21.0, y - 12.0, 10.0, 25.0, 155, 110, 43, 255);
        PlatformLine(x - 17.0, y + 17.0, x + 17.0, y + 17.0, 255, 211, 115, 255);
    }
    PlatformRect(x - 14.0, y - 12.0, 28.0, 24.0, 38, 23, 34, 255);
    DrawTriangleOutline(x - 17.0, y - 14.0, x - 27.0, y - 34.0, x - 5.0, y - 22.0, 2, 3, 7);
    DrawTriangleOutline(x + 17.0, y - 14.0, x + 27.0, y - 34.0, x + 5.0, y - 22.0, 2, 3, 7);
    PlatformRect(x - 13.0, y - 5.0, 8.0, 5.0, 255, 217, 120, 255);
    PlatformRect(x + 5.0, y - 5.0, 8.0, 5.0, 255, 217, 120, 255);
    PlatformRect(x - 5.0, y + 7.0, 10.0, 6.0, 5, 5, 9, 255);
    if (boss.enraged != 0) DrawRing(x, y, 47.0, 255, 35, 66);
}

U0 DrawChest(F64 centerX, F64 centerY, F64 worldX, F64 worldY) {
    F64 x = centerX + worldX - game.player.x;
    F64 y = centerY + worldY - game.player.y;
    if (x < -24.0 || x > game.screenW + 24.0 || y < -24.0 || y > game.screenH + 24.0) return;
    DrawRing(x, y, 19.0, 255, 196, 78);
    PlatformRect(x - 14.0, y - 7.0, 28.0, 18.0, 89, 47, 22, 255);
    PlatformRect(x - 15.0, y - 12.0, 30.0, 9.0, 232, 172, 65, 255);
    PlatformRect(x - 3.0, y - 8.0, 6.0, 17.0, 255, 224, 139, 255);
    PlatformRect(x - 2.0, y - 4.0, 4.0, 5.0, 75, 49, 25, 255);
}

U0 DrawMerchant(F64 centerX, F64 centerY) {
    if (merchant.alive == 0) return;
    F64 x = centerX + merchant.x - game.player.x;
    F64 y = centerY + merchant.y - game.player.y;
    if (x < -36.0 || x > game.screenW + 36.0 || y < -42.0 || y > game.screenH + 42.0) return;
    DrawRing(x, y + 4.0, 25.0, 215, 178, 101);
    PlatformRect(x - 14.0, y - 11.0, 28.0, 34.0, 32, 74, 67, 255);
    PlatformRect(x - 18.0, y - 20.0, 36.0, 13.0, 91, 59, 35, 255);
    PlatformRect(x - 11.0, y - 29.0, 22.0, 18.0, 185, 139, 101, 255);
    PlatformRect(x - 7.0, y - 23.0, 4.0, 3.0, 18, 20, 27, 255);
    PlatformRect(x + 3.0, y - 23.0, 4.0, 3.0, 18, 20, 27, 255);
    PlatformLine(x - 8.0, y + 4.0, x + 8.0, y + 4.0, 20, 33, 34, 255);
}

U0 DrawWeaponEffects(F64 centerX, F64 centerY) {
    if (passives[0].level > 0) {
        F64 shieldRadius = 31.0 + (F64)passives[0].level * 3.0;
        DrawRing(centerX, centerY, shieldRadius, 100, 190, 255);
    }
    if (passives[2].level > 0) {
        F64 magnetRadius = 30.0 + (F64)passives[2].level * 24.0;
        DrawRing(centerX, centerY, magnetRadius, 72, 126, 168);
    }
    if (game.shieldFlashWait > 0.0) {
        DrawRing(centerX, centerY, 42.0, 170, 226, 255);
    }
    if (weapons[1].level > 0) {
        F64 orbitRadius = 47.0 + (F64)weapons[1].level * 10.0;
        DrawRing(centerX, centerY, orbitRadius, 185, 215, 245);
        I64 blade = 0;
        while (blade < 4 + weapons[1].level) {
            F64 angle = game.elapsed * 3.2 + (F64)blade * 6.28318530718 / (4.0 + (F64)weapons[1].level);
            DrawDiamond(centerX + Cos(angle) * orbitRadius, centerY + Sin(angle) * orbitRadius, 7.0, 220, 235, 255);
            blade++;
        }
    }
    if (game.arcFlashWait > 0.0) {
        F64 arcRadius = 128.0 + (F64)weapons[2].level * 15.0;
        DrawRing(centerX, centerY, arcRadius, 90, 190, 255);
    }
    if (game.flameFlashWait > 0.0) {
        F64 flameRadius = 86.0 + (F64)weapons[4].level * 13.0;
        DrawRing(centerX, centerY, flameRadius, 255, 124, 65);
    }
    if (game.frostFlashWait > 0.0) {
        F64 frostRadius = 88.0 + (F64)weapons[5].level * 14.0;
        DrawRing(centerX, centerY, frostRadius, 122, 218, 255);
        DrawRing(centerX, centerY, frostRadius * 0.66, 188, 244, 255);
    }
    if (game.meteorFlashWait > 0.0) {
        F64 x = centerX + game.meteorX - game.player.x;
        F64 y = centerY + game.meteorY - game.player.y;
        F64 meteorRadius = 78.0 + (F64)weapons[6].level * 13.0;
        DrawRing(x, y, meteorRadius, 255, 130, 69);
        DrawRing(x, y, meteorRadius * 0.58, 255, 205, 112);
        DrawDiamond(x, y, 17.0, 255, 225, 150);
    }
    if (game.chainFlashWait > 0.0 && chainPointCount > 1) {
        I64 link = 1;
        while (link < chainPointCount) {
            F64 x1 = centerX + chainPoints[link - 1].x - game.player.x;
            F64 y1 = centerY + chainPoints[link - 1].y - game.player.y;
            F64 x2 = centerX + chainPoints[link].x - game.player.x;
            F64 y2 = centerY + chainPoints[link].y - game.player.y;
            PlatformLine(x1, y1, x2, y2, 77, 190, 255, 255);
            PlatformLine(x1, y1, x2, y2, 208, 244, 255, 255);
            DrawRing(x2, y2, 8.0, 112, 206, 255);
            link++;
        }
    }
}

U0 DrawWorld() {
    F64 centerX = game.screenW * 0.5;
    F64 centerY = game.screenH * 0.5;
    I64 i = 0;
    while (i < 96) {
        if (crystals[i].alive != 0) {
            F64 crystalScreenX = centerX + crystals[i].x - game.player.x;
            F64 crystalScreenY = centerY + crystals[i].y - game.player.y;
            if (crystalScreenX > -20.0 && crystalScreenX < game.screenW + 20.0 && crystalScreenY > -20.0 && crystalScreenY < game.screenH + 20.0) {
                DrawDiamond(crystalScreenX, crystalScreenY, 8.0, 80, 245, 132);
            }
        }
        i++;
    }
    i = 0;
    while (i < 8) {
        if (chests[i].alive != 0) DrawChest(centerX, centerY, chests[i].x, chests[i].y);
        i++;
    }

    i = 0;
    while (i < 96) {
        if (enemies[i].alive != 0) {
            F64 enemyScreenX = centerX + enemies[i].x - game.player.x;
            F64 enemyScreenY = centerY + enemies[i].y - game.player.y;
            if (enemyScreenX > -30.0 && enemyScreenX < game.screenW + 30.0 && enemyScreenY > -30.0 && enemyScreenY < game.screenH + 30.0) {
                DrawEnemySprite(enemyScreenX, enemyScreenY, enemies[i].kind,
                                enemies[i].slowWait > 0.0, enemies[i].elite,
                                enemies[i].eliteVariant);
            }
        }
        i++;
    }
    DrawMerchant(centerX, centerY);
    DrawBoss(centerX, centerY);
    if (game.eliteFlashWait > 0.0) {
        F64 pulseRadius = 24.0 + (0.48 - game.eliteFlashWait) * 205.0;
        DrawRing(centerX + game.eliteFlashX - game.player.x,
                 centerY + game.eliteFlashY - game.player.y,
                 pulseRadius, 190, 112, 255);
    }

    i = 0;
    while (i < 96) {
        if (sparks[i].alive != 0) {
            F64 sparkScreenX = centerX + sparks[i].x - game.player.x;
            F64 sparkScreenY = centerY + sparks[i].y - game.player.y;
            if (sparks[i].weaponType == 3) PlatformRect(sparkScreenX - 3.0, sparkScreenY - 3.0, 6.0, 6.0, 255, 178, 86, 255);
            else if (sparks[i].weaponType == 8) {
                DrawRing(sparkScreenX, sparkScreenY, 9.0, 184, 104, 255);
                PlatformLine(sparkScreenX - 8.0, sparkScreenY, sparkScreenX + 8.0, sparkScreenY, 235, 210, 255, 255);
                PlatformRect(sparkScreenX - 3.0, sparkScreenY - 3.0, 6.0, 6.0, 255, 255, 255, 255);
            } else PlatformRect(sparkScreenX - 4.0, sparkScreenY - 4.0, 8.0, 8.0, 112, 218, 255, 255);
        }
        i++;
    }
    DrawWeaponEffects(centerX, centerY);
    DrawJackPlayer(centerX, centerY);
}

U0 DrawPassiveStrip() {
    F64 y = game.screenH - 80.0;
    F64 gap = 3.0;
    F64 width = (game.screenW - 6.0 * gap) / 5.0;
    I64 i = 0;
    while (i < 5) {
        if (passives[i].level > 0) {
            F64 x = gap + (F64)i * (width + gap);
            PlatformRect(x, y, width, 18.0, 24, 42, 58, 220);
            if (i == 0) DrawText("SHLD", x + 4.0, y + 4.0, 1.35, 137, 209, 255);
            else if (i == 1) DrawText("SWFT", x + 4.0, y + 4.0, 1.35, 160, 245, 190);
            else if (i == 2) DrawText("MAG", x + 4.0, y + 4.0, 1.35, 120, 205, 255);
            else if (i == 3) DrawText("REGEN", x + 4.0, y + 4.0, 1.35, 171, 245, 174);
            else DrawText("FORT", x + 4.0, y + 4.0, 1.35, 255, 215, 133);
            DrawInt(passives[i].level, x + width - 12.0, y + 4.0, 1.35, 255, 255, 255);
        }
        i++;
    }
}

U0 DrawWeaponStrip() {
    F64 y = game.screenH - 54.0;
    F64 gap = 3.0;
    F64 width = (game.screenW - 10.0 * gap) / 9.0;
    I64 i = 0;
    while (i < 9) {
        if (weapons[i].level > 0) {
            F64 x = gap + (F64)i * (width + gap);
            PlatformRect(x, y, width, 22.0, 24, 34, 48, 230);
            if (i == 0) DrawText("BOLT", x + 4.0, y + 5.0, 1.25, 130, 222, 255);
            else if (i == 1) DrawText("ORB", x + 4.0, y + 5.0, 1.25, 204, 225, 255);
            else if (i == 2) DrawText("ARC", x + 4.0, y + 5.0, 1.25, 120, 205, 255);
            else if (i == 3) DrawText("SHARD", x + 4.0, y + 5.0, 1.15, 255, 190, 104);
            else if (i == 4) DrawText("FLAME", x + 4.0, y + 5.0, 1.15, 255, 143, 89);
            else if (i == 5) DrawText("FROST", x + 4.0, y + 5.0, 1.15, 135, 220, 255);
            else if (i == 6) DrawText("MET", x + 4.0, y + 5.0, 1.0, 255, 165, 95);
            else if (i == 7) DrawText("ZAP", x + 4.0, y + 5.0, 1.0, 154, 197, 255);
            else DrawText("VOID", x + 3.0, y + 5.0, 0.95, 205, 164, 255);
            DrawInt(weapons[i].level, x + width - 13.0, y + 5.0, 1.5, 255, 255, 255);
            if (weapons[i].evolved != 0) {
                DrawRing(x + width - 25.0, y + 11.0, 5.0, 255, 220, 132);
            }
        }
        i++;
    }
}

U0 DrawRunDirector() {
    F64 panelX = game.screenW - 156.0;
    F64 panelY = game.screenH - 119.0;
    F64 progress = 0.0;
    I64 contractProgressValue = game.contractProgress;
    I64 contractTargetValue = game.contractTarget;
    if (game.contractTarget > 0.0) {
        progress = Clamp(game.contractProgress / game.contractTarget, 0.0, 1.0);
    }
    PlatformRect(panelX, panelY, 140.0, 48.0, 12, 17, 29, 215);
    PlatformRect(panelX, panelY, 140.0, 2.0, 82, 168, 218, 245);
    DrawText("ORDER", panelX + 7.0, panelY + 6.0, 1.5, 130, 194, 235);
    DrawText("TIER", panelX + 78.0, panelY + 6.0, 1.5, 155, 175, 205);
    DrawInt(game.pressureTier, panelX + 116.0, panelY + 6.0, 1.5, 255, 224, 154);
    if (game.contractType == 1) DrawText("CLEAR", panelX + 7.0, panelY + 20.0, 1.6, 246, 231, 193);
    else if (game.contractType == 2) DrawText("ELITES", panelX + 7.0, panelY + 20.0, 1.6, 255, 171, 126);
    else if (game.contractType == 3) DrawText("GATHER", panelX + 7.0, panelY + 20.0, 1.6, 148, 246, 178);
    else if (game.contractType == 4) DrawText("SURVIVE", panelX + 7.0, panelY + 20.0, 1.6, 153, 209, 255);
    else if (game.contractType == 5) DrawText("BOSS", panelX + 7.0, panelY + 20.0, 1.6, 255, 130, 145);
    else DrawText("TREASURE", panelX + 7.0, panelY + 20.0, 1.6, 255, 213, 133);
    DrawInt(contractProgressValue, panelX + 80.0, panelY + 21.0, 1.5, 245, 245, 250);
    DrawText("/", panelX + 99.0, panelY + 21.0, 1.5, 130, 145, 166);
    DrawInt(contractTargetValue, panelX + 108.0, panelY + 21.0, 1.5, 245, 245, 250);
    PlatformRect(panelX + 7.0, panelY + 36.0, 126.0, 5.0, 40, 49, 65, 255);
    PlatformRect(panelX + 7.0, panelY + 36.0, 126.0 * progress, 5.0, 82, 193, 237, 255);
    if (game.comboCount >= 3 && game.comboWait > 0.0) {
        DrawText("COMBO", panelX - 66.0, panelY + 5.0, 1.6, 255, 190, 103);
        DrawInt(game.comboCount, panelX - 66.0, panelY + 20.0, 2.0, 255, 238, 190);
    }
    if (game.waveBannerWait > 0.0) {
        DrawText("THREAT RISING", game.screenW * 0.5 - 51.0,
                 game.screenH * 0.31, 1.8, 255, 157, 127);
        DrawInt(game.pressureTier, game.screenW * 0.5 + 55.0,
                game.screenH * 0.31, 1.8, 255, 220, 158);
    }
    if (game.achievementBannerWait > 0.0) {
        F64 bannerY = game.screenH * 0.40;
        PlatformRect(game.screenW * 0.5 - 105.0, bannerY, 210.0, 34.0, 15, 18, 31, 235);
        DrawText("ACHIEVEMENT", game.screenW * 0.5 - 49.0, bannerY + 4.0,
                 1.6, 255, 216, 132);
        if (game.achievementBannerId == 1) DrawText("FIRST BLOOD", game.screenW * 0.5 - 44.0, bannerY + 19.0, 1.4, 255, 239, 204);
        else if (game.achievementBannerId == 2) DrawText("PACK BREAKER", game.screenW * 0.5 - 48.0, bannerY + 19.0, 1.4, 255, 167, 150);
        else if (game.achievementBannerId == 3) DrawText("ELITE HUNTER", game.screenW * 0.5 - 44.0, bannerY + 19.0, 1.4, 219, 180, 255);
        else if (game.achievementBannerId == 4) DrawText("BOSS SLAYER", game.screenW * 0.5 - 41.0, bannerY + 19.0, 1.4, 255, 130, 145);
        else if (game.achievementBannerId == 5) DrawText("COMBO MASTER", game.screenW * 0.5 - 49.0, bannerY + 19.0, 1.4, 255, 212, 126);
        else if (game.achievementBannerId == 6) DrawText("SCAVENGER", game.screenW * 0.5 - 38.0, bannerY + 19.0, 1.4, 153, 230, 177);
        else if (game.achievementBannerId == 7) DrawText("SURVIVOR", game.screenW * 0.5 - 33.0, bannerY + 19.0, 1.4, 150, 207, 255);
        else if (game.achievementBannerId == 8) DrawText("VETERAN", game.screenW * 0.5 - 30.0, bannerY + 19.0, 1.4, 255, 220, 142);
        else DrawText("TRANSCENDENT", game.screenW * 0.5 - 47.0, bannerY + 19.0, 1.4, 228, 190, 255);
    }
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
    DrawText("COIN", margin, margin + 35.0, 1.8, 255, 205, 105);
    DrawInt(game.coins, margin + 38.0, margin + 35.0, 1.8, 255, 230, 165);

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
        if (boss.type == 0) DrawText("SCRAP TITAN", margin, margin + 62.0, 2.0, 255, 132, 139);
        else if (boss.type == 1) DrawText("ASH STALKER", margin, margin + 62.0, 2.0, 207, 151, 255);
        else DrawText("IRON WARDEN", margin, margin + 62.0, 2.0, 255, 196, 104);
        F64 bossRatio = Clamp(boss.hp / boss.maxHp, 0.0, 1.0);
        F64 bossBarWidth = game.screenW - margin * 2.0;
        PlatformRect(margin, margin + 79.0, bossBarWidth, 9.0, 45, 29, 39, 255);
        PlatformRect(margin, margin + 79.0, bossBarWidth * bossRatio, 9.0, 210, 55, 79, 255);
        if (boss.enraged != 0) DrawText("ENRAGED", game.screenW - 92.0, margin + 61.0, 1.8, 255, 80, 96);
    } else {
        F64 bossWait = game.bossNextTime - game.elapsed;
        if (bossWait > 0.0 && bossWait <= 3.5) {
            DrawText("BOSS INCOMING", game.screenW * 0.5 - 54.0, margin + 42.0, 2.0, 255, 112, 126);
        }
    }

    if (merchant.alive != 0 &&
        DistanceSquared(game.player.x, game.player.y, merchant.x, merchant.y) < 190.0 * 190.0) {
        PlatformRect(game.screenW - 112.0, margin + 34.0, 96.0, 28.0, 100, 74, 38, 245);
        DrawText("SHOP", game.screenW - 88.0, margin + 42.0, 2.0, 255, 229, 166);
    }

    if (game.bossBannerWait > 0.0 && game.bossBannerState != 0) {
        F64 bossBannerY = game.screenH * 0.19;
        PlatformRect(game.screenW * 0.5 - 112.0, bossBannerY - 8.0, 224.0, 31.0, 9, 11, 19, 225);
        if (game.bossBannerState == 1) DrawText("BOSS INCOMING", game.screenW * 0.5 - 54.0, bossBannerY, 2.0, 255, 112, 126);
        else if (game.bossBannerState == 2) DrawText("BOSS DEFEATED", game.screenW * 0.5 - 54.0, bossBannerY, 2.0, 145, 255, 177);
        else if (game.bossBannerState == 3) DrawText("BOSS ENRAGED", game.screenW * 0.5 - 52.0, bossBannerY, 2.0, 255, 76, 93);
    }

    if (game.chestBannerWait > 0.0) {
        F64 chestBannerY = game.screenH * 0.28;
        PlatformRect(game.screenW * 0.5 - 108.0, chestBannerY - 8.0, 216.0, 42.0, 15, 13, 20, 230);
        if (game.chestBannerState >= 101 && game.chestBannerState <= 108) {
            DrawText("WEAPON EVOLVED", game.screenW * 0.5 - 58.0, chestBannerY, 1.8, 226, 190, 255);
            if (game.chestBannerState == 101) DrawText("AEGIS ORBIT", game.screenW * 0.5 - 42.0, chestBannerY + 20.0, 1.6, 205, 226, 255);
            else if (game.chestBannerState == 102) DrawText("NOVA ARC", game.screenW * 0.5 - 34.0, chestBannerY + 20.0, 1.6, 128, 207, 255);
            else if (game.chestBannerState == 103) DrawText("PRISM TEMPEST", game.screenW * 0.5 - 48.0, chestBannerY + 20.0, 1.6, 255, 197, 115);
            else if (game.chestBannerState == 104) DrawText("HELLFIRE CROWN", game.screenW * 0.5 - 53.0, chestBannerY + 20.0, 1.6, 255, 145, 91);
            else if (game.chestBannerState == 105) DrawText("ABSOLUTE ZERO", game.screenW * 0.5 - 48.0, chestBannerY + 20.0, 1.6, 135, 220, 255);
            else if (game.chestBannerState == 106) DrawText("ASTRAL CATACLYSM", game.screenW * 0.5 - 57.0, chestBannerY + 20.0, 1.4, 255, 165, 95);
            else if (game.chestBannerState == 107) DrawText("STORM CONDUCTOR", game.screenW * 0.5 - 54.0, chestBannerY + 20.0, 1.4, 154, 197, 255);
            else DrawText("SINGULARITY", game.screenW * 0.5 - 42.0, chestBannerY + 20.0, 1.6, 205, 164, 255);
        } else if (game.chestBannerState == 200) {
            DrawText("ARSENAL COMPLETE", game.screenW * 0.5 - 61.0, chestBannerY, 1.8, 255, 220, 145);
            DrawText("HEAL + COINS", game.screenW * 0.5 - 42.0, chestBannerY + 20.0, 1.6, 147, 245, 172);
        } else {
            DrawText("CHEST OPENED", game.screenW * 0.5 - 52.0, chestBannerY, 1.8, 255, 216, 130);
            if (game.chestBannerState == 1) DrawText("ORBIT BLADES", game.screenW * 0.5 - 48.0, chestBannerY + 20.0, 1.6, 206, 229, 255);
            else if (game.chestBannerState == 2) DrawText("ARC PULSE", game.screenW * 0.5 - 34.0, chestBannerY + 20.0, 1.6, 120, 205, 255);
            else if (game.chestBannerState == 3) DrawText("SHARD BURST", game.screenW * 0.5 - 46.0, chestBannerY + 20.0, 1.6, 255, 190, 104);
            else if (game.chestBannerState == 4) DrawText("FLAME RING", game.screenW * 0.5 - 41.0, chestBannerY + 20.0, 1.6, 255, 143, 89);
            else if (game.chestBannerState == 5) DrawText("FROST NOVA", game.screenW * 0.5 - 41.0, chestBannerY + 20.0, 1.6, 135, 220, 255);
            else if (game.chestBannerState == 6) DrawText("METEOR", game.screenW * 0.5 - 32.0, chestBannerY + 20.0, 1.6, 255, 165, 95);
            else if (game.chestBannerState == 7) DrawText("THUNDER CHAIN", game.screenW * 0.5 - 50.0, chestBannerY + 20.0, 1.6, 154, 197, 255);
            else DrawText("VOID LANCE", game.screenW * 0.5 - 38.0, chestBannerY + 20.0, 1.6, 205, 164, 255);
        }
    }

    F64 xpRatio = Clamp(game.xp / game.xpNeed, 0.0, 1.0);
    F64 xpY = game.screenH - 24.0;
    PlatformRect(0.0, xpY, game.screenW, 12.0, 36, 46, 61, 255);
    PlatformRect(0.0, xpY, game.screenW * xpRatio, 12.0, 74, 220, 126, 255);
    DrawText("XP", margin, xpY - 16.0, 2.0, 160, 235, 181);
    DrawInt(game.kills, game.screenW - 54.0, xpY - 16.0, 2.0, 190, 203, 222);
    DrawPassiveStrip();
    DrawWeaponStrip();
    DrawRunDirector();

    if (game.joyActive != 0) {
        F64 knobX = game.joyBaseX + game.joyX * 48.0;
        F64 knobY = game.joyBaseY + game.joyY * 48.0;
        DrawRing(game.joyBaseX, game.joyBaseY, 52.0, 120, 155, 190);
        DrawRing(knobX, knobY, 22.0, 178, 210, 245);
        PlatformRect(knobX - 5.0, knobY - 5.0, 10.0, 10.0, 158, 207, 255, 230);
    }
}

U0 DrawShop() {
    PlatformRect(0.0, 0.0, game.screenW, game.screenH, 4, 7, 13, 238);
    DrawText("TRADER", game.screenW * 0.5 - 42.0, game.screenH * 0.20, 3.6, 255, 224, 166);
    DrawText("COINS", game.screenW * 0.5 - 38.0, game.screenH * 0.28, 2.0, 174, 190, 210);
    DrawInt(game.coins, game.screenW * 0.5 + 22.0, game.screenH * 0.28, 2.0, 255, 230, 165);
    DrawText("CLOSE", game.screenW - 60.0, 18.0, 1.6, 210, 220, 235);
    F64 gap = 8.0;
    F64 cardY = game.screenH * 0.40;
    F64 cardH = game.screenH * 0.39;
    F64 cardW = (game.screenW - 4.0 * gap) / 3.0;
    I64 i = 0;
    while (i < 3) {
        F64 x = gap + (F64)i * (cardW + gap);
        I64 item = game.shopOffer0;
        I64 price = game.shopPrice0;
        if (i == 1) {
            item = game.shopOffer1;
            price = game.shopPrice1;
        } else if (i == 2) {
            item = game.shopOffer2;
            price = game.shopPrice2;
        }
        PlatformRect(x, cardY, cardW, cardH, 26, 37, 53, 255);
        PlatformRect(x, cardY, cardW, 5.0, 214, 168, 91, 255);
        if (item == 1) {
            DrawText("ORBIT", x + 7.0, cardY + 25.0, 1.8, 205, 226, 255);
            DrawText("BLADES", x + 7.0, cardY + 45.0, 1.8, 205, 226, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[1].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 2) {
            DrawText("ARC", x + 7.0, cardY + 25.0, 1.8, 128, 207, 255);
            DrawText("PULSE", x + 7.0, cardY + 45.0, 1.8, 128, 207, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[2].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 3) {
            DrawText("SHARD", x + 7.0, cardY + 25.0, 1.8, 255, 197, 115);
            DrawText("BURST", x + 7.0, cardY + 45.0, 1.8, 255, 197, 115);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[3].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 4) {
            DrawText("FLAME", x + 7.0, cardY + 25.0, 1.8, 255, 145, 91);
            DrawText("RING", x + 7.0, cardY + 45.0, 1.8, 255, 145, 91);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[4].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 5) {
            DrawText("FROST", x + 7.0, cardY + 25.0, 1.8, 135, 220, 255);
            DrawText("NOVA", x + 7.0, cardY + 45.0, 1.8, 135, 220, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[5].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 6) {
            DrawText("METEOR", x + 7.0, cardY + 25.0, 1.8, 255, 165, 95);
            DrawText("STRIKE", x + 7.0, cardY + 45.0, 1.8, 255, 165, 95);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[6].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 7) {
            DrawText("THUNDER", x + 7.0, cardY + 25.0, 1.8, 154, 197, 255);
            DrawText("CHAIN", x + 7.0, cardY + 45.0, 1.8, 154, 197, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(weapons[7].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 8) {
            DrawText("HEAL", x + 7.0, cardY + 32.0, 1.8, 147, 245, 172);
            DrawText("35 HP", x + 7.0, cardY + 55.0, 1.8, 147, 245, 172);
        } else if (item == 9) {
            DrawText("SHIELD", x + 7.0, cardY + 25.0, 1.7, 137, 209, 255);
            DrawText("GUARD", x + 7.0, cardY + 45.0, 1.7, 137, 209, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(passives[0].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 10) {
            DrawText("SWIFT", x + 7.0, cardY + 25.0, 1.7, 160, 245, 190);
            DrawText("STEP", x + 7.0, cardY + 45.0, 1.7, 160, 245, 190);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(passives[1].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 11) {
            DrawText("XP", x + 7.0, cardY + 25.0, 1.7, 120, 205, 255);
            DrawText("MAGNET", x + 7.0, cardY + 45.0, 1.7, 120, 205, 255);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(passives[2].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 12) {
            DrawText("VITAL", x + 7.0, cardY + 25.0, 1.7, 171, 245, 174);
            DrawText("BLOOM", x + 7.0, cardY + 45.0, 1.7, 171, 245, 174);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(passives[3].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else if (item == 13) {
            DrawText("FORTUNE", x + 7.0, cardY + 25.0, 1.7, 255, 215, 133);
            DrawText("CHARM", x + 7.0, cardY + 45.0, 1.7, 255, 215, 133);
            DrawText("LV", x + 7.0, cardY + 73.0, 1.5, 168, 186, 210);
            DrawInt(passives[4].level, x + 29.0, cardY + 73.0, 1.5, 255, 255, 255);
        } else {
            DrawText("UPGRADE", x + 7.0, cardY + 32.0, 1.8, 147, 245, 172);
        }
        DrawText("COST", x + 7.0, cardY + cardH - 48.0, 1.4, 172, 190, 213);
        DrawInt(price, x + 7.0, cardY + cardH - 27.0, 2.0, 255, 229, 164);
        i++;
    }
    DrawText("TAP AN OFFER", game.screenW * 0.5 - 55.0, cardY + cardH + 22.0, 1.8, 190, 205, 225);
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
    F64 centerX = game.screenW * 0.5;
    PlatformRect(0.0, 0.0, game.screenW, game.screenH, 5, 8, 15, 235);
    DrawText("GAME OVER", centerX - 78.0, game.screenH * 0.22, 4.0, 255, 104, 116);
    DrawText("TIME", centerX - 31.0, game.screenH * 0.31, 2.0, 176, 194, 221);
    I64 seconds = (I64)game.elapsed;
    DrawInt(seconds, centerX - 10.0, game.screenH * 0.31 + 20.0, 2.6, 255, 255, 255);
    DrawText("SCORE", centerX - 62.0, game.screenH * 0.41, 1.8, 142, 170, 204);
    DrawInt(game.runScore, centerX + 2.0, game.screenH * 0.41, 1.8, 255, 228, 159);
    DrawText("ELITES", centerX - 62.0, game.screenH * 0.46, 1.8, 203, 157, 255);
    DrawInt(game.eliteKills, centerX + 2.0, game.screenH * 0.46, 1.8, 255, 255, 255);
    DrawText("BEST COMBO", centerX - 62.0, game.screenH * 0.51, 1.8, 255, 183, 111);
    DrawInt(game.bestCombo, centerX + 42.0, game.screenH * 0.51, 1.8, 255, 255, 255);
    DrawText("CONTRACTS", centerX - 62.0, game.screenH * 0.56, 1.8, 139, 211, 245);
    DrawInt(game.contractStage - 1, centerX + 42.0, game.screenH * 0.56, 1.8, 255, 255, 255);
    DrawText("RANK", centerX - 62.0, game.screenH * 0.61, 1.8, 176, 194, 221);
    if (game.runRank == 5) DrawText("S RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 255, 215, 125);
    else if (game.runRank == 4) DrawText("A RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 221, 180, 255);
    else if (game.runRank == 3) DrawText("B RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 155, 218, 255);
    else if (game.runRank == 2) DrawText("C RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 157, 235, 187);
    else if (game.runRank == 1) DrawText("D RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 218, 222, 233);
    else DrawText("E RANK", centerX + 8.0, game.screenH * 0.61, 1.8, 165, 174, 190);
    DrawText("RUN BONUS", centerX - 62.0, game.screenH * 0.68, 1.8, 255, 208, 123);
    DrawInt(game.runReward, centerX + 42.0, game.screenH * 0.68, 1.8, 255, 246, 208);
    DrawText("TAP TO RESTART", centerX - 78.0, game.screenH * 0.79, 2.2, 157, 207, 255);
}

U0 GameRender() {
    game.screenW = PlatformWidth();
    game.screenH = PlatformHeight();
    PlatformClear(9, 13, 22, 255);
    DrawGrid;
    DrawWorld;
    if (game.dead != 0) {
        DrawGameOver;
    } else if (game.shopOpen != 0) {
        DrawShop;
    } else if (game.levelUp != 0) {
        DrawLevelChoice;
    } else {
        DrawHud;
    }
    PlatformPresent();
}