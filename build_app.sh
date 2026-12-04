#!/bin/zsh
# Construit mKVMP4.app (ffmpeg / ffprobe embarqués dans Contents/Helpers), la signe et l'installe dans
# ~/Applications/Applications Personnelles.
#   DEV=1        : édition de développement « mKVMP4 Dev.app » (identifiant …dev, données à part), non installée.
#   NO_INSTALL=1 : ne pas installer.   VERSION=x.y.z : version (sinon le dernier tag, sinon 1.0.0).
set -euo pipefail
cd "$(dirname "$0")"
TOOLS=/Volumes/SKYRIM/TOOLS
VERSION="${VERSION:-$( (git tag --list 'v[0-9]*' --sort=-v:refname 2>/dev/null || true) | head -1 | sed 's/^v//')}"
VERSION="${VERSION:-1.0.0}"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
if [ -n "${DEV:-}" ]; then APP="mKVMP4 Dev.app"; ID="fr.stephan.mkvmp4.dev"; NAME="mKVMP4 Dev"; else APP="mKVMP4.app"; ID="fr.stephan.mkvmp4"; NAME="mKVMP4"; fi
DEST="$HOME/Applications/Applications Personnelles"

# fichiers communs : Socle et mise à jour automatique, recopiés à chaque build
[ -f "$TOOLS/DESIGN/Socle/swift/Socle.swift" ] && cp "$TOOLS/DESIGN/Socle/swift/Socle.swift" Sources/App/Socle.swift
for f in Updater.swift UpdaterView.swift; do [ -f "/Volumes/OWC 6To/TAF/DEV/_TOOLS/shared/$f" ] && cp "/Volumes/OWC 6To/TAF/DEV/_TOOLS/shared/$f" Sources/App/$f; done
./ffmpeg/build_ffmpeg.sh
FF="$HOME/Library/Caches/mKVMP4-ffmpeg/out/bin"

rm -rf "${APP:?}" build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Licenses" "$APP/Contents/Helpers" build
swiftc -O -wmo -swift-version 5 -parse-as-library -target arm64-apple-macos14.0 -Xlinker -dead_strip \
  -o "$APP/Contents/MacOS/mKVMP4" Sources/Core/*.swift Sources/App/*.swift
strip -x "$APP/Contents/MacOS/mKVMP4"
cp "$FF/ffmpeg" "$FF/ffprobe" "$APP/Contents/Helpers/"
sed -e "s/__ID__/$ID/g" -e "s/__NAME__/$NAME/g" -e "s/__VERSION__/$VERSION/g" -e "s/__BUILD__/$BUILD/g" Resources/Info.plist > "$APP/Contents/Info.plist"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
for l in fr en es it; do mkdir -p "$APP/Contents/Resources/$l.lproj"; done
cp licenses/* LICENSE THIRD_PARTY_LICENSES.md "$APP/Contents/Resources/Licenses/"
rm -rf build

SIGN="/Volumes/OWC 6To/TAF/DEV/_TOOLS/sign_app.sh"
if [ -x "$SIGN" ]; then "$SIGN" "$APP"; else codesign --force --deep -s - "$APP"; fi
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
# la copie du dossier du projet ne doit pas s'ajouter à « Ouvrir avec »
if [ -n "${DEV:-}${NO_INSTALL:-}" ]; then
  "$LSREG" -u "$PWD/$APP" >/dev/null 2>&1 || true
  echo "OK : $APP"
else
  mkdir -p "$DEST"
  osascript -e "if application id \"$ID\" is running then tell application id \"$ID\" to quit" >/dev/null 2>&1 || true
  rm -rf "${DEST:?}/${APP:?}"
  mv "$APP" "$DEST/"
  echo "Installée : $DEST/$APP"
fi
