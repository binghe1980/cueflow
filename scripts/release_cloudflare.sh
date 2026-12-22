#!/usr/bin/env bash
#
# Build, Developer ID sign, notarize, staple, sign Sparkle appcast, upload DMG
# to Cloudflare R2 (`cueflow-downloads`), verify public SHA-256 byte-for-byte,
# and publish `updates/appcast.xml` to Cloudflare Pages (`cueflow.flowlab.im`).
#
# Aligned with Echo (`Scripts/release_direct.sh`) & CapyMD Cloudflare workflow.
#
# Usage:
#   ./scripts/release_cloudflare.sh                  # Uses version/build from Config/direct-release.env
#   ./scripts/release_cloudflare.sh 1.3.0 6          # Explicit marketing version & build number
#   ./scripts/release_cloudflare.sh 1.3.0 6 --publish # Also uploads DMG to R2 & deploys appcast.xml to Cloudflare
#
set -euo pipefail
export LC_ALL=C

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

source "$ROOT_DIR/Config/direct-release.env"

VERSION="${1:-$CUEFLOW_DIRECT_VERSION}"
VERSION="${VERSION#v}"
BUILD_NUM="${2:-$CUEFLOW_DIRECT_BUILD}"
DO_PUBLISH=false
for arg in "$@"; do
  if [[ "$arg" == "--publish" ]]; then DO_PUBLISH=true; fi
done

echo "==> Running pre-release license & source privacy checks"
if [[ -f "$ROOT_DIR/.git/license-guard/check.py" ]]; then
  python3 "$ROOT_DIR/.git/license-guard/check.py"
fi
if [[ -f "$ROOT_DIR/scripts/check_public_source.py" ]]; then
  python3 "$ROOT_DIR/scripts/check_public_source.py"
fi

DERIVED_DATA_PATH="$ROOT_DIR/build/release"
RELEASE_DIR="$ROOT_DIR/dist/direct/$VERSION"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/Release/Cueflow.app"
STAGING_DIR="$ROOT_DIR/build/dmg-staging"
DMG_NAME="Cueflow-v${VERSION}-macos.dmg"
OUTPUT_DMG="$RELEASE_DIR/$DMG_NAME"
VOLUME_NAME="Cueflow"
ENTITLEMENTS="$ROOT_DIR/Config/Cueflow.entitlements"
ZIP_PATH="$ROOT_DIR/build/Cueflow-${VERSION}-notarize.zip"
NOTARY_PROFILE="${NOTARY_PROFILE:-cueflow-notary}"

SIGN_IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning \
  | awk -F'"' '/Developer ID Application/{print $2; exit}')}"
if [[ -z "$SIGN_IDENTITY" ]]; then
  echo "ERROR: No 'Developer ID Application' certificate found in login keychain." >&2
  exit 1
fi

echo "==> Building Release Cueflow.app v${VERSION} (build ${BUILD_NUM})"
xcodebuild \
  -project "$ROOT_DIR/notchprompt.xcodeproj" \
  -scheme notchprompt \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD_NUM" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGN_IDENTITY="" \
  DEPLOYMENT_POSTPROCESSING=YES \
  STRIP_INSTALLED_PRODUCT=YES \
  STRIP_STYLE=debugging \
  build

[[ -d "$APP_PATH" ]] || { echo "Expected app bundle not found: $APP_PATH" >&2; exit 1; }

APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist")"
APP_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP_PATH/Contents/Info.plist")"
FEED_URL="$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$APP_PATH/Contents/Info.plist")"
[[ "$APP_VERSION" == "$VERSION" && "$APP_BUILD" == "$BUILD_NUM" ]] || {
  echo "Version mismatch in built app ($APP_VERSION / $APP_BUILD vs $VERSION / $BUILD_NUM)" >&2
  exit 1
}
[[ "$FEED_URL" == "$CUEFLOW_UPDATE_FEED_URL" ]] || {
  echo "SUFeedURL mismatch ($FEED_URL vs $CUEFLOW_UPDATE_FEED_URL)" >&2
  exit 1
}

python3 "$ROOT_DIR/scripts/check_release_privacy.py" "$APP_PATH"

SPARKLE_FW="$APP_PATH/Contents/Frameworks/Sparkle.framework"
if [[ -d "$SPARKLE_FW" ]]; then
  echo "==> Signing Sparkle nested components (inside-out)"
  SPARKLE_V="$SPARKLE_FW/Versions/B"
  for item in \
    "$SPARKLE_V/XPCServices/Downloader.xpc" \
    "$SPARKLE_V/XPCServices/Installer.xpc" \
    "$SPARKLE_V/Autoupdate" \
    "$SPARKLE_V/Updater.app"; do
    if [[ -e "$item" ]]; then
      codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$item"
    fi
  done
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$SPARKLE_FW"
fi

while IFS= read -r -d '' f; do
  if file "$f" | grep -q "Mach-O"; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$f"
  fi
done < <(find "$APP_PATH/Contents" -type f ! -path "$APP_PATH/Contents/MacOS/*" ! -path "$SPARKLE_FW/*" -print0)

echo "==> Signing & notarizing Cueflow.app"
codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --sign "$SIGN_IDENTITY" "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

rm -f "$ZIP_PATH"
/usr/bin/ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"
xcrun notarytool submit "$ZIP_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP_PATH"
xcrun stapler validate "$APP_PATH"

echo "==> Packaging, signing & notarizing $OUTPUT_DMG"
mkdir -p "$RELEASE_DIR"
rm -rf "$STAGING_DIR"; mkdir -p "$STAGING_DIR"
rm -f "$OUTPUT_DMG"
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
hdiutil create -volname "$VOLUME_NAME" -srcfolder "$STAGING_DIR" -ov -format UDZO "$OUTPUT_DMG"

