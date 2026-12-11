package com.wolfcody.trashsurvivors;

import android.content.Context;
import android.content.res.AssetManager;
import android.os.SystemClock;
import android.util.Log;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

/** Installs the packaged Aiwnios T: drive into private app storage before SDL starts. */
final class AiwniosAssetInstaller {
    private static final String TAG = "AiwniosAssets";
    private static final String ASSET_ROOT = "T";
    private static final String REVISION_ASSET = ASSET_ROOT + "/AIWNIOS_ASSET_REVISION";

    private AiwniosAssetInstaller() {
    }

    static void install(Context context) throws IOException {
        long installStarted = SystemClock.elapsedRealtime();
        AssetManager assets = context.getAssets();
        Log.i(TAG, "AIWNIOS_STAGE=asset_install_enter filesDir="
                + context.getFilesDir().getAbsolutePath());
        String revision = readAssetText(assets, REVISION_ASSET);
        if (revision.isEmpty()) {
            throw new IOException("The Aiwnios asset revision marker is empty");
        }

        File parent = new File(context.getFilesDir(), "aiwnios");
        if (!parent.isDirectory() && !parent.mkdirs()) {
            throw new IOException("Cannot create Aiwnios storage directory: " + parent);
        }

        File destination = new File(parent, ASSET_ROOT);
        File installedRevision = new File(destination, ".installed-revision");
        if (revision.equals(readFileText(installedRevision))) {
            try {
                verifyTDrive(destination);
                long[] totals = measureTree(destination);
                Log.i(TAG, "AIWNIOS_STAGE=asset_install_reused revision=" + revision
                        + " files=" + totals[0] + " bytes=" + totals[1]
                        + " elapsedMs=" + (SystemClock.elapsedRealtime() - installStarted));
                return;
            } catch (IOException incompleteInstall) {
                Log.w(TAG, "Installed revision marker exists but T: drive is incomplete; "
                        + "reinstalling", incompleteInstall);
            }
        }

        File staging = new File(parent, ASSET_ROOT + ".staging");
        File backup = new File(parent, ASSET_ROOT + ".backup");
        deleteRecursively(staging);
        if (!staging.mkdirs()) {
            throw new IOException("Cannot create staging T: drive: " + staging);
        }

        try {
            Log.i(TAG, "AIWNIOS_STAGE=asset_copy_begin revision=" + revision);
            copyAssetTree(assets, ASSET_ROOT, staging);
            verifyTDrive(staging);
            long[] totals = measureTree(staging);
            Log.i(TAG, "AIWNIOS_STAGE=asset_copy_verified files=" + totals[0]
                    + " bytes=" + totals[1]);
            writeFileText(new File(staging, ".installed-revision"), revision);

            deleteRecursively(backup);
            boolean hadPrevious = destination.exists();
            if (hadPrevious && !destination.renameTo(backup)) {
                throw new IOException("Cannot move previous Aiwnios T: drive aside");
            }
            if (!staging.renameTo(destination)) {
                if (hadPrevious) {
                    // Best-effort rollback: preserve the last complete installation.
                    backup.renameTo(destination);
                }
                throw new IOException("Cannot atomically install the new Aiwnios T: drive");
            }
            deleteRecursively(backup);
            long elapsed = SystemClock.elapsedRealtime() - installStarted;
            Log.i(TAG, "AIWNIOS_STAGE=asset_install_complete revision=" + revision
                    + " elapsedMs=" + elapsed);
        } catch (IOException | RuntimeException error) {
            deleteRecursively(staging);
            throw error;
        }
    }

    private static void requireFile(File file, boolean nonempty) throws IOException {
        if (!file.isFile()) {
            throw new IOException("Required Aiwnios file is missing: " + file);
        }
        if (nonempty && file.length() <= 0) {
            throw new IOException("Required Aiwnios file is empty: " + file);
        }
    }

    private static void verifyTDrive(File root) throws IOException {
        requireFile(new File(root, "HCRT2.BIN"), true);
        requireFile(new File(root, "HCRT2.DBG.Z"), true);
        requireFile(new File(root, "Headers.HH"), false);
        requireFile(new File(root, "Src/Headers.HH"), false);
        requireFile(new File(root, "Src/KernelA.HH"), true);
        requireFile(new File(root, "Src/CompilerA.HH"), true);
        requireFile(new File(root, "God/Vocab.DD"), true);
        requireFile(new File(root, "TrashSurvivors/AiwniosGameBoot.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/00_types.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/01_platform.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/10_primitives.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/15_run_director.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/20_game.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/30_render.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/90_launcher.HC"), true);
        requireFile(new File(root, "TrashSurvivors/src/99_entry.HC"), true);
    }

    private static long[] measureTree(File root) throws IOException {
        long[] totals = new long[] {0L, 0L};
        measureTreeInto(root, totals);
        return totals;
    }

    private static void measureTreeInto(File file, long[] totals) throws IOException {
        if (file.isDirectory()) {
            File[] children = file.listFiles();
            if (children == null) {
                throw new IOException("Cannot inspect Aiwnios directory: " + file);
            }
            for (File child : children) {
                measureTreeInto(child, totals);
            }
            return;
        }
        totals[0] += 1L;
        totals[1] += file.length();
    }

    private static void copyAssetTree(AssetManager assets, String assetPath, File output)
            throws IOException {
        String[] children = assets.list(assetPath);
        if (children != null && children.length > 0) {
            if (!output.isDirectory() && !output.mkdirs()) {
                throw new IOException("Cannot create asset directory: " + output);
            }
            for (String child : children) {
                copyAssetTree(assets, assetPath + "/" + child, new File(output, child));
            }
            return;
        }

        try (InputStream input = assets.open(assetPath)) {
            File parent = output.getParentFile();
            if (parent != null && !parent.isDirectory() && !parent.mkdirs()) {
                throw new IOException("Cannot create asset parent directory: " + parent);
            }
            try (FileOutputStream target = new FileOutputStream(output)) {
                byte[] buffer = new byte[32 * 1024];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    target.write(buffer, 0, count);
                }
                target.getFD().sync();
            }
        } catch (FileNotFoundException directoryAsset) {
            // AssetManager.list() returns an empty array for an empty directory.
            if (!output.isDirectory() && !output.mkdirs()) {
                throw new IOException("Cannot create empty asset directory: " + output);
            }
        }
    }

    private static String readAssetText(AssetManager assets, String path) throws IOException {
        try (InputStream input = assets.open(path);
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[1024];
            int count;
            while ((count = input.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
            return output.toString(StandardCharsets.UTF_8.name()).trim();
        }
    }

    private static String readFileText(File file) throws IOException {
        if (!file.isFile()) {
            return "";
        }
        try (FileInputStream input = new FileInputStream(file);
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[1024];
            int count;
            while ((count = input.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
            return output.toString(StandardCharsets.UTF_8.name()).trim();
        }
    }

    private static void writeFileText(File file, String value) throws IOException {
        try (FileOutputStream output = new FileOutputStream(file)) {
            output.write(value.getBytes(StandardCharsets.UTF_8));
            output.write('\n');
            output.getFD().sync();
        }
    }

    private static void deleteRecursively(File file) throws IOException {
        if (!file.exists()) {
            return;
        }
        if (file.isDirectory()) {
            File[] children = file.listFiles();
            if (children == null) {
                throw new IOException("Cannot list directory for cleanup: " + file);
            }
            for (File child : children) {
                deleteRecursively(child);
            }
        }
        if (!file.delete()) {
            throw new IOException("Cannot remove stale Aiwnios asset: " + file);
        }
    }
}
