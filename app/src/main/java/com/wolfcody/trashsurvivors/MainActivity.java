package com.wolfcody.trashsurvivors;

import android.os.Bundle;
import android.util.Log;

import org.libsdl.app.SDLActivity;

import java.io.IOException;

/** Android entry point; optionally prepares the native Aiwnios T: drive before SDL starts. */
public final class MainActivity extends SDLActivity {
    private static final String TAG = "TrashSurvivors";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        if (BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED) {
            try {
                AiwniosAssetInstaller.install(this);
            } catch (IOException error) {
                // Keep startup deterministic; the native runtime will report the missing drive.
                Log.e(TAG, "Could not prepare the Aiwnios runtime assets", error);
            }
        }
        super.onCreate(savedInstanceState);
    }
}
