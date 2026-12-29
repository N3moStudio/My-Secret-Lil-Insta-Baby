#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: ./inject.sh <Instagram.ipa> <FakeCover.dylib>"
  exit 1
fi

IPA="$1"
DYLIB="$2"
WORK="unpacked"
OUT="Instagram2-modded.ipa"
DYLIB_NAME="$(basename "$DYLIB")"
LOAD_PATH="@executable_path/$DYLIB_NAME"

[ -f "$IPA" ] || { echo "IPA not found: $IPA"; exit 1; }
[ -f "$DYLIB" ] || { echo "Dylib not found: $DYLIB"; exit 1; }

if command -v optool >/dev/null 2>&1; then
  INJECTOR="optool"
elif command -v insert_dylib >/dev/null 2>&1; then
  INJECTOR="insert_dylib"
else
  echo "Install optool or insert_dylib first (for example: brew install optool, or build insert_dylib from https://github.com/Tyilo/insert_dylib)."
  exit 1
fi

# The dylib must be a plain arm64 dylib so it matches the arm64 Instagram
# executable. Skip the check if lipo is not available on this machine.
if command -v lipo >/dev/null 2>&1; then
  ARCHS="$(lipo -archs "$DYLIB" 2>/dev/null || true)"
  case " $ARCHS " in
    *" arm64 "*)
      ;;
    *)
      echo "Dylib is not arm64 (found: ${ARCHS:-unknown}): $DYLIB"
      exit 1
      ;;
  esac
fi

trap 'rm -rf "$WORK"' EXIT

rm -rf "$WORK" "$OUT"
mkdir -p "$WORK"
unzip -q "$IPA" -d "$WORK"

APP="$(find "$WORK/Payload" -maxdepth 1 -mindepth 1 -type d -name '*.app' -print -quit)"
[ -n "$APP" ] || { echo "No .app found in Payload"; exit 1; }

BIN="$APP/$(basename "$APP" .app)"
[ -f "$BIN" ] || { echo "Executable not found: $BIN"; exit 1; }

cp "$DYLIB" "$APP/$DYLIB_NAME"

if [ "$INJECTOR" = "optool" ]; then
  optool install -c load -p "$LOAD_PATH" -t "$BIN"
else
  # --all-yes skips the "dylib path doesn't exist" prompt: the load path is
  # @executable_path/..., which only exists inside the installed app bundle.
  insert_dylib --inplace --all-yes "$LOAD_PATH" "$BIN"
fi

(cd "$WORK" && zip -qr "../$OUT" Payload)
echo "Created $OUT"
echo "Injected $LOAD_PATH and copied $DYLIB_NAME into $(basename "$APP")."
echo "Now sign it with bundle ID com.yourname.ig2 (FlareStore/SideStore). Do not edit after signing."
