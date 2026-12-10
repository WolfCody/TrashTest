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
        Log.i(TAG, "AIWNIOS_STAGE=activity_on_create runtimeEnabled="
                + BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED);
        if (BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED) {
            try {
                AiwniosAssetInstaller.install(this);
                Log.i(TAG, "AIWNIOS_STAGE=activity_assets_ready");
            } catch (IOException | RuntimeException error) {
                // Keep native startup diagnostics available; the C bridge will
                // independently report the first missing T: drive file.
                Log.e(TAG, "AIWNIOS_STAGE=activity_asset_install_failed", error);
            }
        }
        super.onCreate(savedInstanceState);
        Log.i(TAG, "AIWNIOS_STAGE=sdl_activity_created");
    }
}
