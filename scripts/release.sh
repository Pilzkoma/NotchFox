#!/bin/zsh
# Packages a NotchFox build for download: DMG -> sign -> notarize -> staple -> appcast.
#
# Input: NotchFox.app exported from Xcode (Product > Archive > Distribute App >
# Direct Distribution), which is already signed with Developer ID and notarized.
# One-time setup: see docs/DISTRIBUTION.md (notary profile "notchfox", Sparkle key).
#
# Usage: scripts/release.sh /path/to/NotchFox.app
set -euo pipefail

APP=${1:?Path to the exported NotchFox.app}
ROOT=${0:A:h:h}
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
DIST="$ROOT/dist"
DMG="$DIST/NotchFox-$VERSION.dmg"
STAGING=$(mktemp -d)
trap 'rm -rf "$STAGING"' EXIT

echo "==> Checking the app signature"
codesign --verify --deep --strict "$APP"
spctl --assess --type execute "$APP"

echo "==> Building $DMG"
mkdir -p "$DIST"
cp -R "$APP" "$STAGING/"
# The GPL and the BSD notice of MediaRemoteAdapter have to reach everyone who gets the app.
cp "$ROOT/LICENSE" "$STAGING/LICENSE.txt"
cp "$ROOT/THIRD_PARTY_LICENSES" "$STAGING/THIRD_PARTY_LICENSES.txt"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "NotchFox" -srcfolder "$STAGING" -ov -format UDZO "$DMG"

echo "==> Signing, notarizing and stapling the DMG"
codesign --sign "Developer ID Application" --timestamp "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile notchfox --wait
xcrun stapler staple "$DMG"

echo "==> Updating the appcast (signed with the Sparkle key in your keychain)"
"$ROOT/Configuration/sparkle/generate_appcast" \
  --download-url-prefix "https://github.com/Pilzkoma/NotchFox/releases/download/v$VERSION/" \
  -o "$ROOT/updater/appcast.xml" "$DIST"

echo
echo "Done. Next:"
echo "  gh release create v$VERSION \"$DMG\" --title \"NotchFox $VERSION\" --notes \"...\""
echo "  git commit -am \"Appcast for $VERSION\" updater/appcast.xml && git push"
