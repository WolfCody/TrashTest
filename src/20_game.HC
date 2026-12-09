GameState game;
Enemy enemies[96];
Spark sparks[64];
Crystal crystals[96];
I64 randomSeed = 73129;

U0 SpawnEnemy(F64 directionX, F64 directionY, F64 distance) {
    I64 slot = 0;
    while (slot < 96 && enemies[slot].alive != 0) slot++;
    if (slot >= 96) return;
    F64 wave = game.elapsed / 75.0;
    enemies[slot].x = game.player.x + directionX * distance;
    enemies[slot].y = game.player.y + directionY * distance;
    enemies[slot].hp = 1.0 + wave;
    enemies[slot].speed = 46.0 + Random01(randomSeed++) * 24.0 + wave * 1.4;
    enemies[slot].alive = 1;
}

U0 SpawnCrystal(F64 x, F64 y) {
    I64 slot = 0;
    while (slot < 96 && crystals[slot].alive != 0) slot++;
    if (slot >= 96) return;
    crystals[slot].x = x;
    crystals[slot].y = y;
    crystals[slot].alive = 1;
}

U0 GameReset() {
    I64 i = 0;
    while (i < 96) {
        enemies[i].alive = 0;
        crystals[i].alive = 0;
        i++;
    }
    i = 0;
    while (i < 64) {
        sparks[i].alive = 0;
        i++;
    }
    game.player.x = 0.0;
    game.player.y = 0.0;
    game.hp = 100.0;
    game.maxHp = 100.0;
    game.xp = 0.0;
    game.xpNeed = 5.0;
    game.elapsed = 0.0;
    game.spawnWait = 0.65;
    game.attackWait = 0.25;
    game.hitWait = 0.0;
    game.moveSpeed = 230.0;
    game.attackPeriod = 1.2;
    game.level = 1;
    game.damage = 1;
    game.kills = 0;
    game.joyActive = 0;
    game.joyPointer = -1;
    game.joyX = 0.0;
    game.joyY = 0.0;
    game.levelUp = 0;
    game.dead = 0;
    game.screenW = PlatformWidth;
    game.screenH = PlatformHeight;
}

U0 GameInit() {
    "TRASH SURVIVORS - HOLYC";
    GameReset;
}

U0 ApplyUpgrade(I64 choice) {
    if (choice == 0) {
        game.damage += 1;
    } else if (choice == 1) {
        game.attackPeriod = Clamp(game.attackPeriod * 0.80, 0.32, 1.2);
    } else {
        game.moveSpeed += 32.0;
    }
    game.xp -= game.xpNeed;
    game.xpNeed += 3.0;
    game.levelUp = 0;
    if (game.xp >= game.xpNeed) {
        game.level += 1;
        game.levelUp = 1;
    }
}

U0 GameHandleInput(I64 kind, I64 pointer, F64 x, F64 y) {
    if (kind == 4) {
        game.screenW = x;
        game.screenH = y;
        return;
    }
    if (kind == 1) {
        if (game.dead != 0) {
            GameReset;
            return;
        }
        if (game.levelUp != 0) {
            I64 choice = 0;
            if (x >= game.screenW / 3.0) choice = 1;
            if (x >= game.screenW * 2.0 / 3.0) choice = 2;
            ApplyUpgrade(choice);
            return;
        }
        if (game.joyActive == 0) {
            game.joyActive = 1;
            game.joyPointer = pointer;
            game.joyBaseX = x;
            game.joyBaseY = y;
            game.joyX = 0.0;
            game.joyY = 0.0;
        }
    } else if (kind == 2 && game.joyActive != 0 && pointer == game.joyPointer) {
        F64 dx = x - game.joyBaseX;
        F64 dy = y - game.joyBaseY;
        F64 length = sqrt(dx * dx + dy * dy);
        if (length > 1.0) {
            game.joyX = dx / length;
            game.joyY = dy / length;
            if (length < 52.0) {
                game.joyX = dx / 52.0;
                game.joyY = dy / 52.0;
            }
        } else {
            game.joyX = 0.0;
            game.joyY = 0.0;
        }
    } else if (kind == 3 && game.joyActive != 0 && pointer == game.joyPointer) {
        game.joyActive = 0;
        game.joyX = 0.0;
        game.joyY = 0.0;
        game.joyPointer = -1;
    }
}

