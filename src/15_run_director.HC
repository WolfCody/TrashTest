/* Persistent state is owned by the game module. These HolyC externs
 * let the Run Director use it before the game module is loaded. */
extern GameState game;
extern Enemy enemies[96];
extern BossState boss;
extern Spark sparks[96];
extern Crystal crystals[96];
extern Chest chests[8];
extern Merchant merchant;
extern WeaponState weapons[9];
extern PassiveState passives[5];
extern Vec2 chainPoints[9];
extern I64 chainPointCount;
extern I64 chainVisited[96];
extern I64 randomSeed;

I64 RunThreatTier() {
    if (game.elapsed < 90.0) return 0;
    if (game.elapsed < 180.0) return 1;
    if (game.elapsed < 300.0) return 2;
    if (game.elapsed < 420.0) return 3;
    if (game.elapsed < 600.0) return 4;
    if (game.elapsed < 780.0) return 5;
    return 6;
}

F64 RunThreatScale() {
    F64 scale = 1.0 + (F64)RunThreatTier() * 0.14;
    scale += (F64)game.bossesDefeated * 0.035;
    if (scale > 2.25) scale = 2.25;
    return scale;
}

F64 RunSpawnPeriod() {
    F64 period = 0.92 - game.elapsed * 0.0025;
    period -= (F64)RunThreatTier() * 0.035;
    return Clamp(period, 0.20, 0.92);
}

F64 RunEliteChance() {
    F64 chance = 0.075 + (F64)RunThreatTier() * 0.024;
    chance += (F64)game.bossesDefeated * 0.012;
    return Clamp(chance, 0.075, 0.23);
}

U0 RunPrepareEnemy(I64 slot) {
    I64 tier = RunThreatTier();
    enemies[slot].elite = 0;
    enemies[slot].eliteVariant = 0;
    enemies[slot].elitePulseWait = Random01(randomSeed++) * 2.0;
    enemies[slot].hp *= RunThreatScale();
    enemies[slot].speed *= 1.0 + (F64)tier * 0.025;
    if (game.elapsed < 75.0) return;
    if (Random01(randomSeed++) >= RunEliteChance()) return;
    enemies[slot].elite = 1;
    enemies[slot].eliteVariant = (I64)(Random01(randomSeed++) * 3.0);
    if (enemies[slot].eliteVariant == 0) {
        enemies[slot].hp *= 3.35 + (F64)tier * 0.12;
        enemies[slot].speed *= 0.84;
    } else if (enemies[slot].eliteVariant == 1) {
        enemies[slot].hp *= 1.85 + (F64)tier * 0.10;
        enemies[slot].speed *= 1.42;
        enemies[slot].dashWait *= 0.72;
    } else {
        enemies[slot].hp *= 2.45 + (F64)tier * 0.14;
        enemies[slot].speed *= 1.08;
        enemies[slot].dashWait *= 0.88;
    }
    enemies[slot].elitePulseWait = 0.0;
}

F64 RunContractTarget(I64 contractType, I64 stage) {
    if (contractType == 1) return 10.0 + (F64)stage * 2.0;
    if (contractType == 2) return 2.0 + (F64)(stage / 4);
    if (contractType == 3) return 8.0 + (F64)stage * 2.0;
    if (contractType == 4) return 45.0 + (F64)stage * 5.0;
    if (contractType == 5) return 1.0;
    return 1.0 + (F64)(stage / 3);
}

I64 RunContractReward(I64 stage) {
    I64 reward = 9 + stage * 3;
    if (reward > 45) reward = 45;
    return reward;
}

U0 RunContractStart() {
    I64 difficulty = 0;
    game.contractStage += 1;
    difficulty = game.contractStage;
    if (difficulty > 18) difficulty = 18;
    game.contractType = (game.contractStage - 1) % 6 + 1;
    game.contractTarget = RunContractTarget(game.contractType, difficulty);
    game.contractProgress = 0.0;
    game.contractComplete = 0;
    game.contractReward = RunContractReward(difficulty);
    game.contractWait = 0.0;
    game.contractBannerWait = 2.5;
}

U0 RunAchievementAward(I64 achievement) {
    I64 bit = 1 << (achievement - 1);
    if ((game.achievementMask & bit) != 0) return;
    game.achievementMask = game.achievementMask | bit;
    game.achievementBannerId = achievement;
    game.achievementBannerWait = 3.8;
    I64 reward = 4 + achievement * 2;
    game.coins += reward + passives[4].level;
    game.xp += 1.0 + (F64)achievement * 0.25;
    game.runScore += reward * 30;
    if (game.audioEnabled != 0) {
        PlatformAudioTone(84 + achievement, 130, 24, 1);
        PlatformAudioTone(91 + achievement, 220, 20, 0);
    }
}

