from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
JAVA_ROOT = ROOT / "app/src/main/java/com/wolfcody/trashsurvivors"


class AndroidBootstrapTests(unittest.TestCase):
    def test_bootstrap_activity_is_the_only_launcher_activity(self):
        manifest = (ROOT / "app/src/main/AndroidManifest.xml").read_text(encoding="utf-8")
        self.assertIn('android:name=".AiwniosBootstrapActivity"', manifest)
        self.assertIn('android:name=".MainActivity"', manifest)
        self.assertIn('android:exported="true"', manifest)
        self.assertIn('android:exported="false"', manifest)
        bootstrap_block = manifest.split('android:name=".AiwniosBootstrapActivity"', 1)[1]
        self.assertIn("android.intent.action.MAIN", bootstrap_block)
        self.assertIn("android.intent.category.LAUNCHER", bootstrap_block)
        main_block = manifest.split('android:name=".MainActivity"', 1)[1].split("/>", 1)[0]
        self.assertNotIn("android.intent.action.MAIN", main_block)

    def test_runtime_assets_are_installed_off_main_thread_before_sdl_starts(self):
        bootstrap = (JAVA_ROOT / "AiwniosBootstrapActivity.java").read_text(encoding="utf-8")
        main = (JAVA_ROOT / "MainActivity.java").read_text(encoding="utf-8")
        submit = bootstrap.index("INSTALL_EXECUTOR.execute")
        install = bootstrap.index("AiwniosAssetInstaller.install(getApplicationContext())")
        post = bootstrap.index("mainThread.post", install)
        launch = bootstrap.index("launchGame();", post)
        start_activity = bootstrap.index("startActivity(intent)", launch)
        failure_catch = bootstrap.index("catch (Exception error)")
        failure_screen = bootstrap.index("showFailure(error)", failure_catch)
        self.assertLess(submit, install)
        self.assertLess(install, post)
        self.assertLess(post, launch)
        self.assertLess(launch, start_activity)
        self.assertLess(failure_catch, failure_screen)
        self.assertNotIn("AiwniosAssetInstaller.install", main)
        self.assertIn("super.onCreate(savedInstanceState)", main)
        self.assertIn("showPreparing()", bootstrap)

    def test_failed_asset_install_does_not_start_sdl(self):
        bootstrap = (JAVA_ROOT / "AiwniosBootstrapActivity.java").read_text(encoding="utf-8")
        failure_block = bootstrap.split("catch (Exception error)", 1)[1]
        failure_block = failure_block.split("\n    }\n", 1)[0]
        self.assertIn("showFailure(error)", failure_block)
        self.assertNotIn("launchGame()", failure_block)
        self.assertIn("The SDL/HolyC runtime was not started", bootstrap)

    def test_aiwnios_android_startup_markers_are_injected_at_runtime_boundaries(self):
        embed = (ROOT / "scripts/apply_aiwnios_android_embed.py").read_text(encoding="utf-8")
        for marker in (
            "aiwnios_main_enter",
            "aiwnios_args_parsed",
            "aiwnios_t_drive_resolved",
            "aiwnios_boot_enter",
            "aiwnios_boot_return",
            "aiwnios_exit_requested",
            "aiwnios_main_return",
        ):
            with self.subTest(marker=marker):
                self.assertIn(marker, embed)

    def test_dual_map_memory_failures_report_the_failing_syscall(self):
        wx = (ROOT / "scripts/apply_aiwnios_android_wx.py").read_text(encoding="utf-8")
        verifier = (ROOT / "scripts/verify_aiwnios_android_wx.py").read_text(encoding="utf-8")
        for marker in ("memfd_create_exec", "ftruncate", "mmap_rw_alias", "mmap_rx_alias"):
            with self.subTest(marker=marker):
                self.assertIn(marker, wx)
                self.assertIn(marker, verifier)
        self.assertIn("AIWN_ANDROID_WX_LOG", wx)


if __name__ == "__main__":
    unittest.main()
