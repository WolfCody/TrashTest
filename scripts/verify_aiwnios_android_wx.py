#!/usr/bin/env python3
"""Verify the patched Aiwnios source has W^X dual mappings in both JIT allocators."""
from __future__ import annotations

import re
import sys
from pathlib import Path


DEFINE_PATTERN = re.compile(
    r"^[ \t]*#[ \t]*define[ \t]+([A-Za-z_]\w*)(?:[ \t]+([^\r\n]*?))?[ \t]*$",
    re.MULTILINE,
)


def has_define(source: str, name: str, value: str | None = None) -> bool:
    """Recognize a C preprocessor define regardless of whitespace after #."""
    for match in DEFINE_PATTERN.finditer(source):
        if match.group(1) != name:
            continue
        if value is None or (match.group(2) or "").strip() == value:
            return True
    return False


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"Android W^X verification failed: {message}")


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: verify_aiwnios_android_wx.py AIWNIOS_SOURCE")
    root = Path(sys.argv[1])
    arch = (root / "c/aiwn_arch.h").read_text(encoding="utf-8")
    mem_header = (root / "c/aiwn_mem.h").read_text(encoding="utf-8")
    code_ptr = (root / "c/aiwn_code_ptr.h").read_text(encoding="utf-8")
    mem = (root / "c/mem.c").read_text(encoding="utf-8")
    c_cmake = (root / "c/CMakeLists.txt").read_text(encoding="utf-8")
    wx_inc = (root / "c/platform/mem_bsd_wx.inc").read_text(encoding="utf-8")
    mir = (root / "vendor/mir/mir-code-alloc-default.c").read_text(encoding="utf-8")

    require(has_define(arch, "AIWN_OS_ANDROID_WX", "1"),
            "Android capability is not enabled")
    require(
        has_define(
            arch,
            "AIWN_CAP_DUAL_CODE_MAP",
            "(AIWN_OS_BSD_WX || AIWN_OS_ANDROID_WX)",
        ),
        "dual-map capability does not include Android",
    )
    require("#if AIWN_CAP_DUAL_CODE_MAP\n// W^X-safe mapping" in mem_header,
            "Aiwnios code-pair declarations are not enabled for Android")
    require("aiwn_publish_code_ptr(void *ptr) {\n#if AIWN_CAP_DUAL_CODE_MAP" in code_ptr,
            "published JIT pointers are not translated to the RX alias")

    alloc_start = mem.index("static CMemBlk *MemPagTaskAlloc")
    alloc_end = mem.index("static CHeapCtrlArena *PickArena", alloc_start)
    alloc = mem[alloc_start:alloc_end]
    android_start = alloc.find("#      elif AIWN_OS_ANDROID_WX")
    android_end = alloc.find("#      else", android_start + 1)
    require(android_start >= 0 and android_end > android_start,
            "Android-specific Aiwnios heap allocator branch is missing")
    android_branch = alloc[android_start:android_end]
    require("AiwnMapCodePair((size_t)b, &rw)" in android_branch,
            "HolyC code heap does not allocate a shared RW/RX pair")
    require("PROT_EXEC" not in android_branch,
            "Android code-heap branch requests executable write permissions")
    require("ret->rw = ret;" in android_branch and "ret->rx = ret;" in android_branch,
            "ordinary data heaps do not initialize their identity aliases")
    require("#  if AIWN_CAP_DUAL_CODE_MAP\n#    include \"platform/mem_bsd_wx.inc\"" in mem,
            "dual-map registry is not compiled for Android")
    require("AiwnAndroidMapCodeAliases" in wx_inc,
            "Android memfd alias mapper is missing")
    require("MFD_CLOEXEC | MFD_EXEC" in wx_inc,
            "memfd executable intent is not explicit")
    for stage in ("memfd_create_exec", "ftruncate", "mmap_rw_alias", "mmap_rx_alias"):
        require(stage in wx_inc and "AIWN_ANDROID_WX_LOG" in wx_inc,
                f"Android dual-map failure logging is missing for {stage}")
    require("PROT_READ | PROT_WRITE, MAP_SHARED" in wx_inc and
            "PROT_READ | PROT_EXEC, MAP_SHARED" in wx_inc,
            "memfd does not create separate RW and RX aliases")
    require("AddMemPair(rw, rx" in wx_inc,
            "RW/RX aliases are not registered with pointer translation")

    require(
        "target_compile_definitions(backend_c PRIVATE AIWN_EMBEDDED_RUNTIME=1)" in c_cmake,
        "the separate MIR target does not receive the Android W^X compile flag",
    )
    require(
        "defined(__ANDROID__) && defined(AIWN_EMBEDDED_RUNTIME)" in mir and
        "AiwnMapCodePair (len, &rw)" in mir,
        "MIR code allocator is not using the shared dual-map implementation",
    )
    require("AiwnUnmapCodePair (addr, len)" in mir,
            "MIR code mappings are not released through the pair registry")
    require("Aiwnios Android JIT mprotect" not in mir,
            "legacy single-address mprotect allocator is still active")
    print("AIWNIOS_ANDROID_DUAL_MAP_SOURCE_OK")


if __name__ == "__main__":
    main()