U0 GameUpdate(F64 delta) {
    if (game.dead != 0 || game.levelUp != 0) return;
    game.elapsed += delta;
    game.hitWait -= delta;
    game.spawnWait -= delta;
    game.attackWait -= delta;

    F64 moveLength = sqrt(game.joyX * game.joyX + game.joyY * game.joyY);
    if (moveLength > 0.01) {
        game.player.x += game.joyX * game.moveSpeed * delta;
        game.player.y += game.joyY * game.moveSpeed * delta;
    }

    if (game.spawnWait <= 0.0) {
        F64 angle = Random01(randomSeed++) * 6.28318530718;
        F64 distance = (game.screenW + game.screenH) * 0.34 + 100.0;
        SpawnEnemy(cos(angle), sin(angle), distance);
        game.spawnWait = Clamp(0.92 - game.elapsed * 0.0025, 0.24, 0.92);
    }

    I64 nearest = -1;
    F64 nearestDistance = 1.0e30;
    I64 i = 0;
    while (i < 96) {
        if (enemies[i].alive != 0) {
            F64 dx = game.player.x - enemies[i].x;
            F64 dy = game.player.y - enemies[i].y;
            F64 distance = sqrt(dx * dx + dy * dy);
            if (distance > 0.1) {
                enemies[i].x += dx / distance * enemies[i].speed * delta;
                enemies[i].y += dy / distance * enemies[i].speed * delta;
            }
            F64 squared = dx * dx + dy * dy;
            if (squared < nearestDistance) {
                nearestDistance = squared;
                nearest = i;
            }
            if (squared < 27.0 * 27.0 && game.hitWait <= 0.0) {
                game.hp -= 8.0;
                game.hitWait = 0.58;
            }
        }
        i++;
    }

    if (game.attackWait <= 0.0 && nearest >= 0) {
        I64 slot = 0;
        while (slot < 64 && sparks[slot].alive != 0) slot++;
        if (slot < 64) {
            F64 dx = enemies[nearest].x - game.player.x;
            F64 dy = enemies[nearest].y - game.player.y;
            F64 length = sqrt(dx * dx + dy * dy);
            if (length < 1.0) length = 1.0;
            sparks[slot].x = game.player.x;
            sparks[slot].y = game.player.y;
            sparks[slot].vx = dx / length * 560.0;
            sparks[slot].vy = dy / length * 560.0;
            sparks[slot].life = 1.6;
            sparks[slot].alive = 1;
        }
        game.attackWait = game.attackPeriod;
    }

    i = 0;
    while (i < 64) {
        if (sparks[i].alive != 0) {
            sparks[i].x += sparks[i].vx * delta;
            sparks[i].y += sparks[i].vy * delta;
            sparks[i].life -= delta;
            if (sparks[i].life <= 0.0) {
                sparks[i].alive = 0;
            } else {
                I64 j = 0;
                while (j < 96) {
                    if (enemies[j].alive != 0 &&
                        DistanceSquared(sparks[i].x, sparks[i].y, enemies[j].x, enemies[j].y) < 400.0) {
                        sparks[i].alive = 0;
                        enemies[j].hp -= (F64)game.damage;
                        if (enemies[j].hp <= 0.0) {
                            SpawnCrystal(enemies[j].x, enemies[j].y);
                            enemies[j].alive = 0;
                            game.kills += 1;
                        }
                        break;
                    }
                    j++;
                }
            }
        }
        i++;
    }

    i = 0;
    while (i < 96) {
        if (crystals[i].alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, crystals[i].x, crystals[i].y) < 900.0) {
            crystals[i].alive = 0;
            game.xp += 1.0;
            if (game.xp >= game.xpNeed) {
                game.level += 1;
                game.levelUp = 1;
                return;
            }
        }
        i++;
    }

    if (game.hp <= 0.0) {
        game.hp = 0.0;
        game.dead = 1;
        game.joyActive = 0;
    }
}
