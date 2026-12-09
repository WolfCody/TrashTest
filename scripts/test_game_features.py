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

    def test_auto_attack_can_target_and_damage_boss(self) -> None:
        self.assertIn("I64 targetBoss = 0", self.game)
        self.assertIn("targetX = boss.x", self.game)
        self.assertIn("boss.hp -= (F64)game.damage", self.game)
        self.assertIn("U0 DefeatBoss()", self.game)

    def test_boss_reward_and_defeat_feedback_exist(self) -> None:
        self.assertIn("game.bossesDefeated += 1", self.game)
        self.assertIn("while (drop < 8)", self.game)
        self.assertIn('DrawText("BOSS DEFEATED"', self.render)

    def test_jack_player_sprite_is_drawn_from_holyc_primitives(self) -> None:
        self.assertIn("U0 DrawJackPlayer", self.render)
        self.assertIn("DrawTriangleOutline", self.render)
        self.assertIn("DrawJackPlayer(centerX, centerY)", self.render)
        self.assertIn("190, 30, 58", self.render)
        self.assertIn("255, 105, 112", self.render)

    def test_all_gameplay_and_sprite_sources_transpile_together(self) -> None:
        generated = transpile(self.all_source)
        self.assertIn("typedef struct BossState", generated)
        self.assertIn("void SpawnBoss(void);", generated)
        self.assertIn("void DrawJackPlayer(double centerX, double centerY);", generated)
        self.assertIn("boss.hp -= (double)game.damage", generated)


if __name__ == "__main__":
    unittest.main()
