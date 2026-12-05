#!/bin/bash
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
BUNDLE="/Library/GPUBundles/NVMTLDriver.bundle"
BACKUP="/Library/GPUBundles/NVMTLDriver.bundle.bak"
BIN="$BUNDLE/Contents/MacOS/NVMTLDriver"
DYLIB="$BUNDLE/Contents/MacOS/libnvmtl_fix.dylib"
[ -f "$BIN" ] || { echo "[ERROR] NVMTLDriver.bundle not found."; read -p "Enter..."; exit 1; }
echo "1) Install Fix  2) Restore Backup  3) Exit"
read -p "Select [1-3]: " C
if [ "$C" = "1" ]; then
  sudo -v
  [ -d "$BACKUP" ] || sudo cp -R "$BUNDLE" "$BACKUP"
  sudo cp "$DIR/bin/libnvmtl_fix.dylib" "$DYLIB"
  otool -L "$BIN" | grep -q "libnvmtl_fix.dylib" || sudo install_name_tool -change /usr/lib/libiconv.2.dylib @loader_path/libnvmtl_fix.dylib "$BIN"
  sudo codesign -f -s - "$DYLIB" && sudo codesign -f -s - "$BIN"
  echo "[DONE] Restart Apple Music (Cmd+Q)."
elif [ "$C" = "2" ]; then
  sudo -v
  if [ -d "$BACKUP" ]; then sudo rm -rf "$BUNDLE" && sudo mv "$BACKUP" "$BUNDLE"
  else sudo install_name_tool -change @loader_path/libnvmtl_fix.dylib /usr/lib/libiconv.2.dylib "$BIN" 2>/dev/null || true; sudo rm -f "$DYLIB"; sudo codesign -f -s - "$BIN"; fi
  echo "[DONE] Restored."
fi
read -p "Press Enter to close..."
