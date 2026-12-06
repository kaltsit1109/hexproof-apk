<#
.SYNOPSIS
    Cross-compile the Hexproof Qt client for Android and produce an APK.

.DESCRIPTION
    Configures apps/client-qt with the Qt for Android toolchain and builds the
    `apk` target that qt_add_executable generates. Nothing here mutates the
    source tree; output lands in -BuildDir.

.EXAMPLE
    pwsh tools/build-android.ps1 `
        -QtAndroid C:\Qt\6.11.2\android_arm64_v8a `
        -QtHost    C:\Qt\6.11.2\mingw_64 `
        -AndroidSdk C:\Android\sdk `
        -AndroidNdk C:\Android\sdk\ndk\26.3.11579264
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$QtAndroid,
    [string]$QtHost = "",
    [Parameter(Mandatory = $true)][string]$AndroidSdk,
    [Parameter(Mandatory = $true)][string]$AndroidNdk,
    [string]$JavaHome = $env:JAVA_HOME,
    [string]$BuildDir = "build-android",
    [ValidateSet("apk", "aab")][string]$Target = "apk",
    [switch]$Fresh
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot

function Assert-Dir([string]$Path, [string]$What) {
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "$What not found: $Path"
    }
}

Assert-Dir $QtAndroid "Qt for Android kit"
Assert-Dir $AndroidSdk "Android SDK"
Assert-Dir $AndroidNdk "Android NDK"

if ($JavaHome) { Assert-Dir $JavaHome "JAVA_HOME" }

$toolchain = Join-Path $QtAndroid "lib\cmake\Qt6\qt.toolchain.cmake"
if (-not (Test-Path -LiteralPath $toolchain)) {
    throw "Qt Android toolchain file missing: $toolchain`nIs -QtAndroid pointing at android_arm64_v8a rather than the host kit?"
}

$cmake = (Get-Command cmake -ErrorAction SilentlyContinue).Source
if (-not $cmake) { throw "cmake not on PATH (3.21+ required)" }

$ninja = (Get-Command ninja -ErrorAction SilentlyContinue).Source
if (-not $ninja) { throw "ninja not on PATH" }

$buildPath = Join-Path $repo $BuildDir
if ($Fresh -and (Test-Path -LiteralPath $buildPath)) {
    Write-Host "removing $buildPath"
    Remove-Item -LiteralPath $buildPath -Recurse -Force
}

$configure = @(
    "-S", (Join-Path $repo "apps\client-qt"),
    "-B", $buildPath,
    "-G", "Ninja",
    "-DCMAKE_TOOLCHAIN_FILE=$toolchain",
    "-DANDROID_SDK_ROOT=$AndroidSdk",
    "-DANDROID_NDK_ROOT=$AndroidNdk",
    "-DCMAKE_BUILD_TYPE=Release",
    "-DHEXPROOF_BUILD_FORGE_HOST=OFF"
)
if ($QtHost) { $configure += "-DQT_HOST_PATH=$QtHost" }
if ($JavaHome) { $env:JAVA_HOME = $JavaHome }

Write-Host "`n=== configure ===" -ForegroundColor Cyan
& $cmake @configure
if ($LASTEXITCODE -ne 0) { throw "cmake configure failed ($LASTEXITCODE)" }

Write-Host "`n=== build target: $Target ===" -ForegroundColor Cyan
& $cmake --build $buildPath --target $Target
if ($LASTEXITCODE -ne 0) { throw "build failed ($LASTEXITCODE)" }

$apks = Get-ChildItem -Path $buildPath -Recurse -Filter "*.apk" -ErrorAction SilentlyContinue
if ($apks) {
    Write-Host "`n=== artifacts ===" -ForegroundColor Green
    $apks | ForEach-Object { "{0}  ({1:N1} MB)" -f $_.FullName, ($_.Length / 1MB) }
} else {
    Write-Warning "No .apk found under $buildPath - inspect the build log above."
}
