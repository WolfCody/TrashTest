#!/usr/bin/env python3
"""Check source-order requirements for the native Aiwnios HolyC parser.

Aiwnios resolves project functions as it reads the T: drive. A C-style
forward declaration of a project function can create an empty HolyC function
rather than a declaration that is later rebound to its real definition.
Keep each call after the function definition, in the same order used by the
AiwniosGameBoot.HC include list.
"""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path


SOURCE_FILES = (
    "00_types.HC",
    "01_platform.HC",
    "10_primitives.HC",
    "15_run_director.HC",
    "20_game.HC",
    "30_render.HC",
    "90_launcher.HC",
    "99_entry.HC",
)
FUNCTION_PATTERN = re.compile(
    r"^(?:I64|U0|F64)\s+([A-Za-z_]\w*)\s*\([^;{}]*\)\s*\{",
    re.MULTILINE,
)
DECLARATION_PATTERN = re.compile(
    r"^\s*(?:I64|U0|F64)\s+([A-Za-z_]\w*)\s*\([^;{}]*\)\s*;\s*$",
    re.MULTILINE,
)
CALL_PATTERN = re.compile(r"\b([A-Za-z_]\w*)\s*(?:\(|;)")


@dataclass(frozen=True)
class Function:
    name: str
    path: str
    offset: int
    body: str


def find_body_end(source: str, open_brace: int) -> int:
    """Return the exclusive end offset of a brace-balanced function body."""
    depth = 0
    state = "code"
    i = open_brace
    while i < len(source):
        char = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""

        if state == "line_comment":
            if char == "\n":
                state = "code"
        elif state == "block_comment":
            if char == "*" and nxt == "/":
                state = "code"
                i += 1
        elif state == "string":
            if char == "\\":
                i += 1
            elif char == '"':
                state = "code"
        elif state == "char":
            if char == "\\":
                i += 1
            elif char == "'":
                state = "code"
        else:
            if char == "/" and nxt == "/":
                state = "line_comment"
                i += 1
            elif char == "/" and nxt == "*":
                state = "block_comment"
                i += 1
            elif char == '"':
                state = "string"
            elif char == "'":
                state = "char"
            elif char == "{":
                depth += 1
            elif char == "}":
                depth -= 1
                if depth == 0:
                    return i + 1
        i += 1
    raise ValueError("unclosed function body")


def strip_comments_and_literals(source: str) -> str:
    """Blank comments and literals while preserving code and line boundaries."""
    out = list(source)
    i = 0
    state = "code"
    while i < len(source):
        char = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""
        if state == "line_comment":
            if char == "\n":
                state = "code"
            else:
                out[i] = " "
        elif state == "block_comment":
            if char == "*" and nxt == "/":
                out[i] = out[i + 1] = " "
                state = "code"
                i += 1
            elif char != "\n":
                out[i] = " "
        elif state in ("string", "char"):
            if char == "\\":
                out[i] = " "
                if i + 1 < len(source):
                    if source[i + 1] != "\n":
                        out[i + 1] = " "
                    i += 1
            elif (state == "string" and char == '"') or (
                state == "char" and char == "'"
            ):
                out[i] = " "
                state = "code"
            elif char != "\n":
                out[i] = " "
        else:
            if char == "/" and nxt == "/":
                out[i] = out[i + 1] = " "
                state = "line_comment"
                i += 1
            elif char == "/" and nxt == "*":
                out[i] = out[i + 1] = " "
                state = "block_comment"
                i += 1
            elif char == '"':
                out[i] = " "
                state = "string"
            elif char == "'":
                out[i] = " "
                state = "char"
        i += 1
    return "".join(out)


def parse_functions(path: Path, relative: str) -> list[Function]:
    source = path.read_text(encoding="utf-8")
    clean = strip_comments_and_literals(source)
    functions: list[Function] = []
    for match in FUNCTION_PATTERN.finditer(clean):
        opening = clean.find("{", match.start(), match.end())
        end = find_body_end(source, opening)
        functions.append(
            Function(
                name=match.group(1),
                path=relative,
                offset=match.start(),
                body=strip_comments_and_literals(source[opening + 1 : end - 1]),
            )
        )
    return functions


def check_native_order(source_root: Path) -> list[str]:
    functions: list[Function] = []
    for relative in SOURCE_FILES:
        path = source_root / relative
        if not path.is_file():
            return [f"missing native source file: {path}"]
        functions.extend(parse_functions(path, relative))

    errors: list[str] = []
    by_name: dict[str, Function] = {}
    position: dict[str, int] = {}
    for index, function in enumerate(functions):
        if function.name in by_name:
            first = by_name[function.name]
            errors.append(
                f"duplicate function {function.name}: {first.path} and {function.path}"
            )
        else:
            by_name[function.name] = function
            position[function.name] = index

    for relative in SOURCE_FILES:
        source = (source_root / relative).read_text(encoding="utf-8")
        clean = strip_comments_and_literals(source)
        for match in DECLARATION_PATTERN.finditer(clean):
            name = match.group(1)
            if name in by_name:
                errors.append(
                    f"internal forward declaration {name} in {relative}; "
                    "move the real definition earlier instead"
                )

    for index, function in enumerate(functions):
        for match in CALL_PATTERN.finditer(function.body):
            target_name = match.group(1)
            target_index = position.get(target_name)
            if target_index is not None and target_index > index:
                target = by_name[target_name]
                errors.append(
                    f"forward call {function.name} -> {target_name}: "
                    f"{function.path} must be moved after {target.path}'s "
                    "definition (or dependencies must be reordered)"
                )
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src", type=Path, required=True, help="HolyC source directory")
    args = parser.parse_args()

    errors = check_native_order(args.src)
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        return 1

    total = sum(
        len(parse_functions(args.src / relative, relative)) for relative in SOURCE_FILES
    )
    print(
        f"Native Aiwnios source order: PASS "
        f"({total} functions; no forward calls or internal prototype stubs)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
