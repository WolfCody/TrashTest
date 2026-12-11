package com.wolfcody.trashsurvivors;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/**
 * Installs and verifies the Aiwnios runtime before the SDL Activity class is loaded.
 *
 * Keeping this as a separate launcher means an asset-install error cannot be
 * hidden by starting SDL anyway, and a native SDL crash cannot occur before
 * the installer has reported success.
 */
public final class AiwniosBootstrapActivity extends Activity {
    private static final String TAG = "AiwniosBootstrap";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Log.i(TAG, "AIWNIOS_STAGE=bootstrap_activity_enter runtimeEnabled="
                + BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED);

        if (!BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED) {
            launchGame();
            return;
        }

        try {
            AiwniosAssetInstaller.install(this);
            Log.i(TAG, "AIWNIOS_STAGE=bootstrap_assets_ready");
            launchGame();
        } catch (Exception error) {
            Log.e(TAG, "AIWNIOS_STAGE=bootstrap_failed", error);
            showFailure(error);
        }
    }

    private void launchGame() {
        Log.i(TAG, "AIWNIOS_STAGE=bootstrap_launch_sdl_activity");
        Intent intent = new Intent(this, MainActivity.class);
        startActivity(intent);
        finish();
    }

    private void showFailure(Exception error) {
        int padding = (int) (24.0f * getResources().getDisplayMetrics().density);
        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER_VERTICAL);
        content.setPadding(padding, padding, padding, padding);

        TextView title = new TextView(this);
        title.setText("Aiwnios runtime could not be prepared");
        title.setTextSize(22);
        content.addView(title);

        TextView detail = new TextView(this);
        detail.setText(error.getClass().getSimpleName() + ": "
                + String.valueOf(error.getMessage())
                + "\n\nThe SDL/HolyC runtime was not started. "
                + "This is an asset-install failure, not a game crash.");
        detail.setTextSize(14);
        detail.setPadding(0, padding / 2, 0, padding);
        content.addView(detail);

        Button retry = new Button(this);
        retry.setText("Retry runtime installation");
        retry.setOnClickListener(view -> recreate());
        content.addView(retry);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(content);
        setContentView(scroll);
    }
}
