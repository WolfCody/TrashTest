#include <assert.h>
#include <stdint.h>
#include <stdio.h>

/* Include the exact generated translation unit so the test exercises the
 * same transpiled game code that the Android APK links. */
static int audio_tone_calls = 0;
#include "../app/build/generated/holyc/game.c"

void HC_Print(const char *message) { (void)message; }
int64_t PlatformStart(void) { return 1; }
void PlatformShutdown(void) {}
void PlatformAudioTone(int64_t note, int64_t duration, int64_t volume, int64_t waveform)
{
    (void)note; (void)duration; (void)volume; (void)waveform;
    audio_tone_calls++;
}
void PlatformPresent(void) {}
double PlatformWidth(void) { return 480.0; }
double PlatformHeight(void) { return 800.0; }
int64_t PlatformTicksMs(void) { return 0; }
int64_t PlatformPollEvent(int64_t *kind, int64_t *pointer, double *x, double *y)
{
    (void)kind; (void)pointer; (void)x; (void)y;
    return 0;
}
void PlatformClear(uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    (void)r; (void)g; (void)b; (void)a;
}
void PlatformRect(double x, double y, double w, double h,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    (void)x; (void)y; (void)w; (void)h; (void)r; (void)g; (void)b; (void)a;
}
void PlatformLine(double x1, double y1, double x2, double y2,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    (void)x1; (void)y1; (void)x2; (void)y2; (void)r; (void)g; (void)b; (void)a;
}

