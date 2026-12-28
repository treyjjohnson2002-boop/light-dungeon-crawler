#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/builds/web"
PRESET_NAME="Web (iPhone PWA)"

find_godot() {
  if [[ -n "${GODOT_BIN:-}" ]] && command -v "${GODOT_BIN}" >/dev/null 2>&1; then
    echo "${GODOT_BIN}"
    return 0
  fi
  for candidate in godot4 godot /Applications/Godot.app/Contents/MacOS/Godot; do
    if command -v "${candidate}" >/dev/null 2>&1 || [[ -x "${candidate}" ]]; then
      echo "${candidate}"
      return 0
    fi
  done
  return 1
}

GODOT_CMD="$(find_godot || true)"
if [[ -z "${GODOT_CMD}" ]]; then
  echo "Error: Godot 4 executable not found."
  echo "Install Godot 4.3+ (recommended for single-threaded iOS Safari Web export) or set GODOT_BIN=/path/to/godot."
  exit 1
fi

mkdir -p "${OUT_DIR}"

echo "==> Exporting '${PRESET_NAME}' with ${GODOT_CMD}..."
"${GODOT_CMD}" --headless --path "${ROOT_DIR}" --export-release "${PRESET_NAME}" "${OUT_DIR}/index.html"

echo "==> Bundling iPhone PWA manifest, icons & cache-reset worker..."
cp "${ROOT_DIR}/export/web/manifest.webmanifest" "${OUT_DIR}/manifest.webmanifest"
cp "${ROOT_DIR}/export/web/index.service.worker.js" "${OUT_DIR}/index.service.worker.js"
cp "${ROOT_DIR}/assets/mobile/apple-touch-icon-180.png" "${OUT_DIR}/apple-touch-icon-180.png"
cp "${ROOT_DIR}/assets/mobile/icon-192.png" "${OUT_DIR}/icon-192.png"
cp "${ROOT_DIR}/assets/mobile/icon-512.png" "${OUT_DIR}/icon-512.png"
cp "${ROOT_DIR}/assets/mobile/icon-144.png" "${OUT_DIR}/icon-144.png"

echo ""
echo "iPhone PWA build ready in: ${OUT_DIR}"
echo "Next steps:"
echo "  1. Local Wi-Fi test:  python3 tools/serve_iphone_lan.py"
echo "  2. Deploy online:     drag builds/web/ onto https://app.netlify.com/drop (or push to GitHub Actions)"
echo "  3. On iPhone Safari:  open URL -> Share -> Add to Home Screen"
