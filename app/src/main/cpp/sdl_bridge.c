#include "game_runtime.h"

#include <SDL.h>

#if defined(AIWNIOS_ANDROID_RUNTIME)
#include <SDL_system.h>
#include <errno.h>
#include <stdio.h>
#include <sys/stat.h>
#endif

#include <math.h>
#include <stdint.h>
#include <string.h>

#define AUDIO_VOICE_COUNT 32

typedef struct AudioVoice {
    double phase;
    double phase_step;
    double remaining;
    double total;
    double gain;
    int waveform;
    int active;
} AudioVoice;

static SDL_AudioDeviceID g_audio_device = 0;
static int g_audio_subsystem_started = 0;
static AudioVoice g_audio_voices[AUDIO_VOICE_COUNT];

static void SDLCALL PlatformAudioCallback(void *userdata, Uint8 *stream, int length)
{
    (void)userdata;
    int16_t *output = (int16_t *)stream;
    int sample_count = length / (int)sizeof(int16_t);
    const double sample_time = 1.0 / 22050.0;

    for (int i = 0; i < sample_count; ++i) {
        double mixed = 0.0;

        for (int voice_index = 0; voice_index < AUDIO_VOICE_COUNT; ++voice_index) {
            AudioVoice *voice = &g_audio_voices[voice_index];
            if (!voice->active) continue;

            double phase = voice->phase;
            double sample = 0.0;
            if (voice->waveform == 1) {
                sample = 1.0 - 4.0 * fabs(phase - 0.5);
            } else if (voice->waveform == 2) {
                sample = 2.0 * phase - 1.0;
            } else if (voice->waveform == 3) {
                sample = phase < 0.46 ? 1.0 : -1.0;
            } else {
                sample = sin(phase * 6.283185307179586);
            }

            double elapsed = voice->total - voice->remaining;
            double attack = elapsed < 0.012 ? elapsed / 0.012 : 1.0;
            double release = voice->remaining < 0.115 ? voice->remaining / 0.115 : 1.0;
            if (attack < 0.0) attack = 0.0;
            if (release < 0.0) release = 0.0;
            mixed += sample * voice->gain * attack * release;

            voice->phase += voice->phase_step;
            voice->phase -= floor(voice->phase);
            voice->remaining -= sample_time;
            if (voice->remaining <= 0.0) voice->active = 0;
        }

        /* Soft limiting keeps stacked music chords pleasant and prevents
         * clipped samples when game events overlap. */
        mixed = mixed / (1.0 + fabs(mixed));
        if (mixed > 1.0) mixed = 1.0;
        if (mixed < -1.0) mixed = -1.0;
        output[i] = (int16_t)(mixed * 32767.0);
    }
}

static void PlatformAudioStartInternal(void)
{
    if (SDL_InitSubSystem(SDL_INIT_AUDIO) != 0) {
        SDL_Log("Audio unavailable: %s", SDL_GetError());
        return;
    }
    g_audio_subsystem_started = 1;

    SDL_AudioSpec desired;
    SDL_zero(desired);
    desired.freq = 22050;
    desired.format = AUDIO_S16SYS;
    desired.channels = 1;
    desired.samples = 512;
    desired.callback = PlatformAudioCallback;

    g_audio_device = SDL_OpenAudioDevice(NULL, 0, &desired, NULL, 0);
    if (g_audio_device == 0) {
        SDL_Log("Audio device unavailable: %s", SDL_GetError());
        SDL_QuitSubSystem(SDL_INIT_AUDIO);
        g_audio_subsystem_started = 0;
        return;
    }

    SDL_zero(g_audio_voices);
    SDL_PauseAudioDevice(g_audio_device, 0);
}

static void PlatformAudioStopInternal(void)
{
    if (g_audio_device != 0) {
        SDL_CloseAudioDevice(g_audio_device);
        g_audio_device = 0;
    }
    SDL_zero(g_audio_voices);
    if (g_audio_subsystem_started) {
        SDL_QuitSubSystem(SDL_INIT_AUDIO);
        g_audio_subsystem_started = 0;
    }
}

