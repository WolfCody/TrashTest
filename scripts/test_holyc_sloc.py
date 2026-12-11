import tempfile
import unittest
from pathlib import Path

from holyc_sloc import (
    PLATFORM_BOUNDARY_PATHS,
    count_sloc,
    measure,
    production_sources,
    strip_comments_and_literals,
)


class HolyCSlocTests(unittest.TestCase):
    def test_comments_and_literals_are_not_counted_as_code(self):
        source = '''I64 Main() {
    // ignored comment
    "text // still a string";
    /* block
       comment */
    return 1;
}
'''
        self.assertEqual(count_sloc(source), 4)

    def test_comment_markers_inside_strings_are_preserved_as_literals(self):
        clean = strip_comments_and_literals('U0 Print() { "/* not a comment */"; }')
        self.assertIn("U0 Print()", clean)
        self.assertIn(";", clean)
        self.assertNotIn("not a comment", clean)

    def test_platform_boundary_is_explicit_and_not_in_gameplay_denominator(self):
        self.assertIn("app/src/main/cpp/sdl_bridge.c", PLATFORM_BOUNDARY_PATHS)
        self.assertIn(
            "app/src/main/java/com/wolfcody/trashsurvivors/AiwniosAssetInstaller.java",
            PLATFORM_BOUNDARY_PATHS,
        )
        self.assertIn("app/src/main/rust-audio/src/lib.rs", PLATFORM_BOUNDARY_PATHS)

    def test_unlisted_application_source_counts_as_non_holyc(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            hc = root / "src" / "game.HC"
            hc.parent.mkdir(parents=True)
            hc.write_text("U0 Game() { return; }\n", encoding="utf-8")

            bridge = root / "app/src/main/cpp/sdl_bridge.c"
            bridge.parent.mkdir(parents=True)
            bridge.write_text("void PlatformDraw(void) {}\n", encoding="utf-8")

            game_c = root / "app/src/main/cpp/game_rules.c"
            game_c.write_text("void SpawnEnemy(void) {}\n", encoding="utf-8")

            game_rust = root / "app/src/main/rust/game_rules.rs"
            game_rust.parent.mkdir(parents=True)
            game_rust.write_text("pub fn spawn_enemy() {}\n", encoding="utf-8")

            sources = production_sources(root)
            self.assertIn(bridge, sources["Platform boundary (excluded)"])
            self.assertIn(game_c, sources["Non-HolyC gameplay/runtime"])
            self.assertIn(game_rust, sources["Non-HolyC gameplay/runtime"])

    def test_current_gameplay_runtime_meets_the_75_percent_target(self):
        root = Path(__file__).resolve().parents[1]
        counts, _files = measure(root)
        total = counts["HolyC"] + counts["Non-HolyC gameplay/runtime"]
        self.assertGreater(total, 0)
        self.assertGreaterEqual(100.0 * counts["HolyC"] / total, 75.0)


if __name__ == "__main__":
    unittest.main()
