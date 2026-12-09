import unittest

from holyc_transpile import transpile


class HolyCTranspilerTests(unittest.TestCase):
    def test_holyc_types_classes_and_implicit_output(self):
        source = '''
class Position { I64 x; F64 y; U8 code; };
U0 Tick() { "READY"; }
U0 Start() { Tick; }
'''
        output = transpile(source)
        self.assertIn("typedef struct Position", output)
        self.assertIn("int64_t x;", output)
        self.assertIn("double y;", output)
        self.assertIn("uint8_t code;", output)
        self.assertIn('HC_Print("READY");', output)
        self.assertIn("Tick();", output)
        self.assertIn("void Start()", output)

    def test_string_literals_are_not_rewritten_inside_arguments(self):
        source = '''
U0 LogMessage(U8 *message) { }
U0 Start() { LogMessage("HELLO"); }
'''
        output = transpile(source)
        self.assertIn('LogMessage("HELLO");', output)
        self.assertNotIn('HC_Print(LogMessage', output)


if __name__ == "__main__":
    unittest.main()
