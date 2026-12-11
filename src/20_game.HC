/* All composition decisions and event timing live in HolyC. SDL only mixes
 * the note events sent through PlatformAudioTone. The four-bar loop is an
 * original minor-key arcade cue (D minor / Bb / F / C). */

GameState game;
Enemy enemies[96];
BossState boss;
Spark sparks[96];
Crystal crystals[96];
Chest chests[8];
Merchant merchant;
WeaponState weapons[9];
PassiveState passives[5];
Vec2 chainPoints[9];
I64 chainPointCount;
I64 chainVisited[96];
I64 randomSeed = 73129;

U0 AwardCoins(I64 amount) {
    game.coins += amount + passives[4].level;
}

F64 PassiveMoveSpeed() {
    return game.moveSpeed + (F64)passives[1].level * 14.0;
}

F64 ExperiencePickupRadius() {
    return 30.0 + (F64)passives[2].level * 24.0;
}

U0 ApplyPlayerDamage(F64 amount) {
    F64 reduction = (F64)passives[0].level * 0.10;
    if (reduction > 0.50) reduction = 0.50;
    F64 actualDamage = amount * (1.0 - reduction);
    game.hp -= actualDamage;
    RunRegisterDamage(actualDamage);
    if (passives[0].level > 0) game.shieldFlashWait = 0.22;
}

U0 GrantPassive(I64 passiveId) {
    if (passiveId < 0 || passiveId >= 5) return;
    if (passives[passiveId].level < 5) passives[passiveId].level += 1;
    if (passiveId == 3) passives[passiveId].wait = 0.5;
}

U0 PlaySfx(I64 eventId) {
    if (game.audioEnabled == 0) return;
    if (eventId == 3) {
        PlatformAudioTone(38, 420, 44, 1);
        PlatformAudioTone(45, 480, 30, 0);
        PlatformAudioTone(50, 500, 24, 2);
    } else if (eventId == 4) {
        PlatformAudioTone(74, 160, 34, 0);
        PlatformAudioTone(79, 230, 30, 1);
        PlatformAudioTone(86, 360, 27, 2);
    } else if (eventId == 5) {
        PlatformAudioTone(79, 100, 25, 3);
        PlatformAudioTone(86, 190, 28, 1);
        PlatformAudioTone(91, 310, 24, 0);
    } else if (eventId == 6) {
        PlatformAudioTone(72, 110, 25, 1);
        PlatformAudioTone(79, 180, 22, 0);
    } else if (eventId == 7) {
        PlatformAudioTone(88, 72, 17, 0);
        PlatformAudioTone(95, 90, 13, 2);
    } else if (eventId == 8) {
        PlatformAudioTone(43, 115, 42, 2);
        PlatformAudioTone(50, 130, 25, 1);
    } else if (eventId == 9) {
        PlatformAudioTone(74, 130, 26, 0);
        PlatformAudioTone(81, 180, 29, 1);
        PlatformAudioTone(86, 280, 30, 0);
    } else if (eventId == 10) {
        PlatformAudioTone(65, 140, 20, 0);
        PlatformAudioTone(72, 220, 18, 1);
    } else if (eventId == 11) {
        PlatformAudioTone(38, 260, 43, 3);
        PlatformAudioTone(49, 300, 27, 2);
    }
}

U0 MusicStep() {
    I64 step = game.musicStep % 64;
    I64 bar = step / 16;
    I64 root = 50;
    I64 third = 53;
    I64 fifth = 57;
    I64 offset = 24;

    if (bar == 1) {
        root = 46;
        third = 50;
        fifth = 53;
    } else if (bar == 2) {
        root = 53;
        third = 57;
        fifth = 60;
    } else if (bar == 3) {
        root = 48;
        third = 52;
        fifth = 55;
    }

    if (step == 0) offset = 24;
    else if (step == 2) offset = 27;
    else if (step == 4) offset = 31;
    else if (step == 6) offset = 34;
    else if (step == 8) offset = 31;
    else if (step == 10) offset = 29;
    else if (step == 12) offset = 27;
    else if (step == 14) offset = 31;
    else if (step == 16) offset = 36;
    else if (step == 18) offset = 34;
    else if (step == 20) offset = 31;
    else if (step == 22) offset = 27;
    else if (step == 24) offset = 29;
    else if (step == 26) offset = 27;
    else if (step == 28) offset = 24;
    else offset = 19;

    if (step % 16 == 0) {
        PlatformAudioTone(root + 12, 2700, 13, 0);
        PlatformAudioTone(third + 12, 2350, 11, 0);
        PlatformAudioTone(fifth + 12, 2500, 10, 0);
    }
    if (step % 4 == 0) {
        PlatformAudioTone(root - 12, 410, 38, 1);
    }
    if (step % 2 == 0) {
        PlatformAudioTone(root + offset, 390, 24, 2);
    }
    if (boss.alive != 0 && step % 4 == 0) {
        PlatformAudioTone(root - 24, 150, 26, 3);
    }

    game.musicStep = (game.musicStep + 1) % 64;
}

