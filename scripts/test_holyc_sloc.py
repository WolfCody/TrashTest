import unittest
from pathlib import Path

from holyc_sloc import count_sloc, measure, strip_comments_and_literals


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

    def test_current_production_source_meets_the_75_percent_target(self):
        root = Path(__file__).resolve().parents[1]
        counts, _files = measure(root)
        total = sum(counts.values())
        self.assertGreater(total, 0)
        self.assertGreaterEqual(100.0 * counts["HolyC"] / total, 75.0)


if __name__ == "__main__":
    unittest.main()