U0 RunCheckAchievements() {
    if (game.kills >= 1) RunAchievementAward(1);
    if (game.kills >= 25) RunAchievementAward(2);
    if (game.eliteKills >= 5) RunAchievementAward(3);
    if (game.bossesDefeated >= 1) RunAchievementAward(4);
    if (game.bestCombo >= 20) RunAchievementAward(5);
    if (game.chestsOpened >= 3) RunAchievementAward(6);
    if (game.elapsed >= 300.0) RunAchievementAward(7);
    if (game.level >= 10) RunAchievementAward(8);
    if (game.evolutionCount >= 1) RunAchievementAward(9);
}

U0 RunContractFinish() {
    if (game.contractComplete != 0) return;
    game.contractComplete = 1;
    game.contractProgress = game.contractTarget;
    game.contractWait = 5.0;
    game.contractBannerWait = 4.0;
    I64 reward = game.contractReward;
    game.coins += reward + passives[4].level;
    game.xp += 1.0 + (F64)game.contractStage * 0.5;
    game.runScore += reward * 100;
    if (game.audioEnabled != 0) {
        PlatformAudioTone(72, 110, 27, 1);
        PlatformAudioTone(79, 180, 23, 0);
        PlatformAudioTone(84, 260, 20, 2);
    }
    RunCheckAchievements();
}

U0 RunContractEvent(I64 eventType, I64 amount) {
    if (game.contractComplete != 0 || game.contractType != eventType) return;
    if (amount < 1) return;
    game.contractProgress += (F64)amount;
    if (game.contractProgress >= game.contractTarget) RunContractFinish();
}

U0 RunContractUpdate(F64 delta) {
    if (game.contractBannerWait > 0.0) {
        game.contractBannerWait -= delta;
        if (game.contractBannerWait < 0.0) game.contractBannerWait = 0.0;
    }
    if (game.contractComplete != 0) {
        game.contractWait -= delta;
        if (game.contractWait <= 0.0) RunContractStart();
        return;
    }
    if (game.contractType == 4) {
        game.contractProgress += delta;
        if (game.contractProgress >= game.contractTarget) RunContractFinish();
    }
}

U0 RunComboUpdate(F64 delta) {
    if (game.comboCount <= 0) return;
    game.comboWait -= delta;
    if (game.comboWait <= 0.0) {
        game.comboCount = 0;
        game.comboWait = 0.0;
    }
}

U0 RunComboKill(I64 elite) {
    I64 gain = 1;
    if (elite != 0) gain = 2;
    game.comboCount += gain;
    game.comboWait = 4.2;
    if (game.comboCount > game.bestCombo) game.bestCombo = game.comboCount;
    game.runScore += 25 + game.comboCount * 7;
    if (elite != 0) game.runScore += 90;
    if (game.comboCount >= 5 && game.comboCount % 5 == 0) {
        I64 reward = 2 + game.comboCount / 5;
        game.coins += reward + passives[4].level;
        game.xp += 1.0;
        game.comboBannerWait = 2.2;
        if (game.audioEnabled != 0) PlatformAudioTone(78 + game.comboCount / 5, 150, 22, 2);
    }
}

F64 RunComboMultiplier() {
    if (game.comboCount >= 30) return 2.5;
    if (game.comboCount >= 20) return 2.0;
    if (game.comboCount >= 10) return 1.5;
    if (game.comboCount >= 5) return 1.25;
    return 1.0;
}

I64 RunEliteBounty(I64 eliteVariant) {
    if (eliteVariant == 0) return 8;
    if (eliteVariant == 1) return 10;
    return 12;
}

U0 RunRegisterEnemyKill(I64 slot) {
    I64 elite = enemies[slot].elite;
    RunComboKill(elite);
    RunContractEvent(1, 1);
    if (elite != 0) {
        game.eliteKills += 1;
        game.coins += RunEliteBounty(enemies[slot].eliteVariant) + passives[4].level;
        game.xp += 1.0;
        RunContractEvent(2, 1);
    }
    game.runScore += (I64)((35 + RunThreatTier() * 12) * RunComboMultiplier());
}

U0 RunRegisterCrystal() {
    game.crystalsCollected += 1;
    game.runScore += 12;
    RunContractEvent(3, 1);
}