U0 SpawnEnemy(F64 directionX, F64 directionY, F64 distance) {
    I64 slot = 0;
    while (slot < 96 && enemies[slot].alive != 0) slot++;
    if (slot >= 96) return;
    F64 wave = game.elapsed / 75.0;
    enemies[slot].x = game.player.x + directionX * distance;
    enemies[slot].y = game.player.y + directionY * distance;
    enemies[slot].kind = (I64)(Random01(randomSeed++) * 4.0);
    enemies[slot].hp = 1.0 + wave;
    enemies[slot].speed = 46.0 + Random01(randomSeed++) * 24.0 + wave * 1.4;
    enemies[slot].slowWait = 0.0;
    enemies[slot].dashWait = 1.2 + Random01(randomSeed++) * 1.8;
    enemies[slot].dashTime = 0.0;
    if (enemies[slot].kind == 1) {
        enemies[slot].speed *= 1.34;
        enemies[slot].hp *= 0.82;
    } else if (enemies[slot].kind == 2) {
        enemies[slot].speed *= 0.62;
        enemies[slot].hp *= 2.65;
    } else if (enemies[slot].kind == 3) {
        enemies[slot].speed *= 1.12;
        enemies[slot].hp *= 0.72;
    }
    RunPrepareEnemy(slot);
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

U0 SpawnChest(F64 x, F64 y) {
    I64 slot = 0;
    while (slot < 8 && chests[slot].alive != 0) slot++;
    if (slot >= 8) return;
    chests[slot].x = x;
    chests[slot].y = y;
    chests[slot].alive = 1;
}

U0 GrantWeapon(I64 weaponId) {
    if (weaponId < 0 || weaponId >= 9) return;
    if (weapons[weaponId].evolved != 0) return;
    if (weapons[weaponId].level < 5) weapons[weaponId].level += 1;
    weapons[weaponId].wait = 0.12;
}

/* Evolution recipes: a level-5 weapon plus its matching level-2 passive. */
I64 WeaponEvolutionPassive(I64 weaponId) {
    if (weaponId == 1) return 0; /* Orbit Blades + Shield Guard */
    if (weaponId == 2) return 4; /* Arc Pulse + Fortune Charm */
    if (weaponId == 3) return 1; /* Shard Burst + Swift Step */
    if (weaponId == 4) return 0; /* Flame Ring + Shield Guard */
    if (weaponId == 5) return 2; /* Frost Nova + XP Magnet */
    if (weaponId == 6) return 4; /* Meteor Strike + Fortune Charm */
    if (weaponId == 7) return 1; /* Thunder Chain + Swift Step */
    if (weaponId == 8) return 3; /* Void Lance + Vital Bloom */
    return -1;
}

I64 TryWeaponEvolution() {
    I64 attempt = 0;
    I64 start = game.chestsOpened % 8;
    while (attempt < 8) {
        I64 weaponId = (start + attempt) % 8 + 1;
        I64 passiveId = WeaponEvolutionPassive(weaponId);
        if (weapons[weaponId].evolved == 0 &&
            weapons[weaponId].level >= 5 &&
            passiveId >= 0 && passives[passiveId].level >= 2) {
            weapons[weaponId].evolved = 1;
            game.evolutionCount += 1;
            game.runScore += 350;
            AwardCoins(16 + game.bossesDefeated * 2);
            game.xp += 2.0;
            PlaySfx(9);
            if (game.audioEnabled != 0) {
                PlatformAudioTone(48 + weaponId * 3, 170, 32, 1);
                PlatformAudioTone(60 + weaponId * 3, 260, 26, 2);
                PlatformAudioTone(72 + weaponId * 3, 420, 22, 0);
            }
            return weaponId;
        }
        attempt++;
    }
    return 0;
}

I64 ChooseShopWeapon(I64 start) {
    I64 attempt = 0;
    while (attempt < 7) {
        I64 candidate = (start + attempt) % 7 + 1;
        if (weapons[candidate].level < 5) return candidate;
        attempt++;
    }
    return 8;
}

U0 GameReset() {
    I64 i = 0;
    while (i < 96) {
        enemies[i].alive = 0;
        enemies[i].slowWait = 0.0;
        enemies[i].dashWait = 0.0;
        enemies[i].dashTime = 0.0;
        enemies[i].kind = 0;
        crystals[i].alive = 0;
        sparks[i].alive = 0;
        chainVisited[i] = 0;
        i++;
    }
    i = 0;
    while (i < 9) {
        if (i < 8) chests[i].alive = 0;
        weapons[i].level = 0;
        weapons[i].wait = 0.0;
        weapons[i].evolved = 0;
        i++;
    }
    i = 0;
    while (i < 5) {
        passives[i].level = 0;
        passives[i].wait = 0.0;
        i++;
    }
    i = 0;
    while (i < 9) {
        chainPoints[i].x = 0.0;
        chainPoints[i].y = 0.0;
        i++;
    }
    chainPointCount = 0;
    boss.alive = 0;
    boss.hp = 0.0;
    boss.maxHp = 0.0;
    boss.pulseLife = 0.0;
    boss.enraged = 0;
    boss.pulseHit = 0;
    merchant.alive = 0;
    merchant.life = 0.0;
    randomSeed = 73129;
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
    game.bossNextTime = 60.0;
    game.bossBannerWait = 0.0;
    game.bossBannerState = 0;
    game.bossesDefeated = 0;
    game.merchantNextTime = 85.0;
    game.chestNextTime = 70.0;
    game.arcFlashWait = 0.0;
    game.flameFlashWait = 0.0;
    game.frostFlashWait = 0.0;
    game.meteorFlashWait = 0.0;
    game.meteorX = 0.0;
    game.meteorY = 0.0;
    game.chainFlashWait = 0.0;
    game.chestBannerWait = 0.0;
    game.shieldFlashWait = 0.0;
    game.chestBannerState = 0;
    game.evolutionCount = 0;
    game.musicWait = 0.10;
    game.musicStep = 0;
    game.pickupSoundWait = 0.0;
    game.audioEnabled = 1;
    game.merchantVisits = 0;
    game.shopOpen = 0;
    game.shopOffer0 = 0;
    game.shopOffer1 = 0;
    game.shopOffer2 = 8;
    game.shopPrice0 = 0;
    game.shopPrice1 = 0;
    game.shopPrice2 = 9;
    game.level = 1;
    game.damage = 1;
    game.kills = 0;
    game.coins = 0;
    game.joyActive = 0;
    game.joyPointer = -1;
    game.joyX = 0.0;
    game.joyY = 0.0;
    game.levelUp = 0;
    game.dead = 0;
    weapons[0].level = 1;
    game.screenW = PlatformWidth;
    game.screenH = PlatformHeight;
    RunProgressionReset();
}

U0 FireSpark(F64 targetX, F64 targetY, F64 speed, I64 weaponType, I64 damage) {
    I64 slot = 0;
    while (slot < 96 && sparks[slot].alive != 0) slot++;
    if (slot >= 96) return;
    F64 dx = targetX - game.player.x;
    F64 dy = targetY - game.player.y;
    F64 length = Sqrt(dx * dx + dy * dy);
    if (length < 1.0) length = 1.0;
    sparks[slot].x = game.player.x;
    sparks[slot].y = game.player.y;
    sparks[slot].vx = dx / length * speed;
    sparks[slot].vy = dy / length * speed;
    sparks[slot].life = 1.6;
    sparks[slot].damage = damage;
    sparks[slot].weaponType = weaponType;
    sparks[slot].pierce = 0;
    if (weaponType == 8) {
        sparks[slot].pierce = 3;
        if (weapons[8].evolved != 0) sparks[slot].pierce = 8;
    }
    sparks[slot].alive = 1;
}

U0 UpdatePassives(F64 delta) {
    if (passives[3].level > 0) {
        passives[3].wait -= delta;
        if (passives[3].wait <= 0.0) {
            if (game.hp < game.maxHp) {
                game.hp = Clamp(game.hp + 3.0 + (F64)passives[3].level * 2.0,
                                0.0, game.maxHp);
                PlaySfx(7);
            }
            passives[3].wait = Clamp(22.0 - (F64)passives[3].level * 2.0,
                                     8.0, 22.0);
        }
    }
    game.shieldFlashWait -= delta;
    if (game.shieldFlashWait < 0.0) game.shieldFlashWait = 0.0;
}

U0 UpdateMusic(F64 delta) {
    if (game.audioEnabled == 0) return;
    game.musicWait -= delta;
    I64 guard = 0;
    while (game.musicWait <= 0.0 && guard < 4) {
        MusicStep;
        game.musicWait += 0.28846;
        guard++;
    }
}

U0 SpawnChestNearPlayer() {
    F64 angle = Random01(randomSeed++) * 6.28318530718;
    F64 distance = 92.0 + Random01(randomSeed++) * 44.0;
    SpawnChest(game.player.x + Cos(angle) * distance, game.player.y + Sin(angle) * distance);
}

U0 SpawnMerchant() {
    F64 angle = Random01(randomSeed++) * 6.28318530718;
    merchant.x = game.player.x + Cos(angle) * 118.0;
    merchant.y = game.player.y + Sin(angle) * 118.0;
    merchant.life = 30.0;
    merchant.alive = 1;
    PlaySfx(10);
    game.merchantNextTime = game.elapsed + 115.0;
}

U0 BuildShopOffers() {
    I64 first = ChooseShopWeapon(game.merchantVisits % 7);
    I64 second = ChooseShopWeapon((game.merchantVisits + 2) % 7);
    if (second == first && first != 8) second = ChooseShopWeapon((game.merchantVisits + 1) % 7);
    game.shopOffer0 = first;
    game.shopOffer1 = second;
    game.shopOffer2 = 8 + game.merchantVisits % 6;
    if (first == 8) game.shopPrice0 = 9;
    else game.shopPrice0 = 12 + weapons[first].level * 8;
    if (second == 8) game.shopPrice1 = 9;
    else game.shopPrice1 = 12 + weapons[second].level * 8;
    if (game.shopOffer2 == 8) game.shopPrice2 = 9;
    else game.shopPrice2 = 14 + passives[game.shopOffer2 - 9].level * 7;
}

U0 OpenChest(I64 slot) {
    I64 weaponId = 1 + (I64)(Random01(randomSeed++) * 8.0);
    I64 evolvedId = TryWeaponEvolution();
    I64 attempts = 0;
    if (evolvedId > 0) {
        weaponId = evolvedId;
        game.chestBannerState = 100 + weaponId;
    } else {
        while (attempts < 8 &&
               (weapons[weaponId].level >= 5 || weapons[weaponId].evolved != 0)) {
            weaponId = weaponId % 8 + 1;
            attempts++;
        }
        if (attempts < 8) {
            GrantWeapon(weaponId);
            game.chestBannerState = weaponId;
            AwardCoins(8 + game.bossesDefeated * 2);
        } else {
            /* A fully completed arsenal turns duplicate treasure into sustain. */
            game.chestBannerState = 200;
            game.hp = Clamp(game.hp + 12.0, 0.0, game.maxHp);
            AwardCoins(30 + game.bossesDefeated * 3);
        }
    }
    chests[slot].alive = 0;
    RunRegisterChest();
    game.chestBannerWait = 3.8;
    PlaySfx(5);
}

U0 DefeatBoss() {
    I64 drop = 0;
    while (drop < 8) {
        F64 angle = (F64)drop * 6.28318530718 / 8.0;
        SpawnCrystal(boss.x + Cos(angle) * 28.0, boss.y + Sin(angle) * 28.0);
        drop++;
    }
    SpawnChest(boss.x, boss.y);
    boss.alive = 0;
    game.bossesDefeated += 1;
    RunRegisterBoss();
    game.kills += 5;
    AwardCoins(14);
    game.xp += 2.0;
    game.bossNextTime = game.elapsed + 75.0;
    game.bossBannerState = 2;
    game.bossBannerWait = 3.5;
    PlaySfx(4);
}

U0 SpawnBoss() {
    F64 angle = Random01(randomSeed++) * 6.28318530718;
    F64 distance = (game.screenW + game.screenH) * 0.28 + 110.0;
    boss.x = game.player.x + Cos(angle) * distance;
    boss.y = game.player.y + Sin(angle) * distance;
    boss.type = game.bossesDefeated % 3;
    boss.maxHp = 58.0 + (F64)game.level * 11.0 + (F64)game.bossesDefeated * 17.0 + game.elapsed * 0.08;
    boss.hp = boss.maxHp;
    boss.speed = 38.0;
    boss.attackPeriod = 4.0;
    if (boss.type == 0) {
        boss.speed = 32.0;
        boss.attackPeriod = 4.2;
    } else if (boss.type == 1) {
        boss.maxHp = boss.maxHp * 0.82;
        boss.hp = boss.maxHp;
        boss.speed = 58.0;
        boss.attackPeriod = 2.9;
    } else {
        boss.maxHp = boss.maxHp * 1.22;
        boss.hp = boss.maxHp;
        boss.speed = 42.0;
        boss.attackPeriod = 3.6;
    }
    boss.attackWait = 2.0;
    boss.pulseRadius = 0.0;
    boss.pulseLife = 0.0;
    boss.enraged = 0;
    boss.pulseHit = 0;
    boss.alive = 1;
    game.bossNextTime = game.elapsed + 95.0;
    game.bossBannerState = 1;
    game.bossBannerWait = 3.5;
    PlaySfx(3);
}

U0 UpdateBoss(F64 delta) {
    if (boss.alive == 0) return;

    F64 dx = game.player.x - boss.x;
    F64 dy = game.player.y - boss.y;
    F64 distance = Sqrt(dx * dx + dy * dy);
    if (distance > 1.0) {
        boss.x += dx / distance * boss.speed * delta;
        boss.y += dy / distance * boss.speed * delta;
    }

    if (distance < 38.0 && game.hitWait <= 0.0) {
        ApplyPlayerDamage(14.0);
        game.hitWait = 0.62;
        PlaySfx(8);
    }

    if (boss.enraged == 0 && boss.hp <= boss.maxHp * 0.5) {
        boss.enraged = 1;
        boss.speed = boss.speed * 1.35;
        boss.attackPeriod = Clamp(boss.attackPeriod * 0.72, 1.8, 4.0);
        game.bossBannerState = 3;
        game.bossBannerWait = 2.4;
        PlaySfx(11);
    }

    boss.attackWait -= delta;
    if (boss.attackWait <= 0.0) {
        boss.attackWait = boss.attackPeriod;
        boss.pulseRadius = 18.0;
        boss.pulseLife = 1.15;
        boss.pulseHit = 0;
    }

    if (boss.pulseLife > 0.0) {
        boss.pulseLife -= delta;
        boss.pulseRadius += 205.0 * delta;
        F64 ringDistance = Sqrt(DistanceSquared(game.player.x, game.player.y, boss.x, boss.y));
        F64 ringGap = ringDistance - boss.pulseRadius;
        if (ringGap < 0.0) ringGap = -ringGap;
        if (boss.pulseHit == 0 && ringGap < 18.0 && game.hitWait <= 0.0) {
            ApplyPlayerDamage(18.0);
            game.hitWait = 0.78;
            boss.pulseHit = 1;
            PlaySfx(8);
        }
    }
}

U0 GameInit() {
    "TRASH SURVIVORS - JACK EDITION";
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
    PlaySfx(9);
}

U0 PurchaseShopOffer(I64 choice) {
    I64 item = game.shopOffer0;
    I64 price = game.shopPrice0;
    if (choice == 1) {
        item = game.shopOffer1;
        price = game.shopPrice1;
    } else if (choice == 2) {
        item = game.shopOffer2;
        price = game.shopPrice2;
    }
    if (game.coins < price) return;
    if (item == 8) {
        if (game.hp >= game.maxHp) return;
        game.hp = Clamp(game.hp + 35.0, 0.0, game.maxHp);
    } else if (item >= 9 && item <= 13) {
        if (passives[item - 9].level >= 5) return;
        GrantPassive(item - 9);
    } else {
        if (item < 1 || item > 7 || weapons[item].level >= 5) return;
        GrantWeapon(item);
    }
    game.coins -= price;
    game.shopOpen = 0;
    game.merchantVisits += 1;
    merchant.life = 0.0;
    merchant.alive = 0;
    PlaySfx(6);
}

U0 FireSparkAngle(F64 angle, F64 speed, I64 damage) {
    FireSpark(game.player.x + Cos(angle) * 100.0,
              game.player.y + Sin(angle) * 100.0,
              speed, 3, damage);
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
        if (game.shopOpen != 0) {
            if (x > game.screenW - 90.0 && y < 100.0) {
                game.shopOpen = 0;
                return;
            }
            if (y >= game.screenH * 0.40 && y <= game.screenH * 0.82) {
                I64 shopChoice = 0;
                if (x >= game.screenW / 3.0) shopChoice = 1;
                if (x >= game.screenW * 2.0 / 3.0) shopChoice = 2;
                PurchaseShopOffer(shopChoice);
            }
            return;
        }
        if (game.levelUp != 0) {
            I64 upgradeChoice = 0;
            if (x >= game.screenW / 3.0) upgradeChoice = 1;
            if (x >= game.screenW * 2.0 / 3.0) upgradeChoice = 2;
            ApplyUpgrade(upgradeChoice);
            return;
        }
        /* The trader sprite is a direct touch target. Keep a separate,
         * precisely bounded hitbox for the HUD button shown by DrawHud(). */
        F64 merchantScreenX = game.screenW * 0.5 + merchant.x - game.player.x;
        F64 merchantScreenY = game.screenH * 0.5 + merchant.y - game.player.y;
        F64 merchantTapDX = x - merchantScreenX;
        F64 merchantTapDY = y - merchantScreenY;
        I64 tappedMerchant = merchantTapDX * merchantTapDX +
                             merchantTapDY * merchantTapDY <= 38.0 * 38.0;
        I64 tappedShopButton =
            x >= game.screenW - 112.0 && x <= game.screenW - 16.0 &&
            y >= 50.0 && y <= 78.0;
        if (merchant.alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, merchant.x, merchant.y) < 190.0 * 190.0 &&
            (tappedMerchant != 0 || tappedShopButton != 0)) {
            BuildShopOffers;
            game.shopOpen = 1;
            game.joyActive = 0;
            game.joyX = 0.0;
            game.joyY = 0.0;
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
        F64 length = Sqrt(dx * dx + dy * dy);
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

U0 ApplyAreaDamage(F64 radius, I64 amount, I64 damageBoss) {
    I64 i = 0;
    F64 radiusSquared = radius * radius;
    while (i < 96) {
        if (enemies[i].alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, enemies[i].x, enemies[i].y) < radiusSquared) {
            enemies[i].hp -= (F64)amount;
            if (enemies[i].hp <= 0.0) {
                SpawnCrystal(enemies[i].x, enemies[i].y);
                enemies[i].alive = 0;
                game.kills += 1;
                AwardCoins(1);
            }
        }
        i++;
    }
    if (damageBoss != 0 && boss.alive != 0 &&
        DistanceSquared(game.player.x, game.player.y, boss.x, boss.y) < (radius + 36.0) * (radius + 36.0)) {
        boss.hp -= (F64)amount;
        if (boss.hp <= 0.0) DefeatBoss;
    }
}

U0 ApplyFrostNova(F64 radius, I64 amount, F64 slowSeconds, I64 damageBoss) {
    I64 i = 0;
    F64 radiusSquared = radius * radius;
    while (i < 96) {
        if (enemies[i].alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, enemies[i].x, enemies[i].y) < radiusSquared) {
            enemies[i].hp -= (F64)amount;
            if (enemies[i].slowWait < slowSeconds) enemies[i].slowWait = slowSeconds;
            if (enemies[i].hp <= 0.0) {
                SpawnCrystal(enemies[i].x, enemies[i].y);
                enemies[i].alive = 0;
                game.kills += 1;
                AwardCoins(1);
            }
        }
        i++;
    }
    if (damageBoss != 0 && boss.alive != 0 &&
        DistanceSquared(game.player.x, game.player.y, boss.x, boss.y) < (radius + 36.0) * (radius + 36.0)) {
        boss.hp -= (F64)amount;
        if (boss.hp <= 0.0) DefeatBoss;
    }
    game.frostFlashWait = 0.48;
    PlaySfx(7);
}

