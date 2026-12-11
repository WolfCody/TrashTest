from __future__ import annotations

import unittest

from verify_aiwnios_android_wx import has_define


class AiwniosAndroidWxVerifierTests(unittest.TestCase):
    def test_accepts_standard_and_indented_define_directives(self) -> None:
        source = """
#define STANDARD_SWITCH 1
#  define ANDROID_SWITCH 1
    #   define SPACED_SWITCH (A || B)
"""
        self.assertTrue(has_define(source, "STANDARD_SWITCH", "1"))
        self.assertTrue(has_define(source, "ANDROID_SWITCH", "1"))
        self.assertTrue(has_define(source, "SPACED_SWITCH", "(A || B)"))

    def test_rejects_comments_and_wrong_macro_values(self) -> None:
        source = """
// #define COMMENTED_SWITCH 1
#define ANDROID_SWITCH 0
"""
        self.assertFalse(has_define(source, "COMMENTED_SWITCH", "1"))
        self.assertFalse(has_define(source, "ANDROID_SWITCH", "1"))

    def test_macro_name_without_value_is_supported(self) -> None:
        self.assertTrue(has_define("#  define ENABLE_FEATURE\n", "ENABLE_FEATURE"))


if __name__ == "__main__":
    unittest.main()
