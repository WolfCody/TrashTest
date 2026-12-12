package com.wolfcody.trashsurvivors;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Installs and verifies the Aiwnios runtime before the SDL Activity class is loaded.
 *
 * Keeping this as a separate launcher means an asset-install error cannot be
 * hidden by starting SDL anyway, and a native SDL crash cannot occur before
 * the installer has reported success.
 */
public final class AiwniosBootstrapActivity extends Activity {
    private static final String TAG = "AiwniosBootstrap";
    private static final ExecutorService INSTALL_EXECUTOR =
            Executors.newSingleThreadExecutor();
    private final Handler mainThread = new Handler(Looper.getMainLooper());

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Log.i(TAG, "AIWNIOS_STAGE=bootstrap_activity_enter runtimeEnabled="
                + BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED);

        if (!BuildConfig.AIWNIOS_ANDROID_RUNTIME_ENABLED) {
            launchGame();
            return;
        }

        showPreparing();
        INSTALL_EXECUTOR.execute(() -> {
            try {
                AiwniosAssetInstaller.install(getApplicationContext());
                mainThread.post(() -> {
                    if (isFinishing() || isDestroyed()) return;
                    Log.i(TAG, "AIWNIOS_STAGE=bootstrap_assets_ready");
                    launchGame();
                });
            } catch (Exception error) {
                Log.e(TAG, "AIWNIOS_STAGE=bootstrap_failed", error);
                mainThread.post(() -> {
                    if (!isFinishing() && !isDestroyed()) showFailure(error);
                });
            }
        });
    }

    private void launchGame() {
        Log.i(TAG, "AIWNIOS_STAGE=bootstrap_launch_sdl_activity");
        Intent intent = new Intent(this, MainActivity.class);
        startActivity(intent);
        finish();
    }

    private void showPreparing() {
        int padding = (int) (24.0f * getResources().getDisplayMetrics().density);
        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER);
        content.setPadding(padding, padding, padding, padding);

        TextView title = new TextView(this);
        title.setText("Preparing HolyC runtime");
        title.setTextSize(22);
        content.addView(title);

        ProgressBar progress = new ProgressBar(this);
        progress.setIndeterminate(true);
        content.addView(progress);

        TextView detail = new TextView(this);
        detail.setText("Installing and verifying game files. This may take a moment.");
        detail.setTextSize(14);
        detail.setPadding(0, padding / 2, 0, 0);
        content.addView(detail);

        setContentView(content);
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
