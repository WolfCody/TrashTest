#!/usr/bin/env bash
set -euo pipefail

SDL2_TAG="release-2.32.10"
SDL2_DIR="app/libs/SDL2"
ARCHIVE="/tmp/sdl2-$SDL2_TAG.tar.gz"

if [[ -f "$SDL2_DIR/CMakeLists.txt" && -d "$SDL2_DIR/android-project/app/src/main/java/org/libsdl/app" ]]; then
  echo "SDL2 $SDL2_TAG already prepared."
  exit 0
fi

mkdir -p app/libs
curl --fail --location --retry 3 \
  "https://github.com/libsdl-org/SDL/archive/refs/tags/$SDL2_TAG.tar.gz" \
  --output "$ARCHIVE"
tar -xzf "$ARCHIVE" -C app/libs
rm -rf "$SDL2_DIR"
mv "app/libs/SDL-$SDL2_TAG" "$SDL2_DIR"

test -f "$SDL2_DIR/CMakeLists.txt"
test -f "$SDL2_DIR/android-project/app/src/main/java/org/libsdl/app/SDLActivity.java"
echo "SDL2 source $SDL2_TAG is ready."