U0 ApplyMeteorDamage(F64 targetX, F64 targetY, F64 radius, I64 amount, I64 damageBoss) {
    I64 i = 0;
    F64 radiusSquared = radius * radius;
    while (i < 96) {
        if (enemies[i].alive != 0 &&
            DistanceSquared(targetX, targetY, enemies[i].x, enemies[i].y) < radiusSquared) {
            enemies[i].hp -= (F64)amount;
            if (enemies[i].hp <= 0.0) {
                SpawnCrystal(enemies[i].x, enemies[i].y);
                enemies[i].alive = 0;
                game.kills += 1;
                AwardCoins(1);
            }
        }
        i++;
    }
    if (damageBoss != 0 && boss.alive != 0 &&
        DistanceSquared(targetX, targetY, boss.x, boss.y) < (radius + 36.0) * (radius + 36.0)) {
        boss.hp -= (F64)amount;
        if (boss.hp <= 0.0) DefeatBoss;
    }
    game.meteorX = targetX;
    game.meteorY = targetY;
    game.meteorFlashWait = 0.52;
    PlaySfx(11);
}

U0 ApplyChainStrike(F64 targetX, F64 targetY, I64 maxJumps, I64 amount) {
    I64 i = 0;
    I64 startTarget = -1;
    while (i < 96) {
        chainVisited[i] = 0;
        if (enemies[i].alive != 0 &&
            DistanceSquared(targetX, targetY, enemies[i].x, enemies[i].y) < 1.0) {
            chainVisited[i] = 1;
            startTarget = i;
        }
        i++;
    }
    chainPointCount = 1;
    chainPoints[0].x = targetX;
    chainPoints[0].y = targetY;

    if (startTarget >= 0) {
        enemies[startTarget].hp -= (F64)amount;
        if (enemies[startTarget].hp <= 0.0) {
            SpawnCrystal(enemies[startTarget].x, enemies[startTarget].y);
            enemies[startTarget].alive = 0;
            game.kills += 1;
            AwardCoins(1);
        }
    }
    if (boss.alive != 0 &&
        DistanceSquared(targetX, targetY, boss.x, boss.y) < 42.0 * 42.0) {
        boss.hp -= (F64)(amount * 2);
        if (boss.hp <= 0.0) DefeatBoss;
    }

    F64 currentX = targetX;
    F64 currentY = targetY;
    I64 jump = 0;
    while (jump < maxJumps && chainPointCount < 9) {
        I64 best = -1;
        F64 bestDistance = 140.0 * 140.0;
        i = 0;
        while (i < 96) {
            if (enemies[i].alive != 0 && chainVisited[i] == 0) {
                F64 squared = DistanceSquared(currentX, currentY, enemies[i].x, enemies[i].y);
                if (squared < bestDistance) {
                    bestDistance = squared;
                    best = i;
                }
            }
            i++;
        }
        if (best < 0) break;
        chainVisited[best] = 1;
        F64 hitX = enemies[best].x;
        F64 hitY = enemies[best].y;
        enemies[best].hp -= (F64)amount;
        if (enemies[best].hp <= 0.0) {
            SpawnCrystal(hitX, hitY);
            enemies[best].alive = 0;
            game.kills += 1;
            AwardCoins(1);
        }
        currentX = hitX;
        currentY = hitY;
        chainPoints[chainPointCount].x = currentX;
        chainPoints[chainPointCount].y = currentY;
        chainPointCount++;
        jump++;
    }
    game.chainFlashWait = 0.38;
    PlaySfx(8);
}

