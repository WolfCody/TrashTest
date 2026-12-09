#!/usr/bin/env python3
"""Guard the HolyC-only game source tree before transpilation."""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

COMMENT_OR_STRING = re.compile(
    r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'',
    re.DOTALL,
)


def fail(message: str) -> None:
    print(f"HolyC check failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--src", type=Path, default=Path("src"))
    args = parser.parse_args()

    if not args.src.is_dir():
        fail(f"source directory not found: {args.src}")

    files = sorted(args.src.rglob("*.HC"))
    if not files:
        fail(f"no .HC files found in {args.src}")

    source = "\n".join(path.read_text(encoding="utf-8") for path in files)
    code = COMMENT_OR_STRING.sub(" ", source)

    if re.search(r"#\s*include\b", code, re.IGNORECASE):
        fail("preprocessor includes are not allowed in .HC files")
    if re.search(r"#\s*include\s*[<\"]\s*stdio\.h", source, re.IGNORECASE):
        fail("stdio.h is forbidden in .HC files")
    if re.search(r"\bvoid\s+main\s*\(", code):
        fail("C-style void main() is forbidden; use the HolyC GameMain entry")
    if re.search(r"\b(?:struct|double|uint8_t|printf)\b", code):
        fail("C-only spelling found; use HolyC class/types and implicit string output")

    for holy_type in ("I64", "U0", "F64", "U8"):
        if not re.search(rf"\b{holy_type}\b", code):
            fail(f"required HolyC type {holy_type} is missing")

    if not re.search(r"\bclass\s+[A-Za-z_]\w*\s*\{", code):
        fail("at least one HolyC class declaration is required")
    if not re.search(r'(?m)^\s*"(?:\\.|[^"\\])*"\s*;', source):
        fail("use at least one HolyC implicit string-output statement")

    print(f"HolyC check passed: {len(files)} .HC files; native HolyC types/classes found.")


if __name__ == "__main__":
    main()
