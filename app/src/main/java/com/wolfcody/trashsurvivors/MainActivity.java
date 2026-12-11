package com.wolfcody.trashsurvivors;

import android.os.Bundle;
import android.util.Log;

import org.libsdl.app.SDLActivity;

/** SDL host Activity; runtime assets are installed by AiwniosBootstrapActivity first. */
public final class MainActivity extends SDLActivity {
    private static final String TAG = "TrashSurvivors";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        Log.i(TAG, "AIWNIOS_STAGE=sdl_activity_on_create");
        super.onCreate(savedInstanceState);
        Log.i(TAG, "AIWNIOS_STAGE=sdl_activity_created");
    }
}