U0 UpdateChests() {
    I64 i = 0;
    while (i < 8) {
        if (chests[i].alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, chests[i].x, chests[i].y) < 38.0 * 38.0) {
            OpenChest(i);
        }
        i++;
    }
}

U0 UpdateMerchant(F64 delta) {
    if (merchant.alive != 0) {
        merchant.life -= delta;
        if (merchant.life <= 0.0) merchant.alive = 0;
    } else if (game.elapsed >= game.merchantNextTime) {
        SpawnMerchant;
    }
}

U0 UpdateWeapons(F64 delta, F64 targetX, F64 targetY, I64 hasTarget) {
    I64 i = 0;
    while (i < 9) {
        if (weapons[i].wait > 0.0) weapons[i].wait -= delta;
        i++;
    }

    if (hasTarget != 0 && game.attackWait <= 0.0) {
        FireSpark(targetX, targetY, 560.0, 0, game.damage);
        game.attackWait = game.attackPeriod;
    }

    if (weapons[1].level > 0 && weapons[1].wait <= 0.0) {
        F64 orbitRadius = 48.0 + (F64)weapons[1].level * 13.0;
        I64 orbitDamage = game.damage + weapons[1].level;
        if (weapons[1].evolved != 0) {
            orbitRadius += 48.0;
            orbitDamage += game.damage * 2;
        }
        ApplyAreaDamage(orbitRadius, orbitDamage, 1);
        weapons[1].wait = Clamp(0.78 - (F64)weapons[1].level * 0.09, 0.24, 0.78);
    }

    if (weapons[2].level > 0 && weapons[2].wait <= 0.0) {
        F64 arcRadius = 128.0 + (F64)weapons[2].level * 15.0;
        I64 arcDamage = game.damage * 2 + weapons[2].level * 2;
        if (weapons[2].evolved != 0) {
            arcRadius += 68.0;
            arcDamage += game.damage * 2;
        }
        ApplyAreaDamage(arcRadius, arcDamage, 1);
        game.arcFlashWait = 0.34;
        weapons[2].wait = Clamp(4.5 - (F64)weapons[2].level * 0.58, 1.55, 4.5);
    }

    if (weapons[3].level > 0 && weapons[3].wait <= 0.0 && hasTarget != 0) {
        F64 angle = Arg(targetY - game.player.y, targetX - game.player.x);
        I64 shotCount = 2 + weapons[3].level;
        if (weapons[3].evolved != 0) shotCount += 3;
        if (shotCount > 10) shotCount = 10;
        I64 shot = 0;
        F64 spread = 0.12 + (F64)weapons[3].level * 0.035;
        F64 shardSpeed = 520.0;
        I64 shardDamage = game.damage + weapons[3].level;
        if (weapons[3].evolved != 0) {
            shardSpeed = 650.0;
            shardDamage += game.damage;
        }
        while (shot < shotCount) {
            F64 offset = ((F64)shot - (F64)(shotCount - 1) * 0.5) * spread;
            FireSparkAngle(angle + offset, shardSpeed, shardDamage);
            shot++;
        }
        weapons[3].wait = Clamp(1.95 - (F64)weapons[3].level * 0.18, 0.75, 1.95);
    }

    if (weapons[4].level > 0 && weapons[4].wait <= 0.0) {
        F64 flameRadius = 86.0 + (F64)weapons[4].level * 13.0;
        I64 flameDamage = game.damage + weapons[4].level * 2;
        if (weapons[4].evolved != 0) {
            flameRadius += 62.0;
            flameDamage += game.damage * 2;
        }
        ApplyAreaDamage(flameRadius, flameDamage, 1);
        game.flameFlashWait = 0.48;
        weapons[4].wait = Clamp(3.6 - (F64)weapons[4].level * 0.42, 1.45, 3.6);
    }

    if (weapons[5].level > 0 && weapons[5].wait <= 0.0) {
        F64 frostRadius = 88.0 + (F64)weapons[5].level * 14.0;
        I64 frostDamage = game.damage + weapons[5].level * 2;
        F64 frostSlowSeconds = 1.8 + (F64)weapons[5].level * 0.38;
        if (weapons[5].evolved != 0) {
            frostRadius += 58.0;
            frostDamage += game.damage * 2;
            frostSlowSeconds += 1.6;
        }
        ApplyFrostNova(frostRadius, frostDamage, frostSlowSeconds, 1);
        weapons[5].wait = Clamp(4.8 - (F64)weapons[5].level * 0.54, 1.8, 4.8);
    }

    if (weapons[6].level > 0 && weapons[6].wait <= 0.0 && hasTarget != 0) {
        F64 meteorRadius = 78.0 + (F64)weapons[6].level * 13.0;
        I64 meteorDamage = game.damage * 4 + weapons[6].level * 4;
        if (weapons[6].evolved != 0) {
            meteorRadius += 70.0;
            meteorDamage += game.damage * 3;
        }
        ApplyMeteorDamage(targetX, targetY, meteorRadius, meteorDamage, 1);
        weapons[6].wait = Clamp(5.6 - (F64)weapons[6].level * 0.62, 2.15, 5.6);
    }

    if (weapons[7].level > 0 && weapons[7].wait <= 0.0 && hasTarget != 0) {
        I64 thunderJumps = 3 + weapons[7].level;
        I64 thunderDamage = game.damage * 2 + weapons[7].level * 2;
        if (weapons[7].evolved != 0) {
            thunderJumps += 4;
            thunderDamage += game.damage * 2;
        }
        ApplyChainStrike(targetX, targetY, thunderJumps, thunderDamage);
        weapons[7].wait = Clamp(3.4 - (F64)weapons[7].level * 0.34, 1.25, 3.4);
    }

    if (weapons[8].level > 0 && weapons[8].wait <= 0.0 && hasTarget != 0) {
        I64 voidDamage = game.damage * 3 + weapons[8].level * 4;
        if (weapons[8].evolved != 0) voidDamage += game.damage * 2;
        FireSpark(targetX, targetY, 430.0, 8, voidDamage);
        weapons[8].wait = Clamp(5.4 - (F64)weapons[8].level * 0.48, 2.4, 5.4);
    }
}