U0 RunRegisterChest() {
    game.chestsOpened += 1;
    game.runScore += 80;
    RunContractEvent(6, 1);
    RunCheckAchievements();
}

U0 RunRegisterBoss() {
    game.runScore += 500 + game.bossesDefeated * 100;
    game.coins += 5 + passives[4].level;
    RunContractEvent(5, 1);
    RunCheckAchievements();
}

U0 RunRegisterDamage(F64 amount) {
    if (amount <= 0.0) return;
    game.damageTaken += amount;
    game.runScore -= (I64)(amount * 0.5);
    if (game.runScore < 0) game.runScore = 0;
}

I64 RunScoreRank() {
    I64 score = game.runScore;
    if (score >= 18000) return 5;
    if (score >= 11500) return 4;
    if (score >= 7000) return 3;
    if (score >= 3500) return 2;
    if (score >= 1200) return 1;
    return 0;
}

U0 RunFinalize() {
    if (game.runFinalized != 0) return;
    game.runScore += game.kills * 10;
    game.runScore += (I64)(game.elapsed * 8.0);
    game.runScore += game.eliteKills * 90;
    game.runScore += game.bossesDefeated * 240;
    game.runRank = RunScoreRank();
    game.runReward = 8 + game.runRank * 6;
    game.runReward += game.bossesDefeated * 4;
    game.runReward += game.eliteKills / 3;
    game.coins += game.runReward + passives[4].level;
    game.runFinalized = 1;
    game.runResultWait = 1.0;
    if (game.audioEnabled != 0) {
        PlatformAudioTone(60 + game.runRank * 4, 180, 24, 1);
        PlatformAudioTone(67 + game.runRank * 4, 290, 20, 0);
    }
}

U0 RunThreatUpdate() {
    I64 tier = RunThreatTier();
    while (game.pressureTier < tier) {
        game.pressureTier += 1;
        game.coins += 2 + game.pressureTier * 2 + passives[4].level;
        game.xp += 0.5;
        game.runScore += 120 + game.pressureTier * 40;
        game.waveBannerWait = 3.2;
        if (game.audioEnabled != 0) {
            PlatformAudioTone(52 + game.pressureTier * 3, 190, 22, 1);
            PlatformAudioTone(64 + game.pressureTier * 3, 260, 18, 0);
        }
    }
}

U0 RunProgressionUpdate(F64 delta) {
    if (game.eliteFlashWait > 0.0) {
        game.eliteFlashWait -= delta;
        if (game.eliteFlashWait < 0.0) game.eliteFlashWait = 0.0;
    }
    if (game.waveBannerWait > 0.0) {
        game.waveBannerWait -= delta;
        if (game.waveBannerWait < 0.0) game.waveBannerWait = 0.0;
    }
    if (game.runResultWait > 0.0) {
        game.runResultWait -= delta;
        if (game.runResultWait < 0.0) game.runResultWait = 0.0;
    }
    if (game.comboBannerWait > 0.0) {
        game.comboBannerWait -= delta;
        if (game.comboBannerWait < 0.0) game.comboBannerWait = 0.0;
    }
    if (game.achievementBannerWait > 0.0) {
        game.achievementBannerWait -= delta;
        if (game.achievementBannerWait < 0.0) game.achievementBannerWait = 0.0;
    }
    RunThreatUpdate();
    RunComboUpdate(delta);
    RunContractUpdate(delta);
    RunCheckAchievements();
}

U0 RunProgressionReset() {
    game.comboCount = 0;
    game.bestCombo = 0;
    game.comboWait = 0.0;
    game.comboBannerWait = 0.0;
    game.eliteKills = 0;
    game.contractType = 0;
    game.contractTarget = 0.0;
    game.contractProgress = 0.0;
    game.contractStage = 0;
    game.contractComplete = 0;
    game.contractReward = 0;
    game.contractWait = 0.0;
    game.contractBannerWait = 0.0;
    game.achievementMask = 0;
    game.achievementBannerId = 0;
    game.achievementBannerWait = 0.0;
    game.runScore = 0;
    game.crystalsCollected = 0;
    game.chestsOpened = 0;
    game.damageTaken = 0.0;
    game.damageDealt = 0.0;
    game.eliteFlashWait = 0.0;
    game.eliteFlashX = 0.0;
    game.eliteFlashY = 0.0;
    game.runResultWait = 0.0;
    game.waveBannerWait = 0.0;
    game.pressureTier = 0;
    game.runFinalized = 0;
    game.runRank = 0;
    game.runReward = 0;
    game.elitePulseCount = 0;
    RunContractStart();
}
