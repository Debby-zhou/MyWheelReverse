#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="MyWheelReverse"
APP_VERSION="${APP_VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
BUNDLE_ID="${BUNDLE_ID:-local.mywheelreverse.app}"
MACOS_TARGET="12.0"
SOURCE="${ROOT}/MyWheelReverse.swift"
ICON_SOURCE="${ROOT}/MyWheelReverse-logo.jpg"
DIST="${ROOT}/dist"
DEST="${DIST}/${APP_NAME}.app"
WORK=""
STAGE=""
BACKUP=""

on_exit() {
    local status=$?
    trap - EXIT
    if [[ "${status}" -ne 0 ]]; then
        echo "" >&2
        echo "建置失敗：請保留終端機內第一個 error 起的完整訊息。" >&2
        if [[ -n "${BACKUP}" && -d "${BACKUP}" && ! -e "${DEST}" ]]; then
            /bin/mv "${BACKUP}" "${DEST}" || true
        fi
    fi
    if [[ -n "${STAGE}" && -d "${STAGE}" ]]; then /bin/rm -rf "${STAGE}"; fi
    if [[ -n "${WORK}" && -d "${WORK}" ]]; then /bin/rm -rf "${WORK}"; fi
    exit "${status}"
}
trap on_exit EXIT

if [[ "$(/usr/bin/uname -s)" != "Darwin" ]]; then
    echo "此腳本只能在 macOS 執行。" >&2
    exit 1
fi
for FILE in "${SOURCE}" "${ICON_SOURCE}"; do
    if [[ ! -f "${FILE}" ]]; then
        echo "缺少檔案：${FILE}" >&2
        echo "請將 MyWheelReverse.swift、MyWheelReverse-logo.jpg 與 build.command 放在同一資料夾。" >&2
        exit 1
    fi
done
if [[ ! "${BUNDLE_ID}" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]]; then
    echo "BUNDLE_ID 只能包含英文字母、數字、句點與連字號。" >&2
    exit 1
fi
if [[ ! "${APP_VERSION}" =~ ^[0-9]+(\.[0-9]+){1,2}$ || ! "${BUILD_NUMBER}" =~ ^[0-9]+$ ]]; then
    echo "APP_VERSION 請使用 1.0 或 1.0.0 格式；BUILD_NUMBER 請使用整數。" >&2
    exit 1
fi
if ! /usr/bin/xcrun --find swiftc >/dev/null 2>&1; then
    echo "找不到 Swift 編譯器。請先執行 xcode-select --install，完成安裝後重試。" >&2
    exit 1
fi
for TOOL in /usr/bin/sips /usr/bin/iconutil /usr/bin/plutil /usr/bin/codesign /usr/bin/ditto /usr/bin/xattr; do
    if [[ ! -x "${TOOL}" ]]; then echo "缺少必要的 macOS 工具：${TOOL}" >&2; exit 1; fi
done
ARCH="$(/usr/bin/uname -m)"
case "${ARCH}" in
    arm64|x86_64) ;;
    *) echo "尚未支援這個建置架構：${ARCH}" >&2; exit 1 ;;
esac

CACHE_ROOT="${HOME}/Library/Caches/MyWheelReverseBuild"
/bin/mkdir -p "${CACHE_ROOT}" "${DIST}"
WORK="$(/usr/bin/mktemp -d "${CACHE_ROOT}/build.XXXXXX")"
APP="${WORK}/${APP_NAME}.app"
ICONSET="${WORK}/AppIcon.iconset"
/bin/mkdir -p "${APP}/Contents/MacOS" "${APP}/Contents/Resources" "${ICONSET}"

echo "[1/5] 由原始 JPG 產生 App 圖示…"
for SIZE in 16 32 128 256 512; do
    DOUBLE=$((SIZE * 2))
    /usr/bin/sips -s format png -z "${SIZE}" "${SIZE}" "${ICON_SOURCE}" \
        --out "${ICONSET}/icon_${SIZE}x${SIZE}.png" >/dev/null
    /usr/bin/sips -s format png -z "${DOUBLE}" "${DOUBLE}" "${ICON_SOURCE}" \
        --out "${ICONSET}/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "${ICONSET}" -o "${APP}/Contents/Resources/AppIcon.icns"

echo "[2/5] 產生 App 資訊（${APP_VERSION} / build ${BUILD_NUMBER}）…"
cat > "${APP}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleExecutable</key><string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleName</key><string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key><string>${APP_NAME}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleShortVersionString</key><string>${APP_VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>LSMinimumSystemVersion</key><string>${MACOS_TARGET}</string>
    <key>LSUIElement</key><false/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
/usr/bin/plutil -lint "${APP}/Contents/Info.plist"

echo "[3/5] 編譯 Swift（${ARCH} / macOS ${MACOS_TARGET}+）…"
/usr/bin/xcrun swiftc -swift-version 5 -O \
    -target "${ARCH}-apple-macosx${MACOS_TARGET}" \
    "${SOURCE}" -o "${APP}/Contents/MacOS/${APP_NAME}" \
    -framework AppKit -framework ApplicationServices -framework CoreGraphics

echo "[4/5] 清理新產物的擴充屬性，並進行本機 ad-hoc 簽署…"
/usr/bin/xattr -cr "${APP}"
/usr/bin/codesign --force --sign - "${APP}"
/usr/bin/codesign --verify --strict --verbose=2 "${APP}"

echo "[5/5] 複製已驗證產物至 dist…"
STAGE="$(/usr/bin/mktemp -d "${DIST}/.mywheelreverse.XXXXXX")"
/usr/bin/ditto --norsrc "${APP}" "${STAGE}/${APP_NAME}.app"
/usr/bin/codesign --verify --strict --verbose=2 "${STAGE}/${APP_NAME}.app"
if [[ -e "${DEST}" ]]; then
    BACKUP="${DIST}/${APP_NAME}.backup-$(/bin/date +%Y%m%d-%H%M%S)-$$.app"
    /bin/mv "${DEST}" "${BACKUP}"
fi
/bin/mv "${STAGE}/${APP_NAME}.app" "${DEST}"

echo ""
echo "建置完成：${DEST}"
echo "版本：${APP_VERSION}（build ${BUILD_NUMBER}），架構：${ARCH}"
echo "Bundle ID：${BUNDLE_ID}"
if [[ -n "${BACKUP}" ]]; then echo "舊產物已保留：${BACKUP}"; fi
echo "請先結束舊版，再將新 App 移到 Applications 後開啟並授權。"
echo "此產物僅為本機 ad-hoc 簽署，沒有 Developer ID 簽署或 Apple 公證。"
echo "不會自動安裝、啟動 App、上傳 GitHub 或更改系統權限。"
/usr/bin/open -R "${DEST}" || true
