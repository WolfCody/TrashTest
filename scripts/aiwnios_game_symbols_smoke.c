#include <assert.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "game_runtime.h"
#include "aiwnios_game_symbols.h"

typedef struct RegisteredSymbol {
    const char *name;
    void *function;
    int64_t arity;
    int64_t returns_void;
} RegisteredSymbol;

static RegisteredSymbol symbols[16];
static int64_t symbol_count;

static int64_t starts;
static int64_t shutdowns;
static int64_t presents;
static int64_t clears;
static int64_t rects;
static int64_t lines;
static int64_t audio_calls;
static double last_rect[4];
static uint8_t last_rect_color[4];
static double last_line[4];
static uint8_t last_line_color[4];
static int64_t last_audio[4];

static void CaptureSymbol(char *name, void *function, int64_t arity,
                          int64_t returns_void)
{
    assert(symbol_count < (int64_t)(sizeof(symbols) / sizeof(symbols[0])));
    symbols[symbol_count++] = (RegisteredSymbol){name, function, arity, returns_void};
}

static RegisteredSymbol *FindSymbol(const char *name)
{
    for (int64_t i = 0; i < symbol_count; ++i) {
        if (strcmp(symbols[i].name, name) == 0) return &symbols[i];
    }
    return NULL;
}

static int64_t PackF64(double value)
{
    int64_t bits;
    memcpy(&bits, &value, sizeof(bits));
    return bits;
}

static double UnpackF64(int64_t bits)
{
    double value;
    memcpy(&value, &bits, sizeof(value));
    return value;
}

int64_t PlatformStart(void) { ++starts; return 1; }
void PlatformShutdown(void) { ++shutdowns; }
void PlatformPresent(void) { ++presents; }
double PlatformWidth(void) { return 480.5; }
double PlatformHeight(void) { return 800.25; }
int64_t PlatformTicksMs(void) { return 123456; }

int64_t PlatformPollEvent(int64_t *kind, int64_t *pointer, double *x, double *y)
{
    *kind = 2;
    *pointer = 17;
    *x = 123.25;
    *y = 321.5;
    return 1;
}

void PlatformClear(uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    assert(r == 11 && g == 22 && b == 33 && a == 44);
    ++clears;
}

void PlatformRect(double x, double y, double width, double height,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    last_rect[0] = x; last_rect[1] = y;
    last_rect[2] = width; last_rect[3] = height;
    last_rect_color[0] = r; last_rect_color[1] = g;
    last_rect_color[2] = b; last_rect_color[3] = a;
    ++rects;
}

void PlatformLine(double x1, double y1, double x2, double y2,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    last_line[0] = x1; last_line[1] = y1;
    last_line[2] = x2; last_line[3] = y2;
    last_line_color[0] = r; last_line_color[1] = g;
    last_line_color[2] = b; last_line_color[3] = a;
    ++lines;
}

void PlatformAudioTone(int64_t midi_note, int64_t duration_ms,
                       int64_t volume, int64_t waveform)
{
    last_audio[0] = midi_note; last_audio[1] = duration_ms;
    last_audio[2] = volume; last_audio[3] = waveform;
    ++audio_calls;
}

int main(void)
{
    AiwniosRegisterGameSymbols(CaptureSymbol);
    assert(symbol_count == 11);

    RegisteredSymbol *symbol = FindSymbol("PlatformStart");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 0);
    assert(((int64_t (*)(int64_t *))symbol->function)(NULL) == 1);
    assert(starts == 1);

    symbol = FindSymbol("PlatformShutdown");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(NULL);
    assert(shutdowns == 1);

    symbol = FindSymbol("PlatformPresent");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(NULL);
    assert(presents == 1);

    symbol = FindSymbol("PlatformWidth");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 0);
    assert(fabs(UnpackF64(((int64_t (*)(int64_t *))symbol->function)(NULL)) - 480.5) < 0.0001);

    symbol = FindSymbol("PlatformHeight");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 0);
    assert(fabs(UnpackF64(((int64_t (*)(int64_t *))symbol->function)(NULL)) - 800.25) < 0.0001);

    symbol = FindSymbol("PlatformTicksMs");
    assert(symbol && symbol->arity == 0 && symbol->returns_void == 0);
    assert(((int64_t (*)(int64_t *))symbol->function)(NULL) == 123456);

    int64_t kind = 0, pointer = 0;
    double x = 0.0, y = 0.0;
    int64_t poll_args[4] = {
        (int64_t)(uintptr_t)&kind,
        (int64_t)(uintptr_t)&pointer,
        (int64_t)(uintptr_t)&x,
        (int64_t)(uintptr_t)&y
    };
    symbol = FindSymbol("PlatformPollEvent");
    assert(symbol && symbol->arity == 4 && symbol->returns_void == 0);
    assert(((int64_t (*)(int64_t *))symbol->function)(poll_args) == 1);
    assert(kind == 2 && pointer == 17 && x == 123.25 && y == 321.5);

    int64_t clear_args[4] = {11, 22, 33, 44};
    symbol = FindSymbol("PlatformClear");
    assert(symbol && symbol->arity == 4 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(clear_args);
    assert(clears == 1);

    int64_t rect_args[8] = {
        PackF64(1.25), PackF64(2.5), PackF64(300.75), PackF64(44.5),
        101, 102, 103, 104
    };
    symbol = FindSymbol("PlatformRect");
    assert(symbol && symbol->arity == 8 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(rect_args);
    assert(rects == 1);
    assert(last_rect[0] == 1.25 && last_rect[1] == 2.5);
    assert(last_rect[2] == 300.75 && last_rect[3] == 44.5);
    assert(last_rect_color[0] == 101 && last_rect_color[3] == 104);

    int64_t line_args[8] = {
        PackF64(3.5), PackF64(4.5), PackF64(5.5), PackF64(6.5),
        201, 202, 203, 204
    };
    symbol = FindSymbol("PlatformLine");
    assert(symbol && symbol->arity == 8 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(line_args);
    assert(lines == 1);
    assert(last_line[0] == 3.5 && last_line[3] == 6.5);
    assert(last_line_color[0] == 201 && last_line_color[3] == 204);

    int64_t audio_args[4] = {72, 240, 65, 3};
    symbol = FindSymbol("PlatformAudioTone");
    assert(symbol && symbol->arity == 4 && symbol->returns_void == 1);
    ((void (*)(int64_t *))symbol->function)(audio_args);
    assert(audio_calls == 1);
    assert(last_audio[0] == 72 && last_audio[1] == 240);
    assert(last_audio[2] == 65 && last_audio[3] == 3);

    puts("Aiwnios SDL platform symbol ABI smoke test: PASS");
    return 0;
}
