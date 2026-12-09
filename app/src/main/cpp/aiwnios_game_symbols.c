#include "game_runtime.h"

#include <stdint.h>
#include <string.h>

typedef void (*AiwniosRegisterSymbolFn)(
    char *name, void *function, int64_t arity, int64_t returns_void);

static double ReadF64(const int64_t *arguments, int64_t index)
{
    double value;
    memcpy(&value, &arguments[index], sizeof(value));
    return value;
}

static int64_t WriteF64(double value)
{
    int64_t bits;
    memcpy(&bits, &value, sizeof(bits));
    return bits;
}

static int64_t STK_PlatformStart(int64_t *arguments)
{
    (void)arguments;
    return PlatformStart();
}

static void STK_PlatformShutdown(int64_t *arguments)
{
    (void)arguments;
    PlatformShutdown();
}

static void STK_PlatformPresent(int64_t *arguments)
{
    (void)arguments;
    PlatformPresent();
}

static int64_t STK_PlatformWidth(int64_t *arguments)
{
    (void)arguments;
    return WriteF64(PlatformWidth());
}

static int64_t STK_PlatformHeight(int64_t *arguments)
{
    (void)arguments;
    return WriteF64(PlatformHeight());
}

static int64_t STK_PlatformTicksMs(int64_t *arguments)
{
    (void)arguments;
    return PlatformTicksMs();
}

static int64_t STK_PlatformPollEvent(int64_t *arguments)
{
    int64_t *kind = (int64_t *)(uintptr_t)arguments[0];
    int64_t *pointer = (int64_t *)(uintptr_t)arguments[1];
    double *x = (double *)(uintptr_t)arguments[2];
    double *y = (double *)(uintptr_t)arguments[3];
    return PlatformPollEvent(kind, pointer, x, y);
}

static void STK_PlatformClear(int64_t *arguments)
{
    PlatformClear((uint8_t)arguments[0], (uint8_t)arguments[1],
                  (uint8_t)arguments[2], (uint8_t)arguments[3]);
}

static void STK_PlatformRect(int64_t *arguments)
{
    PlatformRect(ReadF64(arguments, 0), ReadF64(arguments, 1),
                 ReadF64(arguments, 2), ReadF64(arguments, 3),
                 (uint8_t)arguments[4], (uint8_t)arguments[5],
                 (uint8_t)arguments[6], (uint8_t)arguments[7]);
}

static void STK_PlatformLine(int64_t *arguments)
{
    PlatformLine(ReadF64(arguments, 0), ReadF64(arguments, 1),
                 ReadF64(arguments, 2), ReadF64(arguments, 3),
                 (uint8_t)arguments[4], (uint8_t)arguments[5],
                 (uint8_t)arguments[6], (uint8_t)arguments[7]);
}

static void STK_PlatformAudioTone(int64_t *arguments)
{
    PlatformAudioTone(arguments[0], arguments[1], arguments[2], arguments[3]);
}

/*
 * Called by the embedded Aiwnios runtime before it executes the HC boot file.
 * Aiwnios' STK ABI passes every argument as one 64-bit slot; F64 values are
 * IEEE-754 bit patterns and pointer arguments are integer addresses.
 */
void AiwniosRegisterGameSymbols(AiwniosRegisterSymbolFn register_symbol)
{
    if (register_symbol == NULL) return;

    register_symbol("PlatformStart", (void *)STK_PlatformStart, 0, 0);
    register_symbol("PlatformShutdown", (void *)STK_PlatformShutdown, 0, 1);
    register_symbol("PlatformPresent", (void *)STK_PlatformPresent, 0, 1);
    register_symbol("PlatformWidth", (void *)STK_PlatformWidth, 0, 0);
    register_symbol("PlatformHeight", (void *)STK_PlatformHeight, 0, 0);
    register_symbol("PlatformTicksMs", (void *)STK_PlatformTicksMs, 0, 0);
    register_symbol("PlatformPollEvent", (void *)STK_PlatformPollEvent, 4, 0);
    register_symbol("PlatformClear", (void *)STK_PlatformClear, 4, 1);
    register_symbol("PlatformRect", (void *)STK_PlatformRect, 8, 1);
    register_symbol("PlatformLine", (void *)STK_PlatformLine, 8, 1);
    register_symbol("PlatformAudioTone", (void *)STK_PlatformAudioTone, 4, 1);
}
