#pragma once

#include <stdint.h>
#include <math.h>
#include <SDL.h>

#ifdef __cplusplus
#error "The game runtime must be compiled as C, not C++."
#endif

void HC_Print(const char *message);

int64_t PlatformStart(void);
void PlatformShutdown(void);
void PlatformPresent(void);
double PlatformWidth(void);
double PlatformHeight(void);
int64_t PlatformTicksMs(void);
int64_t PlatformPollEvent(int64_t *kind, int64_t *pointer, double *x, double *y);
void PlatformClear(uint8_t r, uint8_t g, uint8_t b, uint8_t a);
void PlatformRect(double x, double y, double width, double height,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a);
void PlatformLine(double x1, double y1, double x2, double y2,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a);
void PlatformAudioTone(int64_t midi_note, int64_t duration_ms,
                       int64_t volume, int64_t waveform);
