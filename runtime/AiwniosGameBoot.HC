/* Aiwnios command-line boot file for the Trash Survivors app.
 * The Android embedding experiment must mount the packaged game at
 * T:/TrashSurvivors and register the Platform* bridge functions before
 * executing this file. The active APK still uses the verified SDL2 path. */

#include "T:/TrashSurvivors/src/00_types.HC"
#include "T:/TrashSurvivors/src/01_platform.HC"
#ifdef AIWNIOS_HCRT_SMOKE
#include "T:/TrashSurvivors/AiwniosPlatformSmoke.HC"
#endif
#include "T:/TrashSurvivors/src/10_primitives.HC"
#include "T:/TrashSurvivors/src/15_run_director.HC"
#include "T:/TrashSurvivors/src/20_game.HC"
#include "T:/TrashSurvivors/src/30_render.HC"
#include "T:/TrashSurvivors/src/99_entry.HC"

GameMain(0, 0);
