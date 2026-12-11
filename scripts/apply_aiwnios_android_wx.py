#!/usr/bin/env python3
"""Apply the pinned Aiwnios Android dual-mapping W^X port.

This changes only upstream Aiwnios C implementation files inside the temporary
checkout used by CI. It never edits the game's existing HolyC source files.
"""
from __future__ import annotations

import argparse
from pathlib import Path


def replace_once(path: Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    if new in source:
        return
    count = source.count(old)
    if count != 1:
        raise RuntimeError(
            f"{path}: expected one Android W^X anchor, found {count}: {old[:100]!r}"
        )
    path.write_text(source.replace(old, new, 1), encoding="utf-8")


def replace_all(path: Path, old: str, new: str, expected: int) -> None:
    source = path.read_text(encoding="utf-8")
    old_count = source.count(old)
    new_count = source.count(new)
    if old_count == 0 and new_count >= expected:
        return
    if old_count != expected:
        raise RuntimeError(
            f"{path}: expected {expected} occurrences, found {old_count}: {old!r}"
        )
    path.write_text(source.replace(old, new), encoding="utf-8")


def apply(root: Path) -> None:
    arch = root / "c" / "aiwn_arch.h"
    replace_once(
        arch,
        "#define AIWN_OS_BSD_WX        (AIWN_OS_OPENBSD || AIWN_OS_NETBSD)\n",
        """#define AIWN_OS_BSD_WX        (AIWN_OS_OPENBSD || AIWN_OS_NETBSD)
#if defined(__ANDROID__) && defined(AIWN_EMBEDDED_RUNTIME)
#  define AIWN_OS_ANDROID_WX 1
#else
#  define AIWN_OS_ANDROID_WX 0
#endif
""",
    )
    replace_once(
        arch,
        "#define AIWN_CAP_DUAL_CODE_MAP  AIWN_OS_BSD_WX",
        "#define AIWN_CAP_DUAL_CODE_MAP  (AIWN_OS_BSD_WX || AIWN_OS_ANDROID_WX)",
    )

    mem_header = root / "c" / "aiwn_mem.h"
    replace_once(
        mem_header,
        "#if AIWN_OS_BSD_WX\n// W^X-safe mapping for code that is not allocated from an Aiwnios code\n",
        "#if AIWN_CAP_DUAL_CODE_MAP\n// W^X-safe mapping for code that is not allocated from an Aiwnios code\n",
    )

    code_ptr = root / "c" / "aiwn_code_ptr.h"
    replace_once(
        code_ptr,
        "static inline void *aiwn_publish_code_ptr(void *ptr) {\n#if AIWN_OS_BSD_WX\n",
        "static inline void *aiwn_publish_code_ptr(void *ptr) {\n#if AIWN_CAP_DUAL_CODE_MAP\n",
    )

    c_cmake = root / "c" / "CMakeLists.txt"
    replace_once(
        c_cmake,
        """target_include_directories(backend_c PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}" "${MIR_DIR}")
""",
        """target_include_directories(backend_c PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}" "${MIR_DIR}")
if (AIWN_EMBEDDED_RUNTIME)
  # MIR is a separate target from aiwnios; give its allocator the same Android
  # dual-map feature flag or the C and C++ halves would disagree about W^X.
  target_compile_definitions(backend_c PRIVATE AIWN_EMBEDDED_RUNTIME=1)
endif ()
""",
    )

    wx_inc = root / "c" / "platform" / "mem_bsd_wx.inc"
    helper = """#if AIWN_OS_ANDROID_WX
#  include <errno.h>
#  include <sys/syscall.h>
#  include <android/log.h>
#  include <string.h>
#  define AIWN_ANDROID_WX_LOG(stage, err) \
    __android_log_print(ANDROID_LOG_ERROR, "AiwniosW^X", \
                        "%s errno=%d (%s)", stage, err, strerror(err))
#  ifndef MFD_CLOEXEC
#    define MFD_CLOEXEC 0x0001U
#  endif
#  ifndef MFD_EXEC
#    define MFD_EXEC 0x0010U
#  endif
#  ifndef SYS_memfd_create
#    if defined(__NR_memfd_create)
#      define SYS_memfd_create __NR_memfd_create
#    elif defined(__aarch64__)
#      define SYS_memfd_create 279
#    endif
#  endif

/* Android's HolyC and MIR JITs share one backing object through two aliases:
   the compiler writes only through RW; generated code executes only through RX. */
static int AiwnAndroidMapCodeAliases(size_t len, void **rw_out, void **rx_out) {
#  if !defined(SYS_memfd_create)
  (void)len;
  (void)rw_out;
  (void)rx_out;
  errno = ENOSYS;
  return -1;
#  else
  long page_size = sysconf(_SC_PAGESIZE);
  if (page_size <= 0 || len == 0) {
    int saved_errno = errno ? errno : EINVAL;
    AIWN_ANDROID_WX_LOG("sysconf_page_size", saved_errno);
    errno = saved_errno;
    return -1;
  }
  len = (len + (size_t)page_size - 1) & ~((size_t)page_size - 1);

  int fd = (int)syscall(SYS_memfd_create, "aiwnios-jit", MFD_CLOEXEC | MFD_EXEC);
  if (fd < 0 && errno == EINVAL) {
    /* Older Android kernels do not know MFD_EXEC; retry the legacy flag set. */
    fd = (int)syscall(SYS_memfd_create, "aiwnios-jit", MFD_CLOEXEC);
  }
  if (fd < 0) {
    int saved_errno = errno;
    AIWN_ANDROID_WX_LOG("memfd_create_exec", saved_errno);
    errno = saved_errno;
    return -1;
  }
  if (ftruncate(fd, (off_t)len) != 0) {
    int saved_errno = errno;
    AIWN_ANDROID_WX_LOG("ftruncate", saved_errno);
    close(fd);
    errno = saved_errno;
    return -1;
  }

  void *rw = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
  if (rw == MAP_FAILED) {
    int saved_errno = errno;
    AIWN_ANDROID_WX_LOG("mmap_rw_alias", saved_errno);
    close(fd);
    errno = saved_errno;
    return -1;
  }
  void *rx = mmap(NULL, len, PROT_READ | PROT_EXEC, MAP_SHARED, fd, 0);
  if (rx == MAP_FAILED) {
    int saved_errno = errno;
    AIWN_ANDROID_WX_LOG("mmap_rx_alias", saved_errno);
    close(fd);
    munmap(rw, len);
    errno = saved_errno;
    return -1;
  }
  close(fd);
  *rw_out = rw;
  *rx_out = rx;
  return 0;
#  endif
}
#endif

"""
    replace_once(
        wx_inc,
        "// W^X-safe code mapping for consumers outside the Aiwnios heap (MIR's\n",
        helper + "// W^X-safe code mapping for consumers outside the Aiwnios heap (MIR's\n",
    )
    replace_once(
        wx_inc,
        """  }
#endif
  if (rx == MAP_FAILED || rw == MAP_FAILED) {
""",
        """  }
#elif AIWN_OS_ANDROID_WX
  if (AiwnAndroidMapCodeAliases(len, &rw, &rx) != 0)
    return NULL;
#endif
  if (rx == MAP_FAILED || rw == MAP_FAILED) {
""",
    )

    mem = root / "c" / "mem.c"
    replace_once(
        mem,
        "#  if AIWN_OS_BSD_WX\n#    include \"platform/mem_bsd_wx.inc\"\n#  endif",
        "#  if AIWN_CAP_DUAL_CODE_MAP\n#    include \"platform/mem_bsd_wx.inc\"\n#  endif",
    )
    replace_all(mem, "#if AIWN_OS_BSD_WX", "#if AIWN_CAP_DUAL_CODE_MAP", 7)
    replace_all(
        mem,
        "ret = ((CMemBlk *)ret)->rw;",
        "if (ret)\n      ret = ((CMemBlk *)ret)->rw;",
        2,
    )
    replace_once(
        mem,
        """#      else
  // anonymous mmap is already zero-filled lazily by the kernel;
""",
        """#      elif AIWN_OS_ANDROID_WX
  CMemBlk *ret;
  if (hc->is_code_heap) {
    void *rw = NULL;
    ret = (CMemBlk *)AiwnMapCodePair((size_t)b, &rw);
    if (!ret)
      return NULL;
    CMemBlk *rw_blk = (CMemBlk *)rw;
    rw_blk->rw = rw;
    rw_blk->rx = ret;
    rw_blk->shm_pag = -1;
    rw_blk->_align_pad = 0;
    QueIns(&rw_blk->base, hc->mem_blks.last);
    rw_blk->pags = pags;
    hc->alloced_u8s += pags * MEM_PAG_SIZE;
    return ret;
  }

  ret = mmap(NULL, b, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (ret == MAP_FAILED)
    return NULL;
  ret->rw = ret;
  ret->rx = ret;
  ret->shm_pag = -1;
  ret->_align_pad = 0;
#      else
  // anonymous mmap is already zero-filled lazily by the kernel;
""",
    )

    mir = root / "vendor" / "mir" / "mir-code-alloc-default.c"
    replace_all(
        mir,
        "#if defined(__OpenBSD__) || defined(__NetBSD__)",
        "#if defined(__OpenBSD__) || defined(__NetBSD__) || (defined(__ANDROID__) && defined(AIWN_EMBEDDED_RUNTIME))",
        2,
    )
    replace_once(
        mir,
        "#elif defined(__OpenBSD__) || defined(__NetBSD__)",
        "#elif defined(__OpenBSD__) || defined(__NetBSD__) || (defined(__ANDROID__) && defined(AIWN_EMBEDDED_RUNTIME))",
    )
    replace_once(
        mir,
        """#if defined(__ANDROID__)
  native_prot = prot == PROT_WRITE_EXEC ? (PROT_READ | PROT_WRITE)
                                       : (PROT_READ | PROT_EXEC);
  if (mprotect (addr, len, native_prot) != 0) {
    perror ("Aiwnios Android JIT mprotect");
    abort ();
  }
  if (prot == PROT_READ_EXEC)
    __builtin___clear_cache ((char *) addr, (char *) addr + len);
  return 0;
#elif !defined(__APPLE__) || !defined(__aarch64__)
""",
        """#if defined(__ANDROID__) && defined(AIWN_EMBEDDED_RUNTIME)
  /* The code allocator returns RX; compiler writes are redirected by
     MemGetWritePtr() to the paired RW memfd alias. */
  (void)native_prot;
  if (prot == PROT_READ_EXEC)
    __builtin___clear_cache ((char *) addr, (char *) addr + len);
  return 0;
#elif !defined(__APPLE__) || !defined(__aarch64__)
""",
    )

    # Fail loudly rather than silently shipping an Android AArch64 RWX heap.
    patched_mem = mem.read_text(encoding="utf-8")
    alloc_start = patched_mem.index("static CMemBlk *MemPagTaskAlloc")
    alloc_end = patched_mem.index("static CHeapCtrlArena *PickArena", alloc_start)
    alloc_body = patched_mem[alloc_start:alloc_end]
    if "AiwnMapCodePair((size_t)b, &rw)" not in alloc_body:
        raise RuntimeError("Aiwnios Android code heap is not using dual RW/RX aliases")
    android_start = alloc_body.find("#      elif AIWN_OS_ANDROID_WX")
    android_end = alloc_body.find("#      else", android_start + 1)
    if android_start < 0 or android_end <= android_start:
        raise RuntimeError("Aiwnios Android-specific code-heap allocator branch is missing")
    android_branch = alloc_body[android_start:android_end]
    if "PROT_EXEC" in android_branch:
        raise RuntimeError("Aiwnios Android code heap still requests anonymous RWX pages")

    patched_mir = mir.read_text(encoding="utf-8")
    if "AiwnMapCodePair (len, &rw)" not in patched_mir:
        raise RuntimeError("MIR Android allocator is not using dual RW/RX aliases")
    if "Aiwnios Android JIT mprotect" in patched_mir:
        raise RuntimeError("The previous single-map MIR protection path is still present")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("aiwnios_source", type=Path)
    args = parser.parse_args()
    root = args.aiwnios_source.resolve()
    required = (
        "c/aiwn_arch.h",
        "c/aiwn_mem.h",
        "c/aiwn_code_ptr.h",
        "c/mem.c",
        "c/platform/mem_bsd_wx.inc",
        "vendor/mir/mir-code-alloc-default.c",
    )
    for relative in required:
        if not (root / relative).is_file():
            raise SystemExit(f"Missing pinned Aiwnios source file: {relative}")
    apply(root)
    print("Applied Aiwnios Android dual RW/RX memfd mappings to both JIT allocators.")


if __name__ == "__main__":
    main()
