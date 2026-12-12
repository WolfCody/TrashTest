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

    def test_else_if_is_preserved_as_control_flow(self):
        source = """
U0 Choose(I64 phase) {
    if (phase == 0) Start();
    else if (phase == 1) Continue();
    else Stop();
}
"""
        output = transpile(source)
        self.assertEqual(output.count("else if"), 1)
        self.assertIn("else if (phase == 1) Continue();", output)

    def test_holyc_math_names_map_to_host_math_only_in_transpiled_output(self):
        source = """
F64 Distance(F64 x, F64 y) {
    return Sqrt(x * x + y * y) + Cos(x) + Sin(y) + Arg(y, x) + Floor(x);
}
"""
        generated = transpile(source)
        for name in ("sqrt(", "cos(", "sin(", "atan2(", "floor("):
            self.assertIn(name, generated)
        self.assertNotIn("Sqrt(", generated)
        self.assertNotIn("Cos(", generated)

    def test_import_declarations_become_host_c_prototypes(self):
        source = """
import I64 PlatformStart();
import U0 PlatformShutdown();
import F64 PlatformWidth();
import I64 PlatformPollEvent(I64 *kind, F64 *x);
"""
        generated = transpile(source)

        self.assertIn("int64_t PlatformStart(void);", generated)
        self.assertIn("void PlatformShutdown(void);", generated)
        self.assertIn("double PlatformWidth(void);", generated)
        self.assertIn("int64_t PlatformPollEvent(int64_t *kind, double *x);", generated)
        self.assertNotIn("import ", generated)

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
