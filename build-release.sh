#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ -z "${JAVA_HOME:-}" ] && [ -d "/opt/jdk-17" ]; then
    export JAVA_HOME="/opt/jdk-17"
    export PATH="$JAVA_HOME/bin:$PATH"
fi

if [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -d "/opt/android-sdk" ]; then
    export ANDROID_SDK_ROOT="/opt/android-sdk"
fi

if [ -z "${JITPACK_NDK_VERSION:-}" ] && [ -d "${ANDROID_SDK_ROOT:-}/ndk" ]; then
    DETECTED_NDK="$(ls -1 "${ANDROID_SDK_ROOT}/ndk" 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -n "$DETECTED_NDK" ]; then
        export JITPACK_NDK_VERSION="$DETECTED_NDK"
    fi
fi

export TERMUX_SPLIT_APKS_FOR_RELEASE_BUILDS="${TERMUX_SPLIT_APKS_FOR_RELEASE_BUILDS:-1}"
COMMIT_SHORT="$(git rev-parse --short=7 HEAD)"
BASE_VER="$(grep -m 1 -E '^\s*versionName "' app/build.gradle | sed -E 's/.*"([^"]+)".*/\1/')"
export TERMUX_APP_VERSION_NAME="${TERMUX_APP_VERSION_NAME:-${BASE_VER}+custom.${COMMIT_SHORT}}"
export TERMUX_APK_VERSION_TAG="${TERMUX_APK_VERSION_TAG:-v${TERMUX_APP_VERSION_NAME}}"

GRADLE_EXTRA_ARGS=("-Pandroid.builder.sdkDownload=false")
if [ "$(uname -m)" = "aarch64" ] && [ -x "/usr/bin/aapt2" ]; then
    GRADLE_EXTRA_ARGS+=("-Pandroid.aapt2FromMavenOverride=/usr/bin/aapt2")
fi

./gradlew --no-daemon "${GRADLE_EXTRA_ARGS[@]}" assembleRelease "$@"

echo ""
echo "Built release APKs in: $SCRIPT_DIR/app/build/outputs/apk/release/"
ls -lh "$SCRIPT_DIR/app/build/outputs/apk/release/"*.apk
