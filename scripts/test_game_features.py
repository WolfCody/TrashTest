from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
sys.path.insert(0, str(Path(__file__).resolve().parent))

from holyc_transpile import transpile


class HolyCGameFeatureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.types = (SRC / "00_types.HC").read_text(encoding="utf-8")
        cls.game = (SRC / "20_game.HC").read_text(encoding="utf-8")
        cls.render = (SRC / "30_render.HC").read_text(encoding="utf-8")
        cls.native_smoke = (ROOT / "scripts" / "native_game_smoke.c").read_text(encoding="utf-8")
        cls.all_source = "\n\n".join(
            path.read_text(encoding="utf-8")
            for path in sorted(SRC.rglob("*.HC"))
        )

    def test_boss_state_is_native_holyc_data(self) -> None:
        self.assertIn("class BossState", self.types)
        for field in ("hp", "maxHp", "speed", "attackPeriod", "pulseRadius", "enraged"):
            self.assertIn(field, self.types)

    def test_three_boss_archetypes_are_defined(self) -> None:
        self.assertIn("boss.type = game.bossesDefeated % 3", self.game)
        for name in ("SCRAP TITAN", "ASH STALKER", "IRON WARDEN"):
            self.assertIn(name, self.render)

    def test_boss_encounter_has_warning_enrage_and_repeating_schedule(self) -> None:
        self.assertIn("game.bossNextTime = 60.0", self.game)
        self.assertIn("game.elapsed >= game.bossNextTime", self.game)
        self.assertIn("boss.hp <= boss.maxHp * 0.5", self.game)
        self.assertIn("boss.pulseRadius += 205.0 * delta", self.game)
        self.assertIn("game.bossNextTime = game.elapsed + 75.0", self.game)

    def test_boss_defeat_creates_treasure_and_rewards(self) -> None:
        self.assertIn("U0 DefeatBoss()", self.game)
        self.assertIn("SpawnChest(boss.x, boss.y)", self.game)
        self.assertIn("game.bossesDefeated += 1", self.game)
        self.assertIn("AwardCoins(14);", self.game)
        self.assertIn("while (drop < 8)", self.game)

    def test_nine_weapon_types_have_distinct_combat_paths(self) -> None:
        self.assertIn("WeaponState weapons[9]", self.game)
        self.assertIn("FireSpark(targetX, targetY, 430.0, 8", self.game)
        self.assertIn("sparks[slot].pierce = 0;", self.game)
        self.assertIn("if (weaponType == 8) {", self.game)
        self.assertIn("sparks[slot].pierce = 3;", self.game)
        self.assertIn("if (weapons[8].evolved != 0) sparks[slot].pierce = 8;", self.game)
        self.assertIn("weapons[8].level > 0", self.game)
        self.assertIn("FireSpark(targetX, targetY, 560.0, 0, game.damage)", self.game)
        self.assertIn("F64 orbitRadius = 48.0", self.game)
        self.assertIn("F64 arcRadius = 128.0", self.game)
        self.assertIn("FireSparkAngle(angle + offset", self.game)
        self.assertIn("F64 flameRadius = 86.0", self.game)
        self.assertIn("U0 ApplyFrostNova(", self.game)
        self.assertIn("U0 ApplyMeteorDamage(", self.game)
        self.assertIn("U0 ApplyChainStrike(", self.game)
        self.assertIn("enemySpeed = enemySpeed * 0.42", self.game)
        for name in ("BOLT", "ORB", "ARC", "SHARD", "FLAME", "FROST", "MET", "ZAP", "VOID"):
            self.assertIn(f'DrawText("{name}"', self.render)

    def test_weapon_evolutions_require_max_weapon_and_paired_passive(self) -> None:
        self.assertIn("I64 WeaponEvolutionPassive(I64 weaponId)", self.game)
        self.assertIn("I64 TryWeaponEvolution()", self.game)
        self.assertIn("weapons[weaponId].level >= 5", self.game)
        self.assertIn("passives[passiveId].level >= 2", self.game)
        self.assertIn("weapons[weaponId].evolved = 1", self.game)
        self.assertIn("I64 evolutionCount;", self.types)
        self.assertIn("game.evolutionCount >= 1", (SRC / "15_run_director.HC").read_text(encoding="utf-8"))
        self.assertIn("game.chestBannerState = 100 + weaponId", self.game)
        self.assertIn("weapons[8].evolved != 0) sparks[slot].pierce = 8", self.game)
        self.assertIn("WEAPON EVOLVED", self.render)
        self.assertIn("SINGULARITY", self.render)
        self.assertIn("assert(game.chestBannerState == 101);", self.native_smoke)

    def test_frost_meteor_and_chain_weapons_have_real_effects(self) -> None:
        self.assertIn("enemies[i].slowWait = slowSeconds", self.game)
        self.assertIn("enemySpeed = enemySpeed * 0.42", self.game)
        self.assertIn("DistanceSquared(targetX, targetY", self.game)
        self.assertIn("while (jump < maxJumps && chainPointCount < 9)", self.game)
        self.assertIn("chainVisited[best] = 1", self.game)
        self.assertIn("game.frostFlashWait", self.game)
        self.assertIn("game.meteorFlashWait", self.game)
        self.assertIn("game.chainFlashWait", self.game)

    def test_weapon_upgrades_are_bounded(self) -> None:
        self.assertIn("if (weapons[weaponId].level < 5)", self.game)
        self.assertIn("weapons[weaponId].level += 1", self.game)
        self.assertIn("weapons[7].level > 0", self.game)
        self.assertIn("weaponId < 0 || weaponId >= 9", self.game)

    def test_five_passive_survival_perks_have_distinct_effects(self) -> None:
        self.assertIn("PassiveState passives[5]", self.game)
        self.assertIn("U0 GrantPassive(I64 passiveId)", self.game)
        self.assertIn("return game.moveSpeed + (F64)passives[1].level * 14.0", self.game)
        self.assertIn("return 30.0 + (F64)passives[2].level * 24.0", self.game)
        self.assertIn("F64 reduction = (F64)passives[0].level * 0.10", self.game)
        self.assertIn("game.hp + 3.0 + (F64)passives[3].level * 2.0", self.game)
        self.assertIn("game.coins += amount + passives[4].level", self.game)
        for label in ("SHLD", "SWFT", "MAG", "REGEN", "FORT"):
            self.assertIn(f'DrawText("{label}"', self.render)
        for item in range(9, 14):
            self.assertIn(f"item == {item}", self.render)

    def test_trader_rotates_passive_perks_alongside_existing_offers(self) -> None:
        self.assertIn("game.shopOffer2 = 8 + game.merchantVisits % 6", self.game)
        self.assertIn("item >= 9 && item <= 13", self.game)
        self.assertIn("GrantPassive(item - 9)", self.game)
        self.assertIn("game.shieldFlashWait", self.render)

    def test_chests_spawn_from_bosses_and_timer_and_auto_open(self) -> None:
        self.assertIn("Chest chests[8]", self.game)
        self.assertIn("game.chestNextTime = 70.0", self.game)
        self.assertIn("SpawnChestNearPlayer", self.game)
        self.assertIn("U0 OpenChest(I64 slot)", self.game)
        self.assertIn("GrantWeapon(weaponId)", self.game)
        self.assertIn("U0 UpdateChests()", self.game)
        self.assertIn("Random01(randomSeed++) * 8.0", self.game)

    def test_trader_has_rotation_prices_and_purchase_validation(self) -> None:
        self.assertIn("U0 SpawnMerchant()", self.game)
        self.assertIn("U0 BuildShopOffers()", self.game)
        self.assertIn("U0 PurchaseShopOffer(I64 choice)", self.game)
        self.assertIn("if (game.coins < price) return", self.game)
        self.assertIn("game.shopOpen = 1", self.game)
        self.assertIn("DrawShop", self.render)

    def test_trader_can_be_opened_from_sprite_or_exact_hud_button(self) -> None:
        self.assertIn("merchantScreenX", self.game)
        self.assertIn("tappedMerchant != 0 || tappedShopButton != 0", self.game)
        self.assertIn("x <= game.screenW - 16.0", self.game)
        self.assertIn("y >= 50.0 && y <= 78.0", self.game)
        self.assertIn("UpdateMerchant(0.016)", self.native_smoke)
        self.assertIn('DrawText("SHOP"', self.render)

    def test_enemy_archetypes_have_distinct_stats_and_ai(self) -> None:
        self.assertIn("I64 kind;", self.types)
        self.assertIn("enemies[slot].kind = (I64)(Random01(randomSeed++) * 4.0)", self.game)
        self.assertIn("enemies[slot].speed *= 1.34", self.game)
        self.assertIn("enemies[slot].hp *= 2.65", self.game)
        self.assertIn("enemies[i].dashTime = 0.42", self.game)
        self.assertIn("Sin(game.elapsed * 4.2", self.game)
        self.assertIn("U0 DrawEnemySprite", self.render)
        self.assertIn("DrawEnemySprite(enemyScreenX", self.render)

    def test_enemy_kills_award_currency(self) -> None:
        self.assertIn("AwardCoins(1);", self.game)
        self.assertIn("DrawInt(game.coins", self.render)

    def test_jack_player_sprite_is_drawn_from_holyc_primitives(self) -> None:
        self.assertIn("U0 DrawJackPlayer", self.render)
        self.assertIn("DrawTriangleOutline", self.render)
        self.assertIn("DrawJackPlayer(centerX, centerY)", self.render)
        self.assertIn("190, 30, 58", self.render)
        self.assertIn("255, 105, 112", self.render)

    def test_game_uses_native_holyc_math_api_names(self) -> None:
        for name in ("Sqrt(", "Cos(", "Sin(", "Arg("):
            self.assertIn(name, self.game)
        for name in ("sqrt(", "cos(", "sin(", "atan2(", "fmod("):
            self.assertNotIn(name, self.game + self.render)
        self.assertIn("Floor(offsetX / spacing)", self.render)
        self.assertIn("Floor(offsetY / spacing)", self.render)

    def test_original_music_and_event_sounds_are_scheduled_in_holyc(self) -> None:
        self.assertIn("U0 MusicStep()", self.game)
        self.assertIn("U0 UpdateMusic(F64 delta)", self.game)
        self.assertIn("game.musicWait += 0.28846", self.game)
        self.assertIn("game.musicStep = (game.musicStep + 1) % 64", self.game)
        self.assertIn("if (boss.alive != 0 && step % 4 == 0)", self.game)
        self.assertIn("U0 PlaySfx(I64 eventId)", self.game)
        self.assertIn("PlatformAudioTone", self.game)
        self.assertIn("game.audioEnabled = 1", self.game)

    def test_run_director_contract_combo_elite_and_achievement_logic_is_native_holyc(self) -> None:
        director = (SRC / "15_run_director.HC").read_text(encoding="utf-8")
        for name in (
            "RunThreatTier", "RunThreatScale", "RunSpawnPeriod", "RunEliteChance",
            "RunPrepareEnemy", "RunContractTarget", "RunContractReward",
            "RunContractStart", "RunContractFinish", "RunContractEvent",
            "RunComboKill", "RunRegisterEnemyKill", "RunRegisterCrystal",
            "RunRegisterChest", "RunRegisterBoss", "RunCheckAchievements",
            "RunProgressionUpdate", "RunProgressionReset", "RunThreatUpdate",
        ):
            self.assertIn(name + "(", director)
        self.assertIn("enemies[slot].elite = 1", director)
        self.assertIn("game.contractComplete = 1", director)
        self.assertIn("game.comboCount += gain", director)
        self.assertIn("game.achievementMask = game.achievementMask | bit", director)
        self.assertIn("game.waveBannerWait = 3.2", director)
        self.assertIn("RunFinalize();", self.game)
        self.assertIn("RunEliteBounty(enemies[slot].eliteVariant)", director)
        self.assertIn("RunRegisterEnemyKill(j);", self.game)
        self.assertIn("RunRegisterCrystal();", self.game)
        self.assertIn("RunRegisterChest();", self.game)
        self.assertIn("RunRegisterBoss();", self.game)
        self.assertIn("RunProgressionUpdate(delta);", self.game)
        self.assertIn("DrawRunDirector();", self.render)
        self.assertIn("enemies[i].elite", self.render)

    def test_aiwnios_boot_entry_loads_game_sources_in_runtime_order(self) -> None:
        boot = (ROOT / "runtime" / "AiwniosGameBoot.HC").read_text(encoding="utf-8")
        expected = (
            "00_types.HC",
            "01_platform.HC",
            "10_primitives.HC",
            "15_run_director.HC",
            "20_game.HC",
            "30_render.HC",
            "90_launcher.HC",
            "99_entry.HC",
        )
        positions = [boot.index(name) for name in expected]
        self.assertEqual(positions, sorted(positions))
        self.assertIn('T:/TrashSurvivors/src/', boot)
        self.assertIn("GameMain(0, 0);", boot)

    def test_native_launcher_precedes_game_initialization(self) -> None:
        launcher = (SRC / "90_launcher.HC").read_text(encoding="utf-8")
        entry = (SRC / "99_entry.HC").read_text(encoding="utf-8")
        self.assertIn("I64 LauncherWaitForStart()", launcher)
        self.assertIn('DrawText("OFFLINE://HOLYC"', launcher)
        self.assertIn('DrawText("START GAME"', launcher)
        self.assertIn("DrawJackPlayer(centerX, screenH * 0.45)", launcher)
        self.assertIn("if (LauncherWaitForStart() == 0)", entry)
        self.assertLess(entry.index("LauncherWaitForStart()"), entry.index("GameInit();"))
        self.assertIn("PlatformShutdown();", entry)

    def test_all_gameplay_and_sprite_sources_transpile_together(self) -> None:
        generated = transpile(self.all_source)
        self.assertIn("typedef struct BossState", generated)
        self.assertIn("typedef struct WeaponState", generated)
        self.assertIn("void SpawnBoss(void);", generated)
        self.assertIn("void UpdateWeapons(double delta", generated)
        self.assertIn("void DrawJackPlayer(double centerX, double centerY);", generated)
        self.assertIn("boss.hp -= (double)sparks[i].damage", generated)
        self.assertIn("void DrawShop(void);", generated)
        self.assertIn("void MusicStep(void);", generated)
        self.assertIn("void UpdateMusic(double delta);", generated)
        self.assertIn("void PlaySfx(int64_t eventId);", generated)


if __name__ == "__main__":
    unittest.main()
