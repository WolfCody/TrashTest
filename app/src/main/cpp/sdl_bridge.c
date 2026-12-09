#include "game_runtime.h"

#include <math.h>
#include <stdint.h>

static SDL_Window *g_window = NULL;
static SDL_Renderer *g_renderer = NULL;

extern int64_t GameMain(int64_t argc, uint8_t **argv);

int SDL_main(int argc, char **argv)
{
    return (int)GameMain((int64_t)argc, (uint8_t **)argv);
}

void HC_Print(const char *message)
{
    SDL_Log("%s", message);
}

int64_t PlatformStart(void)
{
    SDL_SetMainReady();
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER | SDL_INIT_EVENTS) != 0) {
        SDL_Log("SDL_Init failed: %s", SDL_GetError());
        return 0;
    }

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
        SDL_Log("SDL_CreateWindow failed: %s", SDL_GetError());
        SDL_Quit();
        return 0;
    }

    g_renderer = SDL_CreateRenderer(
        g_window,
        -1,
        SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC
    );
    if (g_renderer == NULL) {
        g_renderer = SDL_CreateRenderer(g_window, -1, SDL_RENDERER_SOFTWARE);
    }
    if (g_renderer == NULL) {
        SDL_Log("SDL_CreateRenderer failed: %s", SDL_GetError());
        SDL_DestroyWindow(g_window);
        g_window = NULL;
        SDL_Quit();
        return 0;
    }

    SDL_SetRenderDrawBlendMode(g_renderer, SDL_BLENDMODE_BLEND);
    return 1;
}

void PlatformShutdown(void)
{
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
    if (g_renderer != NULL) SDL_RenderPresent(g_renderer);
}