void PlatformAudioTone(int64_t midi_note, int64_t duration_ms,
                       int64_t volume, int64_t waveform)
{
    if (g_audio_device == 0) return;

    if (midi_note < 24) midi_note = 24;
    if (midi_note > 108) midi_note = 108;
    if (duration_ms < 24) duration_ms = 24;
    if (duration_ms > 5000) duration_ms = 5000;
    if (volume < 0) volume = 0;
    if (volume > 100) volume = 100;
    if (waveform < 0) waveform = 0;
    if (waveform > 3) waveform = 3;
    if (volume == 0) return;

    double frequency = 440.0 * pow(2.0, ((double)midi_note - 69.0) / 12.0);
    SDL_LockAudioDevice(g_audio_device);

    int selected = -1;
    double shortest = 1000000.0;
    for (int i = 0; i < AUDIO_VOICE_COUNT; ++i) {
        if (!g_audio_voices[i].active) {
            selected = i;
            break;
        }
        if (g_audio_voices[i].remaining < shortest) {
            shortest = g_audio_voices[i].remaining;
            selected = i;
        }
    }

    if (selected >= 0) {
        AudioVoice *voice = &g_audio_voices[selected];
        voice->phase = 0.0;
        voice->phase_step = frequency / 22050.0;
        voice->total = (double)duration_ms / 1000.0;
        voice->remaining = voice->total;
        voice->gain = ((double)volume / 100.0) * 0.19;
        voice->waveform = (int)waveform;
        voice->active = 1;
    }

    SDL_UnlockAudioDevice(g_audio_device);
}


static SDL_Window *g_window = NULL;
static SDL_Renderer *g_renderer = NULL;

#if defined(AIWNIOS_ANDROID_RUNTIME)
extern int AiwniosMain(int argc, char **argv);

static int AiwniosCheckPath(const char *path, int expect_directory, int require_nonempty)
{
    struct stat info;
    if (stat(path, &info) != 0) {
        SDL_Log("AIWNIOS_STAGE=asset_check_failed path=%s errno=%d (%s)",
                path, errno, strerror(errno));
        return 0;
    }

    if (expect_directory ? !S_ISDIR(info.st_mode) : !S_ISREG(info.st_mode)) {
        SDL_Log("AIWNIOS_STAGE=asset_check_wrong_type path=%s directory=%d mode=%o",
                path, expect_directory, (unsigned int)info.st_mode);
        return 0;
    }
    if (require_nonempty && info.st_size <= 0) {
        SDL_Log("AIWNIOS_STAGE=asset_check_empty path=%s size=%lld",
                path, (long long)info.st_size);
        return 0;
    }

    SDL_Log("AIWNIOS_STAGE=asset_check_ok path=%s size=%lld",
            path, (long long)info.st_size);
    return 1;
}

