from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1]
BOOT = ROOT / "runtime" / "AiwniosGameBoot.HC"
RUST = ROOT / "app" / "src" / "main" / "rust-audio" / "src" / "lib.rs"
JAVA = ROOT / "app" / "src" / "main" / "java" / "com" / "wolfcody" / "trashsurvivors" / "AiwniosAssetInstaller.java"


class AiwniosAssetManifestTests(unittest.TestCase):
    def test_every_native_game_boot_source_is_required_by_both_android_validators(self):
        boot = BOOT.read_text(encoding="utf-8")
        rust = RUST.read_text(encoding="utf-8")
        java = JAVA.read_text(encoding="utf-8")
        sources = re.findall(
            r'#include\s+"T:/(TrashSurvivors/src/[^"]+)"',
            boot,
        )
        self.assertEqual(len(sources), 8, "the native boot must include all eight game modules")
        self.assertEqual(len(set(sources)), len(sources), "duplicate game source include")
        self.assertIn("AIWNIOS_GAME_SOURCE_PATHS.iter().copied()", rust)
        for source in sources:
            with self.subTest(source=source):
                self.assertIn(f'"{source}"', rust, "Rust T-drive validator omits a boot module")
                self.assertIn(f'"{source}"', java, "Java T-drive installer omits a boot module")


if __name__ == "__main__":
    unittest.main()