codesign --force --timestamp --sign "$SIGN_IDENTITY" "$OUTPUT_DMG"
xcrun notarytool submit "$OUTPUT_DMG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$OUTPUT_DMG"
xcrun stapler validate "$OUTPUT_DMG"

# Copy optional release notes (.html or .md) next to DMG so generate_appcast embeds them
if [[ -f "$ROOT_DIR/docs/releases/${VERSION}.html" ]]; then
  cp "$ROOT_DIR/docs/releases/${VERSION}.html" "$RELEASE_DIR/Cueflow-v${VERSION}-macos.html"
elif [[ -f "$ROOT_DIR/dist/RELEASE_NOTES_v${VERSION}.md" ]]; then
  cp "$ROOT_DIR/dist/RELEASE_NOTES_v${VERSION}.md" "$RELEASE_DIR/Cueflow-v${VERSION}-macos.md"
fi

GENERATE_APPCAST="$(find "$DERIVED_DATA_PATH" "$ROOT_DIR/.build-dd" -name "generate_appcast" 2>/dev/null | head -n 1)"
if [[ -z "$GENERATE_APPCAST" ]]; then
  echo "ERROR: Sparkle generate_appcast binary not found in DerivedData." >&2
  exit 1
fi

echo "==> Generating Ed25519-signed Sparkle appcast.xml"
"$GENERATE_APPCAST" \
  --maximum-deltas 0 \
  --embed-release-notes \
  --download-url-prefix "${CUEFLOW_R2_PUBLIC_URL}/releases/" \
  --link "${CUEFLOW_SITE_URL}" \
  "$RELEASE_DIR"

LOCAL_SHA="$(shasum -a 256 "$OUTPUT_DMG" | awk '{print $1}')"
(cd "$RELEASE_DIR" && shasum -a 256 "$DMG_NAME") > "$RELEASE_DIR/SHA256SUMS-v${VERSION}.txt"
mkdir -p "$ROOT_DIR/dist"
cp "$OUTPUT_DMG" "$ROOT_DIR/dist/$DMG_NAME"
cp "$RELEASE_DIR/SHA256SUMS-v${VERSION}.txt" "$ROOT_DIR/dist/SHA256SUMS-v${VERSION}.txt"
echo "==> Syncing notarized Cueflow.app to project root"
rm -rf "$ROOT_DIR/Cueflow.app"
cp -R "$APP_PATH" "$ROOT_DIR/Cueflow.app"
echo "==> Local notarized DMG SHA-256: $LOCAL_SHA"

if [[ "$DO_PUBLISH" == "true" ]]; then
  echo "==> Step 1/3: Uploading versioned DMG to Cloudflare R2 (${CUEFLOW_R2_BUCKET}/releases/${DMG_NAME})"
  npx --yes wrangler r2 object put "${CUEFLOW_R2_BUCKET}/releases/${DMG_NAME}" \
    --file "$OUTPUT_DMG" \
    --content-type "application/octet-stream" \
    --remote

  PUBLIC_DMG_URL="${CUEFLOW_R2_PUBLIC_URL}/releases/${DMG_NAME}"
  echo "==> Step 2/3: Verifying public R2 bytes match local SHA-256 before updating appcast.xml"
  REMOTE_SHA="$(curl -fsSL "$PUBLIC_DMG_URL" | shasum -a 256 | awk '{print $1}')"
  if [[ "$REMOTE_SHA" != "$LOCAL_SHA" ]]; then
    echo "ERROR: Public R2 SHA-256 ($REMOTE_SHA) does not match local DMG ($LOCAL_SHA)! Aborting feed update." >&2
    exit 1
  fi
  echo "    Verified R2 SHA-256 matches: $REMOTE_SHA"

  echo "==> Step 3/3: Publishing signed appcast.xml to Cloudflare Pages (${CUEFLOW_PAGES_PROJECT})"
  mkdir -p "$ROOT_DIR/landing/updates"
  cp "$RELEASE_DIR/appcast.xml" "$ROOT_DIR/landing/updates/appcast.xml"
  cp "$RELEASE_DIR/appcast.xml" "$ROOT_DIR/dist/appcast.xml"

  # Deploy landing site + /updates/appcast.xml atomically to Cloudflare Pages
  PAGES_STAGE="$ROOT_DIR/work/pages-update-stage"
  rm -rf "$PAGES_STAGE"
  mkdir -p "$PAGES_STAGE/updates"
  if [[ -f "$ROOT_DIR/landing/index.html" ]]; then
    cp "$ROOT_DIR/landing/index.html" "$PAGES_STAGE/index.html"
  else
    curl -fsSL "${CUEFLOW_SITE_URL}" -o "$PAGES_STAGE/index.html"
  fi
  for asset in cueflow-icon.png cueflow-social-card-v1.png cueflow-social-card-v2.png favicon.ico favicon-16x16.png favicon-32x32.png apple-touch-icon.png; do
    if [[ -f "$ROOT_DIR/landing/$asset" ]]; then
      cp "$ROOT_DIR/landing/$asset" "$PAGES_STAGE/$asset"
    fi
  done
  cp "$RELEASE_DIR/appcast.xml" "$PAGES_STAGE/updates/appcast.xml"

  npx --yes wrangler pages deploy "$PAGES_STAGE" --project-name "${CUEFLOW_PAGES_PROJECT}" --branch main
  echo "==> Published Cloudflare update v${VERSION}: ${CUEFLOW_UPDATE_FEED_URL}"
else
  echo "==> Dry local release ready at: $RELEASE_DIR"
  echo "    Re-run with --publish to upload DMG to Cloudflare R2 and publish appcast.xml."
fi
