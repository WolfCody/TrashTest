#define _GNU_SOURCE 1

#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <unistd.h>

#ifndef MFD_CLOEXEC
#define MFD_CLOEXEC 0x0001U
#endif
#ifndef MFD_EXEC
#define MFD_EXEC 0x0010U
#endif
#ifndef SYS_memfd_create
# if defined(__NR_memfd_create)
#  define SYS_memfd_create __NR_memfd_create
# elif defined(__aarch64__)
#  define SYS_memfd_create 279
# endif
#endif

static int mapping_has_permissions(const void *address, char read_perm,
                                   char write_perm, char exec_perm) {
    FILE *maps = fopen("/proc/self/maps", "r");
    if (!maps) return 0;

    char line[512];
    unsigned long target = (unsigned long)(uintptr_t)address;
    int found = 0;
    while (fgets(line, sizeof(line), maps)) {
        unsigned long start = 0, end = 0;
        char permissions[5] = {0};
        if (sscanf(line, "%lx-%lx %4s", &start, &end, permissions) != 3) continue;
        if (target < start || target >= end) continue;
        found = permissions[0] == read_perm &&
                permissions[1] == write_perm &&
                permissions[2] == exec_perm;
        break;
    }
    fclose(maps);
    return found;
}

int main(void) {
#if !defined(SYS_memfd_create)
    fputs("memfd_create syscall number is unavailable for this target\n", stderr);
    return 2;
#else
    long page_size = sysconf(_SC_PAGESIZE);
    if (page_size <= 0) {
        perror("sysconf(_SC_PAGESIZE)");
        return 2;
    }
    size_t length = (size_t)page_size;
    int fd = (int)syscall(SYS_memfd_create, "trash-survivors-wx-smoke",
                          MFD_CLOEXEC | MFD_EXEC);
    if (fd < 0 && errno == EINVAL) {
        fd = (int)syscall(SYS_memfd_create, "trash-survivors-wx-smoke",
                          MFD_CLOEXEC);
    }
    if (fd < 0) {
        perror("memfd_create");
        return 2;
    }
    if (ftruncate(fd, (off_t)length) != 0) {
        perror("ftruncate");
        close(fd);
        return 2;
    }

    void *rw = mmap(NULL, length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (rw == MAP_FAILED) {
        perror("mmap(RW alias)");
        close(fd);
        return 2;
    }
    void *rx = mmap(NULL, length, PROT_READ | PROT_EXEC, MAP_SHARED, fd, 0);
    close(fd);
    if (rx == MAP_FAILED) {
        perror("mmap(RX alias)");
        munmap(rw, length);
        return 2;
    }

#if defined(__aarch64__)
    const uint8_t code[] = {
        0x40, 0x05, 0x80, 0x52, /* movz w0, #42 */
        0xc0, 0x03, 0x5f, 0xd6  /* ret */
    };
#elif defined(__x86_64__)
    const uint8_t code[] = {
        0xb8, 0x2a, 0x00, 0x00, 0x00, /* mov eax, 42 */
        0xc3                          /* ret */
    };
#else
    fputs("No executable smoke stub for this architecture\n", stderr);
    munmap(rx, length);
    munmap(rw, length);
    return 2;
#endif

    memcpy(rw, code, sizeof(code));
    __builtin___clear_cache((char *)rx, (char *)rx + sizeof(code));

    if (!mapping_has_permissions(rw, 'r', 'w', '-')) {
        fputs("RW alias is not exactly readable/writable/non-executable\n", stderr);
        munmap(rx, length);
        munmap(rw, length);
        return 3;
    }
    if (!mapping_has_permissions(rx, 'r', '-', 'x')) {
        fputs("RX alias is not exactly readable/non-writable/executable\n", stderr);
        munmap(rx, length);
        munmap(rw, length);
        return 3;
    }

    union {
        void *pointer;
        int (*function)(void);
    } entry;
    entry.pointer = rx;
    int result = entry.function();
    munmap(rx, length);
    munmap(rw, length);
    if (result != 42) {
        fprintf(stderr, "dual-map JIT returned %d instead of 42\n", result);
        return 4;
    }

    puts("AIWNIOS_ANDROID_DUAL_MAP_SMOKE_OK");
    return 0;
#endif
}