static int RunAiwniosGame(void)
{
    SDL_Log("AIWNIOS_STAGE=sdl_main_enter");
    const char *internal_storage = SDL_AndroidGetInternalStoragePath();
    if (internal_storage == NULL || internal_storage[0] == '\0') {
        SDL_Log("Aiwnios runtime unavailable: Android internal storage path is missing");
        return 1;
    }

    char t_drive[1024];
    char hcrt_path[1200];
    char boot_path[1200];
    int written = snprintf(t_drive, sizeof(t_drive), "%s/aiwnios/T", internal_storage);
    if (written < 0 || (size_t)written >= sizeof(t_drive)) {
        SDL_Log("Aiwnios T: drive path is too long");
        return 1;
    }

    written = snprintf(hcrt_path, sizeof(hcrt_path), "%s/HCRT2.BIN", t_drive);
    if (written < 0 || (size_t)written >= sizeof(hcrt_path)) {
        SDL_Log("Aiwnios HCRT path is too long");
        return 1;
    }
    written = snprintf(boot_path, sizeof(boot_path),
                       "%s/TrashSurvivors/AiwniosGameBoot.HC", t_drive);
    if (written < 0 || (size_t)written >= sizeof(boot_path)) {
        SDL_Log("Aiwnios game boot path is too long");
        return 1;
    }

    SDL_Log("AIWNIOS_STAGE=storage_path path=%s", internal_storage);
    SDL_Log("AIWNIOS_STAGE=t_drive path=%s", t_drive);

    struct AiwniosRequiredPath {
        const char *relative_path;
        int directory;
        int nonempty;
    };
    static const struct AiwniosRequiredPath required_paths[] = {
        {"HCRT2.BIN", 0, 1},
        {"HCRT2.DBG.Z", 0, 1},
        {"Headers.HH", 0, 0},
        {"Src", 1, 0},
        {"Src/Headers.HH", 0, 0},
        {"Src/KernelA.HH", 0, 1},
        {"Src/CompilerA.HH", 0, 1},
        {"God", 1, 0},
        {"God/Vocab.DD", 0, 1},
        {"TrashSurvivors/AiwniosGameBoot.HC", 0, 1},
        {"TrashSurvivors/src/00_types.HC", 0, 1},
        {"TrashSurvivors/src/01_platform.HC", 0, 1},
        {"TrashSurvivors/src/10_primitives.HC", 0, 1},
        {"TrashSurvivors/src/15_run_director.HC", 0, 1},
        {"TrashSurvivors/src/20_game.HC", 0, 1},
        {"TrashSurvivors/src/30_render.HC", 0, 1},
        {"TrashSurvivors/src/99_entry.HC", 0, 1}
    };
    for (size_t i = 0; i < sizeof(required_paths) / sizeof(required_paths[0]); ++i) {
        char path[1400];
        written = snprintf(path, sizeof(path), "%s/%s",
                           t_drive, required_paths[i].relative_path);
        if (written < 0 || (size_t)written >= sizeof(path)) {
            SDL_Log("AIWNIOS_STAGE=asset_check_path_overflow relative=%s",
                    required_paths[i].relative_path);
            return 2;
        }
        if (!AiwniosCheckPath(path, required_paths[i].directory,
                              required_paths[i].nonempty)) {
            SDL_Log("AIWNIOS_STAGE=asset_validation_failed");
            return 3;
        }
    }

    FILE *hcrt = fopen(hcrt_path, "rb");
    if (hcrt == NULL) {
        SDL_Log("AIWNIOS_STAGE=hcrt_open_failed path=%s errno=%d (%s)",
                hcrt_path, errno, strerror(errno));
        return 4;
    }
    fclose(hcrt);
    SDL_Log("AIWNIOS_STAGE=hcrt_open_ok");

    FILE *boot = fopen(boot_path, "rb");
    if (boot == NULL) {
        SDL_Log("AIWNIOS_STAGE=boot_open_failed path=%s errno=%d (%s)",
                boot_path, errno, strerror(errno));
        return 5;
    }
    fclose(boot);
    SDL_Log("AIWNIOS_STAGE=boot_open_ok");

    char *aiwnios_argv[] = {
        "aiwnios", "-d", "-c", "-t", t_drive,
        "T:/TrashSurvivors/AiwniosGameBoot.HC", NULL
    };
    SDL_Log("AIWNIOS_STAGE=runtime_call argc=6 drive=%s", t_drive);
    int result = AiwniosMain(6, aiwnios_argv);
    SDL_Log("AIWNIOS_STAGE=runtime_return exit_code=%d", result);
    return result;
}
#else
extern int64_t GameMain(int64_t argc, uint8_t **argv);
#endif

int SDL_main(int argc, char **argv)
{
#if defined(AIWNIOS_ANDROID_RUNTIME)
    SDL_Log("AIWNIOS_STAGE=sdl_main_dispatch argc=%d", argc);
    (void)argv;
    return RunAiwniosGame();
#else
    return (int)GameMain((int64_t)argc, (uint8_t **)argv);
#endif
}

void HC_Print(const char *message)
{
    SDL_Log("%s", message);
}

int64_t PlatformStart(void)
{
    SDL_Log("AIWNIOS_STAGE=platform_start_enter");
    SDL_SetMainReady();
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER | SDL_INIT_EVENTS) != 0) {
        SDL_Log("AIWNIOS_STAGE=sdl_init_failed error=%s", SDL_GetError());
        return 0;
    }
    SDL_Log("AIWNIOS_STAGE=sdl_init_ok");

    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "0");
    g_window = SDL_CreateWindow(
        "Trash Survivors",
        SDL_WINDOWPOS_CENTERED,
        SDL_WINDOWPOS_CENTERED,
        480,
        800,
        SDL_WINDOW_SHOWN | SDL_WINDOW_RESIZABLE | SDL_WINDOW_ALLOW_HIGHDPI
    );
    if (g_window == NULL) {
        SDL_Log("AIWNIOS_STAGE=window_create_failed error=%s", SDL_GetError());
        SDL_Quit();
        return 0;
    }
    SDL_Log("AIWNIOS_STAGE=window_create_ok");

    g_renderer = SDL_CreateRenderer(
        g_window,
        -1,
        SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC
    );
    if (g_renderer == NULL) {
        g_renderer = SDL_CreateRenderer(g_window, -1, SDL_RENDERER_SOFTWARE);
    }
    if (g_renderer == NULL) {
        SDL_Log("AIWNIOS_STAGE=renderer_create_failed error=%s", SDL_GetError());
        SDL_DestroyWindow(g_window);
        g_window = NULL;
        SDL_Quit();
        return 0;
    }

    SDL_Log("AIWNIOS_STAGE=renderer_create_ok");
    SDL_SetRenderDrawBlendMode(g_renderer, SDL_BLENDMODE_BLEND);
    PlatformAudioStartInternal();
    SDL_Log("AIWNIOS_STAGE=platform_start_ready");
    return 1;
}

