#!/usr/bin/env python3
"""Measure HolyC's share of first-party gameplay/runtime implementation SLOC.

Included in the target denominator:
  * HolyC under src/ and runtime/
  * Any first-party C/C++/Java/Kotlin/Rust source under app/src/main that is NOT
    an explicitly listed OS/SDL/FFI platform boundary

Excluded from the target denominator:
  * The explicit SDL/Android/Aiwnios platform boundary allowlist below
  * Vendored SDL2/Aiwnios, generated C, tests, scripts, build files and docs

The whole-app ratio including the platform boundary is also reported for
transparency. Unknown first-party app source is counted as non-HolyC, so adding
gameplay/runtime code in C, Java or Rust lowers the target instead of escaping it.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Iterable


APP_CODE_EXTENSIONS = {
    ".c", ".cc", ".cpp", ".h", ".hh", ".hpp", ".java", ".kt", ".rs",
}

# These files only adapt the Android/SDL host and Aiwnios FFI. If an app-owned
# implementation file is added outside this list, it enters the denominator.
PLATFORM_BOUNDARY_PATHS = {
    "app/src/main/cpp/sdl_bridge.c",
    "app/src/main/cpp/aiwnios_game_symbols.c",
    "app/src/main/cpp/aiwnios_game_symbols.h",
    "app/src/main/cpp/game_runtime.h",
    "app/src/main/java/com/wolfcody/trashsurvivors/MainActivity.java",
    "app/src/main/java/com/wolfcody/trashsurvivors/AiwniosAssetInstaller.java",
    "app/src/main/rust-audio/src/lib.rs",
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

    app_root = root / "app" / "src" / "main"
    app_sources = sorted(
        path for path in app_root.rglob("*")
        if path.is_file() and path.suffix.lower() in APP_CODE_EXTENSIONS
    )

    gameplay_runtime: list[Path] = []
    platform_boundary: list[Path] = []
    for path in app_sources:
        relative = path.relative_to(root).as_posix()
        if relative in PLATFORM_BOUNDARY_PATHS:
            platform_boundary.append(path)
        else:
            gameplay_runtime.append(path)

    return {
        "HolyC": holy_c,
        "Non-HolyC gameplay/runtime": gameplay_runtime,
        "Platform boundary (excluded)": platform_boundary,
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
        default=90.0,
        help="minimum required HolyC gameplay/runtime percentage (default: 90)",
    )
    args = parser.parse_args(argv)

    root = args.root.resolve()
    counts, file_counts = measure(root)
    holy_c = counts["HolyC"]
    non_holyc = counts["Non-HolyC gameplay/runtime"]
    platform = counts["Platform boundary (excluded)"]
    gameplay_total = holy_c + non_holyc
    whole_app_total = gameplay_total + platform
    gameplay_pct = 100.0 * holy_c / gameplay_total if gameplay_total else 0.0
    whole_app_pct = 100.0 * holy_c / whole_app_total if whole_app_total else 0.0

    print(f"HolyC gameplay/runtime SLOC:       {holy_c}")
    print(f"Non-HolyC gameplay/runtime SLOC:   {non_holyc}")
    print(f"Platform boundary SLOC (excluded): {platform}")
    print(f"Gameplay/runtime SLOC total:       {gameplay_total}")
    print(f"All first-party app SLOC:          {whole_app_total}")
    print(f"HolyC gameplay/runtime share:      {gameplay_pct:.2f}%")
    print(f"HolyC share including platform:    {whole_app_pct:.2f}%")
    print(
        "Files: "
        + ", ".join(
            f"{language}={file_counts[language]}"
            for language in (
                "HolyC",
                "Non-HolyC gameplay/runtime",
                "Platform boundary (excluded)",
            )
        )
    )

    if gameplay_total == 0:
        print("ERROR: no gameplay/runtime source files were found", file=sys.stderr)
        return 2
    if gameplay_pct + 1e-9 < args.min_holyc_pct:
        print(
            f"ERROR: HolyC gameplay/runtime share {gameplay_pct:.2f}% is below "
            f"the required {args.min_holyc_pct:.2f}%",
            file=sys.stderr,
        )
        return 1

    print(
        f"HOLYC_SLOC_TARGET_OK: {gameplay_pct:.2f}% >= "
        f"{args.min_holyc_pct:.2f}%"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
