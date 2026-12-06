#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Hexproof contributors
#
# Cross-compile the Hexproof Qt client for Android and produce an APK.
#
#   QT_ANDROID=$HOME/Qt/6.11.2/android_arm64_v8a \
#   QT_HOST=$HOME/Qt/6.11.2/gcc_64 \
#   ANDROID_SDK_ROOT=$HOME/Android/Sdk \
#   ANDROID_NDK_ROOT=$HOME/Android/Sdk/ndk/26.3.11579264 \
#   ./tools/build-android.sh
#
# Optional: BUILD_DIR (default build-android), TARGET (apk|aab), FRESH=1.

set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"

: "${QT_ANDROID:?set QT_ANDROID to the Qt android_arm64_v8a kit}"
: "${ANDROID_SDK_ROOT:?set ANDROID_SDK_ROOT}"
: "${ANDROID_NDK_ROOT:?set ANDROID_NDK_ROOT}"

BUILD_DIR="${BUILD_DIR:-build-android}"
TARGET="${TARGET:-apk}"

[[ -d "$QT_ANDROID" ]] || { echo "error: Qt kit not found: $QT_ANDROID" >&2; exit 1; }
[[ -d "$ANDROID_SDK_ROOT" ]] || { echo "error: SDK not found: $ANDROID_SDK_ROOT" >&2; exit 1; }
[[ -d "$ANDROID_NDK_ROOT" ]] || { echo "error: NDK not found: $ANDROID_NDK_ROOT" >&2; exit 1; }

toolchain="$QT_ANDROID/lib/cmake/Qt6/qt.toolchain.cmake"
[[ -f "$toolchain" ]] || {
    echo "error: Qt Android toolchain missing: $toolchain" >&2
    echo "       QT_ANDROID must point at android_arm64_v8a, not the host kit." >&2
    exit 1
}

command -v cmake >/dev/null || { echo "error: cmake not on PATH (3.21+)" >&2; exit 1; }
command -v ninja >/dev/null || { echo "error: ninja not on PATH" >&2; exit 1; }

build_path="$repo/$BUILD_DIR"
if [[ "${FRESH:-0}" == "1" && -d "$build_path" ]]; then
    echo "removing $build_path"
    rm -rf -- "$build_path"
fi

configure=(
    -S "$repo/apps/client-qt"
    -B "$build_path"
    -G Ninja
    -DCMAKE_TOOLCHAIN_FILE="$toolchain"
    -DANDROID_SDK_ROOT="$ANDROID_SDK_ROOT"
    -DANDROID_NDK_ROOT="$ANDROID_NDK_ROOT"
    -DCMAKE_BUILD_TYPE=Release
    -DHEXPROOF_BUILD_FORGE_HOST=OFF
)
[[ -n "${QT_HOST:-}" ]] && configure+=(-DQT_HOST_PATH="$QT_HOST")

echo "=== configure ==="
cmake "${configure[@]}"

echo "=== build target: $TARGET ==="
cmake --build "$build_path" --target "$TARGET"

echo "=== artifacts ==="
find "$build_path" -name '*.apk' -o -name '*.aab' | while read -r f; do
    printf '  %s\n' "$f"
done
