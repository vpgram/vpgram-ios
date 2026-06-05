#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="${OUTPUT_DIR:-$ROOT_DIR/build-output}"

if [[ -z "${BUILD_NUMBER:-}" ]]; then
  echo "error: BUILD_NUMBER is required"
  echo "example: BUILD_NUMBER=10 APP_VERSION=1.0.1 scripts/build_appstore_with_crashlytics.sh"
  exit 1
fi

if [[ -z "${APP_VERSION:-}" ]]; then
  echo "error: APP_VERSION is required"
  echo "example: BUILD_NUMBER=10 APP_VERSION=1.0.1 scripts/build_appstore_with_crashlytics.sh"
  exit 1
fi

python3 "$ROOT_DIR/build-system/Make/Make.py" \
  --overrideXcodeVersion \
  --cacheDir="$HOME/telegram-bazel-cache" \
  build \
  --configurationPath="$ROOT_DIR/build-system/appstore-configuration.json" \
  --codesigningInformationPath="$ROOT_DIR/build-input/codesigning" \
  --buildNumber="$BUILD_NUMBER" \
  --appVersion="$APP_VERSION" \
  --configuration=release_arm64 \
  --target=//Telegram:Telegram \
  --outputBuildArtifactsPath="$OUTPUT_DIR"

"$ROOT_DIR/scripts/upload_crashlytics_dsyms.sh" "$OUTPUT_DIR"

echo "Artifacts:"
echo "  $OUTPUT_DIR/Telegram.ipa"
echo "  $OUTPUT_DIR/Telegram.DSYMs.zip"
