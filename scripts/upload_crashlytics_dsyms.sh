#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARTIFACTS_DIR="${1:-$ROOT_DIR/build-output}"
GSP_PATH="${GSP_PATH:-$ROOT_DIR/submodules/TelegramUI/Resources/GoogleService-Info.plist}"
UPLOAD_SYMBOLS_PATH="${UPLOAD_SYMBOLS_PATH:-$ROOT_DIR/.build/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols}"

if [[ ! -x "$UPLOAD_SYMBOLS_PATH" ]]; then
  echo "error: upload-symbols not found at: $UPLOAD_SYMBOLS_PATH"
  echo "Run: swift package resolve"
  exit 1
fi

if [[ ! -f "$GSP_PATH" ]]; then
  echo "error: GoogleService-Info.plist not found at: $GSP_PATH"
  exit 1
fi

if [[ ! -d "$ARTIFACTS_DIR" ]]; then
  echo "error: artifacts directory does not exist: $ARTIFACTS_DIR"
  exit 1
fi

TEMP_DIR=""
SEARCH_DIR="$ARTIFACTS_DIR"
DSYMS_ZIP="$ARTIFACTS_DIR/Telegram.DSYMs.zip"

cleanup() {
  if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
    rm -rf "$TEMP_DIR"
  fi
}
trap cleanup EXIT

if [[ -f "$DSYMS_ZIP" ]]; then
  TEMP_DIR="$(mktemp -d)"
  unzip -oq "$DSYMS_ZIP" -d "$TEMP_DIR"
  SEARCH_DIR="$TEMP_DIR"
fi

DSYM_PATHS=()
while IFS= read -r path; do
  DSYM_PATHS+=("$path")
done < <(find "$SEARCH_DIR" -type d -name "*.dSYM" | sort)

if [[ ${#DSYM_PATHS[@]} -eq 0 ]]; then
  echo "error: no .dSYM directories found in: $SEARCH_DIR"
  exit 1
fi

echo "Uploading ${#DSYM_PATHS[@]} dSYM bundles to Crashlytics..."
for dsym in "${DSYM_PATHS[@]}"; do
  echo "-> $dsym"
  "$UPLOAD_SYMBOLS_PATH" -gsp "$GSP_PATH" -p ios "$dsym"
done

echo "Done."
