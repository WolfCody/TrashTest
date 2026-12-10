package com.wolfcody.trashsurvivors;

import android.content.Context;
import android.content.res.AssetManager;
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
        AssetManager assets = context.getAssets();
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
            Log.i(TAG, "Aiwnios T: drive is already installed (" + revision + ")");
            return;
        }

        File staging = new File(parent, ASSET_ROOT + ".staging");
        File backup = new File(parent, ASSET_ROOT + ".backup");
        deleteRecursively(staging);
        if (!staging.mkdirs()) {
            throw new IOException("Cannot create staging T: drive: " + staging);
        }

        try {
            copyAssetTree(assets, ASSET_ROOT, staging);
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
            Log.i(TAG, "Installed Aiwnios T: drive (" + revision + ")");
        } catch (IOException | RuntimeException error) {
            deleteRecursively(staging);
            throw error;
        }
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
