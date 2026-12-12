#!/usr/bin/env python3
"""Transpile the documented HolyC subset to one C translation unit.

Supported constructs: U0/I64/F64/U8, named class blocks, standalone string
expressions, and bare calls/references to declared zero-argument functions.
This is not a full TempleOS HolyC compiler.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

TYPE_MAP = {"U0": "void", "I64": "int64_t", "F64": "double", "U8": "uint8_t"}
MATH_MAP = {
    "Sqrt": "sqrt",
    "Cos": "cos",
    "Sin": "sin",
    "Arg": "atan2",
    "Floor": "floor",
    "Ceil": "ceil",
    "Round": "round",
}
TOKEN_RE = re.compile(
    r'(?P<space>\s+)|(?P<line>//[^\n]*)|(?P<block>/\*.*?\*/)|'
    r'(?P<string>"(?:\\.|[^"\\])*")|(?P<char>\'(?:\\.|[^\'\\])*\')|'
    r'(?P<identifier>[A-Za-z_]\w*)|(?P<other>.)',
    re.DOTALL,
)
CLASS_RE = re.compile(r"\bclass\s+([A-Za-z_]\w*)\s*\{(.*?)\}\s*;", re.DOTALL)
FUNCTION_RE = re.compile(
    r"(?m)^[ \t]*(?!else\b|if\b|while\b|for\b|return\b)"
    r"(U0|I64|F64|U8|[A-Za-z_]\w*(?:\s*\*+)?)\s+"
    r"([A-Za-z_]\w*)\s*\(([^;{}]*)\)\s*(?:\{|;)"
)


def replace_types(text: str) -> str:
    pieces = []
    for match in TOKEN_RE.finditer(text):
        value = match.group()
        if match.lastgroup == "identifier":
            if value in TYPE_MAP:
                value = TYPE_MAP[value]
            elif value in MATH_MAP:
                value = MATH_MAP[value]
        pieces.append(value)
    return "".join(pieces)


def transpile(source: str) -> str:
    # Aiwnios HCRT binds HolyC imports at runtime. The C compatibility
    # transpiler instead needs ordinary declarations for the same host ABI.
    # Strip only the import keyword; FUNCTION_RE then emits typed C prototypes.
    source = re.sub(
        r"(?m)^([ \\t]*)import[ \\t]+(?=(?:U0|I64|F64|U8)\\b)",
        r"\\1",
        source,
    )
    source = CLASS_RE.sub(
        lambda match: f"typedef struct {match.group(1)} {{{match.group(2)}}} {match.group(1)};",
        source,
    )

    signatures = list(FUNCTION_RE.finditer(source))
    zero_arg_functions = {
        match.group(2) for match in signatures if not match.group(3).strip()
    }

    prototypes = []
    for match in signatures:
        result_type, name, parameters = match.groups()
        c_result = TYPE_MAP.get(result_type.strip(), result_type.strip())
        c_parameters = replace_types(parameters.strip()) if parameters.strip() else "void"
        prototypes.append(f"{c_result} {name}({c_parameters});")

    tokens = list(TOKEN_RE.finditer(source))
    replacements: dict[int, str] = {}
    skip: set[int] = set()

    def previous_significant(index: int) -> str | None:
        for position in range(index - 1, -1, -1):
            if tokens[position].lastgroup not in ("space", "line", "block"):
                return tokens[position].group()
        return None

    def next_significant(index: int) -> tuple[int, str] | None:
        for position in range(index + 1, len(tokens)):
            if tokens[position].lastgroup not in ("space", "line", "block"):
                return position, tokens[position].group()
        return None

    for index, token in enumerate(tokens):
        kind = token.lastgroup
        value = token.group()
        previous = previous_significant(index)
        following = next_significant(index)

        if kind == "string":
            if previous in (None, "{", ";", "}") and following and following[1] == ";":
                # Keep the source semicolon in the generated C statement.
                replacements[index] = f"HC_Print({value})"
        elif kind == "identifier" and value in zero_arg_functions:
            # Declarations already have '(' after the function name. Every
            # other bare occurrence is a HolyC zero-argument function call.
            if following and following[1] != "(":
                replacements[index] = f"{value}()"

    converted = [replacements.get(index, token.group()) for index, token in enumerate(tokens)]
    code = replace_types("".join(converted))

    prototypes_text = "\n".join(dict.fromkeys(prototypes))
    if prototypes_text:
        prototypes_text += "\n\n"
    return '#include "game_runtime.h"\n\n' + prototypes_text + code.rstrip() + "\n"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--src", type=Path, default=Path("src"))
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()

    files = sorted(args.src.rglob("*.HC"))
    if not files:
        print(f"No .HC files found in {args.src}", file=sys.stderr)
        raise SystemExit(1)

    source = "\n\n".join(path.read_text(encoding="utf-8") for path in files)
    output = transpile(source)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(output, encoding="utf-8")
    print(f"Transpiled {len(files)} HolyC files -> {args.out}")


if __name__ == "__main__":
    main()
