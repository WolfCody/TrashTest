#!/usr/bin/env python3
"""Measure the HolyC share of first-party production source lines.

Included:
  * HolyC game/runtime source under src/ and runtime/
  * First-party C/C++ platform and Aiwnios ABI bridge under app/src/main/cpp/
  * First-party Java/Kotlin Android bootstrap under app/src/main/java/

Excluded:
  * Generated C, test harnesses, scripts, build files and documentation
  * Vendored SDL2 and the pinned Aiwnios implementation

The denominator deliberately includes the app-owned platform adapters. This is
stricter than measuring gameplay logic alone and prevents the reported 75%
target from depending on excluding the native bridge.
"""

from __future__ import annotations

import argparse
import sys
from collections import defaultdict
from pathlib import Path
from typing import Iterable


CODE_EXTENSIONS = {
    "C/C++": {".c", ".cc", ".cpp", ".h", ".hh", ".hpp"},
    "Java/Kotlin": {".java", ".kt"},
}


def strip_comments_and_literals(source: str) -> str:
    """Blank comments and quoted literals while preserving line boundaries."""
    output = list(source)
    index = 0
    state = "code"

    while index < len(source):
        char = source[index]
        following = source[index + 1] if index + 1 < len(source) else ""

        if state == "code":
            if char == "/" and following == "/":
                output[index] = output[index + 1] = " "
                state = "line_comment"
                index += 2
                continue
            if char == "/" and following == "*":
                output[index] = output[index + 1] = " "
                state = "block_comment"
                index += 2
                continue
            if char == '"':
                output[index] = " "
                state = "string"
                index += 1
                continue
            if char == "'":
                output[index] = " "
                state = "character"
                index += 1
                continue
            index += 1
            continue

        if state == "line_comment":
            if char == "\n":
                state = "code"
            else:
                output[index] = " "
            index += 1
            continue

        if state == "block_comment":
            if char == "*" and following == "/":
                output[index] = output[index + 1] = " "
                state = "code"
                index += 2
            else:
                if char != "\n":
                    output[index] = " "
                index += 1
            continue

        quote = '"' if state == "string" else "'"
        if char == "\\":
            output[index] = " "
            if index + 1 < len(source):
                if source[index + 1] != "\n":
                    output[index + 1] = " "
                index += 2
            else:
                index += 1
        elif char == quote:
            output[index] = " "
            state = "code"
            index += 1
        else:
            if char != "\n":
                output[index] = " "
            index += 1

    return "".join(output)


def count_sloc(source: str) -> int:
    """Count non-empty source lines after comments and literal contents blanked."""
    clean = strip_comments_and_literals(source)
    return sum(1 for line in clean.splitlines() if line.strip())


def production_sources(root: Path) -> dict[str, list[Path]]:
    holy_c = sorted(
        path for folder in ("src", "runtime")
        for path in (root / folder).rglob("*.HC")
        if path.is_file()
    )

    native: list[Path] = []
    cpp_root = root / "app" / "src" / "main" / "cpp"
    if cpp_root.is_dir():
        native = sorted(
            path for path in cpp_root.rglob("*")
            if path.is_file() and path.suffix.lower() in CODE_EXTENSIONS["C/C++"]
        )

    android: list[Path] = []
    java_root = root / "app" / "src" / "main" / "java"
    if java_root.is_dir():
        android = sorted(
            path for path in java_root.rglob("*")
            if path.is_file() and path.suffix.lower() in CODE_EXTENSIONS["Java/Kotlin"]
        )

    return {
        "HolyC": holy_c,
        "C/C++": native,
        "Java/Kotlin": android,
    }


def measure(root: Path) -> tuple[dict[str, int], dict[str, int]]:
    files = production_sources(root)
    counts: dict[str, int] = {}
    file_counts: dict[str, int] = {}

    for language, paths in files.items():
        counts[language] = sum(
            count_sloc(path.read_text(encoding="utf-8")) for path in paths
        )
        file_counts[language] = len(paths)

    return counts, file_counts


def main(argv: Iterable[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="repository root (defaults to the parent of scripts/)",
    )
    parser.add_argument(
        "--min-holyc-pct",
        type=float,
        default=75.0,
        help="minimum required HolyC percentage (default: 75)",
    )
    args = parser.parse_args(argv)

    root = args.root.resolve()
    counts, file_counts = measure(root)
    total = sum(counts.values())
    holy_c = counts["HolyC"]
    percent = 100.0 * holy_c / total if total else 0.0

    print(f"HolyC production SLOC: {holy_c}")
    print(f"C/C++ platform SLOC:   {counts['C/C++']}")
    print(f"Java/Kotlin SLOC:      {counts['Java/Kotlin']}")
    print(f"Total production SLOC: {total}")
    print(f"HolyC share:           {percent:.2f}%")
    print(
        "Files: "
        + ", ".join(
            f"{language}={file_counts[language]}"
            for language in ("HolyC", "C/C++", "Java/Kotlin")
        )
    )

    if total == 0:
        print("ERROR: no production source files were found", file=sys.stderr)
        return 2
    if percent + 1e-9 < args.min_holyc_pct:
        print(
            f"ERROR: HolyC share {percent:.2f}% is below "
            f"the required {args.min_holyc_pct:.2f}%",
            file=sys.stderr,
        )
        return 1

    print(f"HOLYC_SLOC_TARGET_OK: {percent:.2f}% >= {args.min_holyc_pct:.2f}%")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