void PlatformShutdown(void)
{
    SDL_Log("AIWNIOS_STAGE=platform_shutdown_enter");
    PlatformAudioStopInternal();
    if (g_renderer != NULL) {
        SDL_DestroyRenderer(g_renderer);
        g_renderer = NULL;
    }
    if (g_window != NULL) {
        SDL_DestroyWindow(g_window);
        g_window = NULL;
    }
    SDL_Quit();
}

static void PlatformGetSize(int *width, int *height)
{
    if (g_renderer != NULL) {
        SDL_GetRendererOutputSize(g_renderer, width, height);
    } else if (g_window != NULL) {
        SDL_GetWindowSize(g_window, width, height);
    } else {
        *width = 480;
        *height = 800;
    }
}

double PlatformWidth(void)
{
    int width = 0;
    int height = 0;
    PlatformGetSize(&width, &height);
    return (double)width;
}

double PlatformHeight(void)
{
    int width = 0;
    int height = 0;
    PlatformGetSize(&width, &height);
    return (double)height;
}

int64_t PlatformTicksMs(void)
{
    return (int64_t)SDL_GetTicks64();
}

/* Event kinds: 1 down, 2 move, 3 up, 4 resize, 5 quit. */
int64_t PlatformPollEvent(int64_t *kind, int64_t *pointer, double *x, double *y)
{
    SDL_Event event;
    int width = 0;
    int height = 0;

    while (SDL_PollEvent(&event)) {
        PlatformGetSize(&width, &height);
        if (event.type == SDL_QUIT) {
            *kind = 5;
            *pointer = -1;
            *x = 0.0;
            *y = 0.0;
            return 1;
        }

        if (event.type == SDL_FINGERDOWN ||
            event.type == SDL_FINGERMOTION ||
            event.type == SDL_FINGERUP) {
            *kind = event.type == SDL_FINGERDOWN ? 1 :
                    event.type == SDL_FINGERMOTION ? 2 : 3;
            *pointer = (int64_t)event.tfinger.fingerId;
            *x = (double)event.tfinger.x * (double)width;
            *y = (double)event.tfinger.y * (double)height;
            return 1;
        }

        if (event.type == SDL_MOUSEBUTTONDOWN || event.type == SDL_MOUSEBUTTONUP) {
            *kind = event.type == SDL_MOUSEBUTTONDOWN ? 1 : 3;
            *pointer = -1;
            *x = (double)event.button.x;
            *y = (double)event.button.y;
            return 1;
        }

        if (event.type == SDL_MOUSEMOTION) {
            *kind = 2;
            *pointer = -1;
            *x = (double)event.motion.x;
            *y = (double)event.motion.y;
            return 1;
        }

        if (event.type == SDL_WINDOWEVENT &&
            (event.window.event == SDL_WINDOWEVENT_SIZE_CHANGED ||
             event.window.event == SDL_WINDOWEVENT_RESIZED)) {
            *kind = 4;
            *pointer = -1;
            *x = (double)event.window.data1;
            *y = (double)event.window.data2;
            return 1;
        }
    }
    return 0;
}

void PlatformClear(uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    if (g_renderer == NULL) return;
    SDL_SetRenderDrawColor(g_renderer, r, g, b, a);
    SDL_RenderClear(g_renderer);
}

void PlatformRect(double x, double y, double width, double height,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    if (g_renderer == NULL) return;
    SDL_FRect rect = {(float)x, (float)y, (float)width, (float)height};
    SDL_SetRenderDrawColor(g_renderer, r, g, b, a);
    SDL_RenderFillRectF(g_renderer, &rect);
}

void PlatformLine(double x1, double y1, double x2, double y2,
                  uint8_t r, uint8_t g, uint8_t b, uint8_t a)
{
    if (g_renderer == NULL) return;
    SDL_SetRenderDrawColor(g_renderer, r, g, b, a);
    SDL_RenderDrawLineF(g_renderer, (float)x1, (float)y1, (float)x2, (float)y2);
}

void PlatformPresent(void)
{
    static unsigned long long present_count = 0;
    if (g_renderer != NULL) {
        SDL_RenderPresent(g_renderer);
        ++present_count;
        if (present_count == 1)
            SDL_Log("AIWNIOS_STAGE=first_frame_presented");
    }
}
