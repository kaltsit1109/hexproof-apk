<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Hexproof contributors -->
# Android target

This page documents the Android build of the Qt client. The desktop builds are
unaffected: every change sits behind `if(ANDROID)` / `if(NOT ANDROID)` in
`apps/client-qt/CMakeLists.txt`, and the touch interaction layer keys off
`Qt.platform.os`, so desktop pointer behaviour is unchanged.

## Status

The target builds and ships: an `arm64-v8a` APK is produced from the v3.3.0
tree with the toolchain below, installs, launches, and reaches the official
server directory.

## Prerequisites

| Component | Version used |
|---|---|
| Qt for Android | 6.10.3 `android_arm64_v8a` |
| Host Qt (for `qsb`, deployment tools) | 6.10.3 `mingw_64` |
| Android NDK | r27 (27.2.12479018) |
| Android SDK | platform 34 + 35, build-tools 35.0.0 |
| JDK | 21 |
| CMake / Ninja | 4.5 / 1.13 |
| Gradle | 8.14.3 (fetched by androiddeployqt) |

The Android and host Qt must be the same version: the Android kit publishes no
target-side `ShaderTools`, and the build borrows `qsb` from the host kit.

## Build

```powershell
pwsh tools/build-android.ps1 `
    -QtAndroid C:\Qt\6.10.3\android_arm64_v8a `
    -QtHost    C:\Qt\6.10.3\mingw_64 `
    -AndroidSdk C:\Android\sdk `
    -AndroidNdk C:\Android\sdk\ndk\27.2.12479018
```

The script configures `apps/client-qt` with the Qt for Android toolchain and
builds the `apk` target. Useful extra cache variables:

| Variable | Purpose |
|---|---|
| `-DHEXPROOF_ANDROID_OPENSSL_DIR=<dir>` | **Required for networking.** Qt for Android ships no OpenSSL; the TLS backend `dlopen`s `libssl_3.so` at run time, so the APK has to carry `libssl_3.so` and `libcrypto_3.so` for arm64-v8a |
| `-DHEXPROOF_SERVER_DIRECTORY_FILE=<file>` | Embeds the initial server directory. Without it the client starts with no servers and every connection attempt fails |
| `-DHEXPROOF_SERVER_DIRECTORY_FILE` absent + `apps/client-qt/config/servers.json` present | Same effect, picked up automatically |

A usable server directory is the same JSON the desktop release embeds:

```json
{
  "schemaVersion": 2,
  "revision": 8,
  "directoryUrls": ["https://47.97.30.103/hexproof/servers.json"],
  "servers": [
    {
      "id": "server-2",
      "name": "Server 2",
      "url": "wss://47.97.30.103/ws",
      "forge": true,
      "accountRealm": "hexproof-official"
    }
  ]
}
```

### Packaging settings

Set on the `hexproof` target: package `io.github.claystan404.hexproof`,
`versionName` = project version, `versionCode` = major×10000 + minor×100 + patch,
`minSdk` 26, `targetSdk` 34, `compileSdk` 35, ABI `arm64-v8a`.

`compileSdk` is 35 rather than 34 because the Gradle template resolves
`androidx.core:core:1.16.0`, which refuses to compile against an older platform.
The runtime target stays 34.

### Signing

`androiddeployqt` emits an unsigned release APK. Sign it with `apksigner`
(v2 + v3 are enough for minSdk 26). Keep the keystore out of the repository:
`.gitignore` already excludes `*.jks` / `*.keystore`.

## Touch interaction layer

Android has no secondary mouse button and no hover, so both are mapped:

| Gesture | Behaviour |
|---|---|
| Tap a card | Selects it, then opens the same card preview desktop shows on hover; tap the same card again to close |
| Double tap a card | Tap / untap (unchanged) |
| Press and hold | Context menu — the right-click equivalent |
| Two-finger pinch | Resizes battlefield cards (touch cap 175%, desktop stays 125%) |
| Drag | Moves cards; suppressed while a preview is pinned |

`qml/components/ContextTapHandler.qml` is the single entry point for the first
two gestures: it emits `contextRequested(point)` for a right click or a hold,
and stays right-button-only on desktop. `TableCardPresentationController`
tracks a tap-pinned preview so the synthetic hover-exit a touch device sends on
release cannot close it.

## Known gaps

1. **WebP card art.** The Qt kit used here has no `qtimageformats` module, so
   the `qwebp` plugin is absent and `images.mtgch.com` artwork cannot be
   decoded. Installing the module into the Android kit and restoring the
   `qt_import_plugins(hexproof INCLUDE Qt6::QWebpPlugin)` branch fixes it.
2. **Forge rooms.** `HEXPROOF_BUILD_FORGE_HOST` is forced off: the helper is a
   Go binary that spawns a JVM, and the Android app sandbox cannot exec a
   bundled child process reliably. Manual tables work.
3. **Phone layout.** `Main.qml` is designed for 1280×800 with a 900×620
   minimum. A phone in portrait is far narrower, and zone operations assume
   right-click and a large landscape surface. The touch layer above makes the
   client usable, but a compact layout is still separate design work.
4. **Account vault.** No libsecret on Android, so `AccountVault` takes the
   no-vault fallback: login codes are not persisted.
5. **Not covered by the CTest suite.** The tests are desktop-only bindings and
   are skipped for `ANDROID`.

## Verification

Static checks that are cheap and catch most packaging regressions:

```powershell
aapt2 dump badging <apk>          # package, versionCode, minSdk, targetSdk, ABI
apksigner verify --print-certs <apk>
unzip -l <apk> | Select-String 'libssl_3|libcrypto_3|libhexproof'
```

On a device, `adb logcat | findstr hexproof` shows the Qt warnings that matter
(shader compilation, missing image plugins, TLS backend selection).