int main(void)
{
    int evolution_index = 0;
    GameInit();
    assert(game.level == 1);
    assert(game.hp == 100.0);
    assert(weapons[0].level == 1);

    /* The basic auto-weapon must kill a nearby enemy and award XP/coins. */
    GameReset();
    game.spawnWait = 1000.0;
    game.attackWait = 0.0;
    SpawnEnemy(1.0, 0.0, 10.0);
    enemies[0].x = 10.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 1.0;
    enemies[0].speed = 0.0;
    GameUpdate(0.016);
    assert(game.kills == 1);
    assert(game.coins == 1);
    assert(game.xp == 1.0);

    /* Chest pickup is proximity-based and grants a weapon plus currency. */
    GameReset();
    SpawnChest(0.0, 0.0);
    UpdateChests();
    assert(chests[0].alive == 0);
    assert(game.coins >= 8);
    assert(weapons[1].level + weapons[2].level + weapons[3].level +
           weapons[4].level + weapons[5].level + weapons[6].level +
           weapons[7].level >= 1);

    /* The merchant appears on schedule at the configured first visit time. */
    GameReset();
    game.elapsed = 85.0;
    UpdateMerchant(0.016);
    assert(merchant.alive == 1);
    assert(merchant.life > 0.0);

    /* The trader sprite itself is tappable, not just the HUD affordance. */
    GameReset();
    game.coins = 100;
    merchant.alive = 1;
    merchant.x = 90.0;
    merchant.y = 0.0;
    GameHandleInput(1, -1,
        game.screenW * 0.5 + merchant.x - game.player.x,
        game.screenH * 0.5 + merchant.y - game.player.y);
    assert(game.shopOpen == 1);

    /* The HUD hitbox matches the visible SHOP button and an offer can be bought. */
    GameReset();
    game.coins = 100;
    merchant.alive = 1;
    merchant.x = 90.0;
    merchant.y = 0.0;
    GameHandleInput(1, -1, game.screenW - 12.0, 60.0);
    assert(game.shopOpen == 0);
    GameHandleInput(1, -1, game.screenW - 64.0, 64.0);
    assert(game.shopOpen == 1);
    GameHandleInput(1, -1, 50.0, 500.0);
    assert(game.shopOpen == 0);
    assert(game.coins < 100);
    assert(weapons[1].level == 1);

    /* Void Lance pierces two separated enemies without being consumed. */
    GameReset();
    game.spawnWait = 1000.0;
    game.attackWait = 1000.0;
    game.audioEnabled = 0;
    enemies[0].alive = 1;
    enemies[0].x = 43.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 50.0;
    enemies[0].speed = 0.0;
    enemies[1].alive = 1;
    enemies[1].x = 129.0;
    enemies[1].y = 0.0;
    enemies[1].hp = 50.0;
    enemies[1].speed = 0.0;
    FireSpark(100.0, 0.0, 430.0, 8, 7);
    GameUpdate(0.10);
    assert(sparks[0].alive == 1);
    assert(sparks[0].pierce == 2);
    assert(enemies[0].hp == 43.0);
    GameUpdate(0.10);
    assert(sparks[0].alive == 1);
    assert(sparks[0].pierce == 1);
    assert(enemies[1].hp == 43.0);

    /* The normal Scrap Bolt keeps its original single-hit behavior. */
    GameReset();
    game.spawnWait = 1000.0;
    game.attackWait = 1000.0;
    game.audioEnabled = 0;
    enemies[0].alive = 1;
    enemies[0].x = 43.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 50.0;
    enemies[0].speed = 0.0;
    FireSpark(100.0, 0.0, 430.0, 0, 7);
    GameUpdate(0.10);
    assert(sparks[0].alive == 0);
    assert(enemies[0].hp == 43.0);

    /* Area weapons share the real collision/damage path with boss rewards. */
    GameReset();
    SpawnEnemy(1.0, 0.0, 25.0);
    enemies[0].x = 25.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 1.0;
    ApplyAreaDamage(70.0, 3, 0);
    assert(game.kills == 1);
    boss.alive = 1;
    boss.x = 0.0;
    boss.y = 0.0;
    boss.hp = 1.0;
    boss.maxHp = 20.0;
    ApplyAreaDamage(70.0, 3, 1);
    assert(boss.alive == 0);
    assert(game.bossesDefeated == 1);
    assert(game.coins >= 14);

    /* Frost Nova is gameplay damage plus a timed movement slow. */
    GameReset();
    SpawnEnemy(1.0, 0.0, 40.0);
    enemies[0].x = 40.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 20.0;
    enemies[0].speed = 80.0;
    ApplyFrostNova(90.0, 3, 2.5, 0);
    assert(enemies[0].hp == 17.0);
    assert(enemies[0].slowWait == 2.5);
    assert(game.frostFlashWait > 0.0);

    /* Meteor Strike hits a cluster around the selected target point. */
    GameReset();
    SpawnEnemy(1.0, 0.0, 80.0);
    SpawnEnemy(1.0, 0.0, 110.0);
    enemies[0].x = 80.0; enemies[0].y = 0.0; enemies[0].hp = 1.0;
    enemies[1].x = 110.0; enemies[1].y = 0.0; enemies[1].hp = 1.0;
    ApplyMeteorDamage(80.0, 0.0, 70.0, 4, 0);
    assert(game.kills == 2);
    assert(game.meteorFlashWait > 0.0);
    assert(game.meteorX == 80.0 && game.meteorY == 0.0);

    /* Thunder Chain hits its initial target and jumps to two distinct enemies. */
    GameReset();
    SpawnEnemy(1.0, 0.0, 50.0);
    SpawnEnemy(1.0, 0.0, 150.0);
    SpawnEnemy(1.0, 0.0, 250.0);
    enemies[0].x = 50.0; enemies[0].y = 0.0; enemies[0].hp = 1.0;
    enemies[1].x = 150.0; enemies[1].y = 0.0; enemies[1].hp = 1.0;
    enemies[2].x = 250.0; enemies[2].y = 0.0; enemies[2].hp = 1.0;
    ApplyChainStrike(50.0, 0.0, 3, 2);
    assert(game.kills == 3);
    assert(chainPointCount == 3);
    assert(game.chainFlashWait > 0.0);

    /* A level-5 weapon plus its paired level-2 passive evolves at the next chest. */
    GameReset();
    weapons[1].level = 5;
    passives[0].level = 2;
    SpawnChest(0.0, 0.0);
    UpdateChests();
    assert(weapons[1].evolved == 1);
    assert(game.evolutionCount == 1);
    assert(game.chestBannerState == 101);

    /* All eight recipes can evolve through successive treasure pickups. */
    GameReset();
    game.audioEnabled = 0;
    evolution_index = 1;
    while (evolution_index < 9) {
        weapons[evolution_index].level = 5;
        evolution_index++;
    }
    evolution_index = 0;
    while (evolution_index < 5) {
        passives[evolution_index].level = 2;
        evolution_index++;
    }
    evolution_index = 0;
    while (evolution_index < 8) {
        SpawnChest(0.0, 0.0);
        UpdateChests();
        evolution_index++;
    }
    evolution_index = 1;
    while (evolution_index < 9) {
        assert(weapons[evolution_index].evolved == 1);
        evolution_index++;
    }
    assert(game.evolutionCount == 8);

    /* A nearly-complete recipe is not enough to evolve a weapon. */
    GameReset();
    weapons[1].level = 5;
    passives[0].level = 1;
    SpawnChest(0.0, 0.0);
    UpdateChests();
    assert(weapons[1].evolved == 0);
    assert(game.evolutionCount == 0);

    /* Singularity upgrades Void Lance pierce without changing base projectiles. */
    GameReset();
    game.audioEnabled = 0;
    weapons[8].evolved = 1;
    FireSpark(100.0, 0.0, 430.0, 8, 9);
    assert(sparks[0].pierce == 8);
    GameReset();
    game.audioEnabled = 0;
    FireSpark(100.0, 0.0, 430.0, 8, 9);
    assert(sparks[0].pierce == 3);

    /* Shop pause freezes simulation time and cannot advance the world. */
    GameReset();
    game.elapsed = 42.0;
    game.shopOpen = 1;
    GameUpdate(0.5);
    assert(game.elapsed == 42.0);

    /* Timed boss encounter must spawn without requiring a screen interaction. */
    GameReset();
    game.elapsed = 60.0;
    GameUpdate(0.01);
    assert(boss.alive == 1);

    /* The HolyC sequencer emits the original four-bar motif through the
     * abstract platform tone API, and gameplay SFX use the same API. */
    GameReset();
    game.musicWait = 0.0;
    GameUpdate(0.05);
    assert(game.musicStep == 1);
    assert(audio_tone_calls >= 5);
    int previous_audio_calls = audio_tone_calls;
    PlaySfx(5);
    assert(audio_tone_calls >= previous_audio_calls + 3);
    previous_audio_calls = audio_tone_calls;
    game.audioEnabled = 0;
    PlaySfx(9);
    assert(audio_tone_calls == previous_audio_calls);

    /* Passive survival perks alter player defense, movement, pickup radius,
     * regeneration and reward economy using the live game-state functions. */
    GameReset();
    game.hp = 100.0;
    GrantPassive(0);
    ApplyPlayerDamage(20.0);
    assert(game.hp == 82.0);
    GrantPassive(0);
    GrantPassive(0);
    GrantPassive(0);
    GrantPassive(0);
    assert(passives[0].level == 5);

    GameReset();
    double base_speed = PassiveMoveSpeed();
    double base_pickup = ExperiencePickupRadius();
    GrantPassive(1);
    GrantPassive(2);
    assert(PassiveMoveSpeed() > base_speed);
    assert(ExperiencePickupRadius() > base_pickup);

    GameReset();
    game.hp = 50.0;
    GrantPassive(3);
    passives[3].wait = 0.0;
    UpdatePassives(0.016);
    assert(game.hp > 50.0);

    GameReset();
    GrantPassive(4);
    AwardCoins(3);
    assert(game.coins == 4);

    /* The trader can sell a passive upgrade and validates its level. */
    GameReset();
    game.coins = 100;
    game.shopOpen = 1;
    game.shopOffer2 = 9;
    game.shopPrice2 = 14;
    PurchaseShopOffer(2);
    assert(passives[0].level == 1);
    assert(game.coins == 86);
    assert(game.shopOpen == 0);

    /* Run Director: elite kills feed both the general kill order and the
     * specialist elite order, while combo streaks update score and rewards. */
    GameReset();
    assert(game.contractType == 1);
    assert(game.contractTarget == 12.0);
    enemies[0].elite = 1;
    int coins_before_elite = game.coins;
    RunRegisterEnemyKill(0);
    assert(game.eliteKills == 1);
    assert(game.comboCount == 2);
    assert(game.bestCombo == 2);
    assert(game.coins >= coins_before_elite + 4);
    RunRegisterEnemyKill(1);
    assert(game.comboCount == 3);
    assert(game.contractProgress == 2.0);

    /* Orders pay once, show the completion state, then rotate to the next
     * objective without carrying old progress forward. */
    GameReset();
    int64_t order_coins_before = game.coins;
    RunContractEvent(1, 5);
    assert(game.contractProgress == 5.0);
    RunContractEvent(1, 7);
    assert(game.contractComplete == 1);
    assert(game.contractProgress == game.contractTarget);
    assert(game.coins > order_coins_before);
    RunContractUpdate(5.1);
    assert(game.contractStage == 2);
    assert(game.contractType == 2);
    assert(game.contractProgress == 0.0);
    assert(game.contractComplete == 0);

    /* Survival orders advance on active simulation time and complete at the
     * target, independent of enemy kills or pickups. */
    GameReset();
    game.contractType = 4;
    game.contractTarget = 2.0;
    game.contractProgress = 0.0;
    RunContractUpdate(1.0);
    assert(game.contractComplete == 0);
    RunContractUpdate(1.1);
    assert(game.contractComplete == 1);

    /* Threat ramps are deterministic and remain clamped to the spawn bounds. */
    GameReset();
    game.elapsed = 250.0;
    assert(RunThreatTier() == 2);
    assert(RunThreatScale() > 1.0);
    assert(RunSpawnPeriod() >= 0.20 && RunSpawnPeriod() <= 0.92);
    assert(RunEliteChance() >= 0.075 && RunEliteChance() <= 0.23);

    /* Threat tiers reward each transition exactly once and feed the
     * pressure indicator used by the run HUD. */
    GameReset();
    game.elapsed = 120.0;
    int wave_coins = game.coins;
    RunThreatUpdate();
    assert(game.pressureTier == 1);
    assert(game.waveBannerWait > 0.0);
    assert(game.coins > wave_coins);
    wave_coins = game.coins;
    RunThreatUpdate();
    assert(game.coins == wave_coins);
    assert(game.pressureTier == 1);

    /* Elite affixes have distinct bounty values and combo multipliers. */
    game.comboCount = 4;
    assert(RunComboMultiplier() == 1.0);
    game.comboCount = 5;
    assert(RunComboMultiplier() == 1.25);
    game.comboCount = 20;
    assert(RunComboMultiplier() == 2.0);
    assert(RunEliteBounty(0) == 8);
    assert(RunEliteBounty(1) == 10);
    assert(RunEliteBounty(2) == 12);

    /* The elite Hexer periodically emits a damaging pulse when the
     * player approaches; the same event is reflected in the run state. */
    GameReset();
    game.spawnWait = 1000.0;
    game.attackWait = 1000.0;
    game.audioEnabled = 0;
    enemies[0].alive = 1;
    enemies[0].elite = 1;
    enemies[0].eliteVariant = 2;
    enemies[0].elitePulseWait = 0.0;
    enemies[0].x = 80.0;
    enemies[0].y = 0.0;
    enemies[0].hp = 1000.0;
    enemies[0].speed = 0.0;
    double pulse_hp_before = game.hp;
    GameUpdate(0.016);
    assert(game.hp < pulse_hp_before);
    assert(game.elitePulseCount == 1);
    assert(game.eliteFlashWait > 0.0);
    assert(game.damageTaken > 0.0);

    /* Achievement flags are awarded once, and the final score is settled
     * exactly once with a rank-based run bonus. */
    GameReset();
    game.kills = 25;
    RunCheckAchievements();
    assert((game.achievementMask & 3) == 3);
    int achievement_coins = game.coins;
    RunCheckAchievements();
    assert(game.coins == achievement_coins);
    game.runScore = 7200;
    RunFinalize();
    assert(game.runFinalized == 1);
    assert(game.runRank == 3);
    assert(game.runReward >= 26);
    int finalized_coins = game.coins;
    RunFinalize();
    assert(game.coins == finalized_coins);

    puts("Native HolyC gameplay and audio-sequencer smoke test passed.");
    return 0;
}
