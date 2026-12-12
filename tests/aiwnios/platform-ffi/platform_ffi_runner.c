#include "game_runtime.h"
#include "aiwnios_game_symbols.h"

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

extern int AiwniosMain(int argc, char **argv);

static int failures;
static int64_t start_calls;
static int64_t shutdown_calls;
static int64_t present_calls;
static int64_t poll_calls;
static int64_t clear_calls;
static int64_t rect_calls;
static int64_t line_calls;
static int64_t tone_calls;
static int64_t width_calls;
static int64_t height_calls;
static int64_t ticks_calls;

static int nearly_equal(double actual, double expected)
{
    return fabs(actual - expected) < 0.000001;
}

static void expect(int condition, const char *message)
{
    if (!condition) {
        fprintf(stderr, "platform FFI assertion failed: %s\n", message);
        ++failures;
    }
}

int64_t PlatformStart(void)
{
    ++start_calls;
    return 1;
}

void PlatformShutdown(void)
{
    ++shutdown_calls;
}

void PlatformPresent(void)
{
    ++present_calls;
}

double PlatformWidth(void)
{
    ++width_calls;
    return 480.5;
}

double PlatformHeight(void)
{
    ++height_calls;
    return 800.25;
}

int64_t PlatformTicksMs(void)
{
    ++ticks_calls;
    return 123456;
}

int64_t PlatformPollEvent(int64_t *kind, int64_t *pointer, double *x, double *y)
{
    ++poll_calls;
    if (kind == NULL || pointer == NULL || x == NULL || y == NULL) {
        ++failures;
        return 0;
    }

    *kind = 5;
    *pointer = 17;
    *x = 123.25;
    *y = 321.5;
    return 1;
}

void PlatformClear(uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    ++clear_calls;
    expect(r == 11 && g == 22 && b == 33 && a == 44,
           "PlatformClear must preserve all four integer color arguments");
}

void PlatformRect(double x, double y, double width, double height,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    ++rect_calls;
    expect(nearly_equal(x, 480.5) && nearly_equal(y, 800.25),
           "F64 return values from PlatformWidth/Height must round-trip");
    expect(nearly_equal(width, 300.75) && nearly_equal(height, 44.5),
           "PlatformRect must preserve F64 argument bit patterns");
    expect(r == 101 && g == 102 && b == 103 && a == 104,
           "PlatformRect must preserve its trailing color arguments");
}

void PlatformLine(double x1, double y1, double x2, double y2,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    ++line_calls;
    expect(nearly_equal(x1, 5.0) && nearly_equal(y1, 17.0) &&
               nearly_equal(x2, 123.25) && nearly_equal(y2, 321.5),
           "PlatformPollEvent pointer writes must reach the next HolyC call");
    expect(r == 201 && g == 202 && b == 203 && a == 204,
           "PlatformLine must preserve its trailing color arguments");
}

void PlatformAudioTone(int64_t midi_note, int64_t duration_ms,
                       int64_t volume, int64_t waveform)
{
    ++tone_calls;
    expect(midi_note == 123456 && duration_ms == 240 &&
               volume == 65 && waveform == 3,
           "PlatformTicksMs and PlatformAudioTone integer arguments must round-trip");
}

static void verify_calls(void)
{
    expect(start_calls == 1, "PlatformStart must be called exactly once");
    expect(shutdown_calls == 1, "PlatformShutdown must be called exactly once");
    expect(present_calls == 1, "PlatformPresent must be called exactly once");
    expect(poll_calls == 1, "PlatformPollEvent must be called exactly once");
    expect(clear_calls == 1, "PlatformClear must be called exactly once");
    expect(rect_calls == 1, "PlatformRect must be called exactly once");
    expect(line_calls == 1, "PlatformLine must be called exactly once");
    expect(tone_calls == 1, "PlatformAudioTone must be called exactly once");
    expect(width_calls == 1, "PlatformWidth must be called exactly once");
    expect(height_calls == 1, "PlatformHeight must be called exactly once");
    expect(ticks_calls == 1, "PlatformTicksMs must be called exactly once");
}

static void verify_on_process_exit(void)
{
    verify_calls();
    if (failures != 0) {
        fprintf(stderr, "ARM64 HCRT platform FFI smoke: %d assertion(s) failed\\n",
                failures);
        fflush(NULL);
        _Exit(EXIT_FAILURE);
    }

    puts("AIWNIOS_ARM64_PLATFORM_FFI_HCRT_SMOKE_OK");
    fflush(NULL);
}

int main(int argc, char **argv)
{
    if (argc != 2 || argv[1] == NULL || argv[1][0] == '\\0') {
        fprintf(stderr, "usage: %s AIWNIOS_TEST_T_DRIVE\\n", argv[0]);
        return EXIT_FAILURE;
    }
    if (atexit(verify_on_process_exit) != 0) {
        fputs("Could not register platform FFI verification callback\\n", stderr);
        return EXIT_FAILURE;
    }

    char *aiwnios_argv[] = {
        argv[0],
        (char *)"-d",
        (char *)"-c",
        (char *)"-t",
        argv[1],
        (char *)"T:/platform_ffi_hcrt_smoke.HC",
        NULL,
    };

    const int runtime_status = AiwniosMain(6, aiwnios_argv);
    expect(runtime_status == 0, "AiwniosMain must return success after the HCRT script");
    return EXIT_SUCCESS;
}