U0 GameUpdate(F64 delta) {
    UpdateMusic(delta);
    if (game.pickupSoundWait > 0.0) game.pickupSoundWait -= delta;
    if (game.pickupSoundWait < 0.0) game.pickupSoundWait = 0.0;
    if (game.dead != 0 || game.levelUp != 0 || game.shopOpen != 0) return;
    game.elapsed += delta;
    RunProgressionUpdate(delta);
    game.hitWait -= delta;
    game.spawnWait -= delta;
    UpdatePassives(delta);
    game.attackWait -= delta;
    game.arcFlashWait -= delta;
    game.flameFlashWait -= delta;
    game.frostFlashWait -= delta;
    game.meteorFlashWait -= delta;
    game.chainFlashWait -= delta;
    game.chestBannerWait -= delta;
    if (game.arcFlashWait < 0.0) game.arcFlashWait = 0.0;
    if (game.flameFlashWait < 0.0) game.flameFlashWait = 0.0;
    if (game.frostFlashWait < 0.0) game.frostFlashWait = 0.0;
    if (game.meteorFlashWait < 0.0) game.meteorFlashWait = 0.0;
    if (game.chainFlashWait <= 0.0) {
        game.chainFlashWait = 0.0;
        chainPointCount = 0;
    }
    if (game.chestBannerWait < 0.0) game.chestBannerWait = 0.0;

    if (game.bossBannerWait > 0.0) {
        game.bossBannerWait -= delta;
        if (game.bossBannerWait <= 0.0) game.bossBannerState = 0;
    }
    if (boss.alive == 0 && game.elapsed >= game.bossNextTime) SpawnBoss;

    UpdateMerchant(delta);
    if (game.elapsed >= game.chestNextTime) {
        SpawnChestNearPlayer;
        game.chestNextTime = game.elapsed + 82.0;
    }

    F64 moveLength = Sqrt(game.joyX * game.joyX + game.joyY * game.joyY);
    if (moveLength > 0.01) {
        game.player.x += game.joyX * PassiveMoveSpeed() * delta;
        game.player.y += game.joyY * PassiveMoveSpeed() * delta;
    }

    if (game.spawnWait <= 0.0) {
        F64 angle = Random01(randomSeed++) * 6.28318530718;
        F64 spawnDistance = (game.screenW + game.screenH) * 0.34 + 100.0;
        SpawnEnemy(Cos(angle), Sin(angle), spawnDistance);
        game.spawnWait = RunSpawnPeriod();
    }

    I64 nearest = -1;
    I64 targetBoss = 0;
    F64 nearestDistance = 1.0e30;
    I64 i = 0;
    while (i < 96) {
        if (enemies[i].alive != 0) {
            F64 dx = game.player.x - enemies[i].x;
            F64 dy = game.player.y - enemies[i].y;
            F64 distance = Sqrt(dx * dx + dy * dy);
            if (enemies[i].slowWait > 0.0) {
                enemies[i].slowWait -= delta;
                if (enemies[i].slowWait < 0.0) enemies[i].slowWait = 0.0;
            }
            F64 enemySpeed = enemies[i].speed;
            if (enemies[i].slowWait > 0.0) enemySpeed = enemySpeed * 0.42;
            if (enemies[i].kind == 1 ||
                (enemies[i].elite != 0 && enemies[i].eliteVariant == 1)) {
                enemies[i].dashWait -= delta;
                if (enemies[i].dashWait <= 0.0 && enemies[i].dashTime <= 0.0) {
                    enemies[i].dashTime = 0.42;
                    enemies[i].dashWait = 2.8;
                }
                if (enemies[i].dashTime > 0.0) {
                    enemies[i].dashTime -= delta;
                    if (enemies[i].elite != 0) enemySpeed *= 2.85;
                    else enemySpeed *= 2.35;
                }
            }
            if (enemies[i].elite != 0 && enemies[i].eliteVariant == 2) {
                enemies[i].elitePulseWait -= delta;
                if (enemies[i].elitePulseWait <= 0.0) {
                    enemies[i].elitePulseWait = 3.8 - (F64)RunThreatTier() * 0.12;
                    if (distance < 145.0 && game.hitWait <= 0.0) {
                        F64 pulseDamage = 5.0 + (F64)RunThreatTier() * 1.4;
                        ApplyPlayerDamage(pulseDamage);
                        game.hitWait = 0.72;
                        game.eliteFlashWait = 0.48;
                        game.eliteFlashX = enemies[i].x;
                        game.eliteFlashY = enemies[i].y;
                        game.elitePulseCount += 1;
                        PlaySfx(11);
                    }
                }
            }
            if (distance > 0.1) {
                F64 moveX = dx / distance;
                F64 moveY = dy / distance;
                if (enemies[i].kind == 3) {
                    F64 weave = Sin(game.elapsed * 4.2 + (F64)i * 1.7) * 0.34;
                    F64 sideX = -moveY;
                    F64 sideY = moveX;
                    moveX += sideX * weave;
                    moveY += sideY * weave;
                }
                enemies[i].x += moveX * enemySpeed * delta;
                enemies[i].y += moveY * enemySpeed * delta;
            }
            F64 squared = dx * dx + dy * dy;
            if (squared < nearestDistance) {
                nearestDistance = squared;
                nearest = i;
                targetBoss = 0;
            }
            if (squared < 27.0 * 27.0 && game.hitWait <= 0.0) {
                F64 contactDamage = 8.0;
                if (enemies[i].kind == 1) contactDamage = 10.0;
                else if (enemies[i].kind == 2) contactDamage = 14.0;
                else if (enemies[i].kind == 3) contactDamage = 7.0;
                if (enemies[i].elite != 0) contactDamage *= 1.85;
                ApplyPlayerDamage(contactDamage);
                game.hitWait = 0.58;
                PlaySfx(8);
            }
        }
        i++;
    }

    UpdateBoss(delta);
    F64 targetX = game.player.x;
    F64 targetY = game.player.y;
    if (nearest >= 0) {
        targetX = enemies[nearest].x;
        targetY = enemies[nearest].y;
    }
    if (boss.alive != 0) {
        F64 bossDistance = DistanceSquared(game.player.x, game.player.y, boss.x, boss.y);
        if (bossDistance < nearestDistance) {
            nearestDistance = bossDistance;
            nearest = -1;
            targetBoss = 1;
            targetX = boss.x;
            targetY = boss.y;
        }
    }
    I64 hasTarget = nearest >= 0 || targetBoss != 0;
    UpdateWeapons(delta, targetX, targetY, hasTarget);

    i = 0;
    while (i < 96) {
        if (sparks[i].alive != 0) {
            sparks[i].x += sparks[i].vx * delta;
            sparks[i].y += sparks[i].vy * delta;
            sparks[i].life -= delta;
            if (sparks[i].life <= 0.0) {
                sparks[i].alive = 0;
            } else if (boss.alive != 0 &&
                       DistanceSquared(sparks[i].x, sparks[i].y, boss.x, boss.y) < 34.0 * 34.0) {
                sparks[i].alive = 0;
                boss.hp -= (F64)sparks[i].damage;
                if (boss.hp <= 0.0) DefeatBoss;
            } else {
                I64 j = 0;
                while (j < 96) {
                    if (enemies[j].alive != 0 &&
                        DistanceSquared(sparks[i].x, sparks[i].y, enemies[j].x, enemies[j].y) < 400.0) {
                        if (sparks[i].weaponType == 8 && sparks[i].pierce > 0) {
                            sparks[i].pierce -= 1;
                            sparks[i].x += sparks[i].vx * 0.10;
                            sparks[i].y += sparks[i].vy * 0.10;
                        } else {
                            sparks[i].alive = 0;
                        }
                        F64 projectileDamage = (F64)sparks[i].damage;
                        if (enemies[j].elite != 0 && enemies[j].eliteVariant == 0) {
                            projectileDamage *= 0.76;
                        }
                        game.damageDealt += projectileDamage;
                        enemies[j].hp -= projectileDamage;
                        if (enemies[j].hp <= 0.0) {
                            SpawnCrystal(enemies[j].x, enemies[j].y);
                            enemies[j].alive = 0;
                            game.kills += 1;
                            AwardCoins(1);
                            RunRegisterEnemyKill(j);
                        }
                        break;
                    }
                    j++;
                }
            }
        }
        i++;
    }

    UpdateChests;

    i = 0;
    while (i < 96) {
        if (crystals[i].alive != 0 &&
            DistanceSquared(game.player.x, game.player.y, crystals[i].x, crystals[i].y) <
            ExperiencePickupRadius() * ExperiencePickupRadius()) {
            crystals[i].alive = 0;
            game.xp += 1.0;
            RunRegisterCrystal();
            if (game.pickupSoundWait <= 0.0) {
                PlaySfx(7);
                game.pickupSoundWait = 0.10;
            }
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
        game.shopOpen = 0;
        RunFinalize();
    }
}
