#!/bin/zsh
# Publie une version : compile, signe Developer ID, notarise, agrafe, crée la release GitHub vX.Y.Z.
# Usage : ./release.sh 1.0.0            (notes : DEV/_TOOLS/changelogs/mKVMP4_<version>.txt, 4 langues obligatoires)
#   NO_PUBLISH=1   : compile et notarise seulement ; le paquet reste dans ~/Library/Caches/mKVMP4-release/<version>/
#   PUBLISH_ONLY=1 : publie le paquet déjà préparé
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?Usage : ./release.sh <version>}"
TAG="v$VERSION"
TOOLS="/Volumes/OWC 6To/TAF/DEV/_TOOLS"
OUT="$HOME/Library/Caches/mKVMP4-release/$VERSION"
ZIP="$OUT/mKVMP4-$VERSION-macOS-arm64.zip"
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Modifications non commitées : commitez d'abord." >&2; exit 1; }
! git rev-parse "$TAG" >/dev/null 2>&1 || { echo "$TAG existe déjà." >&2; exit 1; }

if [ -z "${PUBLISH_ONLY:-}" ]; then
  [ -f "$TOOLS/changelogs/mKVMP4_$VERSION.txt" ] || { echo "Notes manquantes : $TOOLS/changelogs/mKVMP4_$VERSION.txt" >&2; exit 1; }
  tests/run.sh
  rm -rf "${OUT:?}"; mkdir -p "$OUT"
  VERSION="$VERSION" NO_INSTALL=1 ./build_app.sh
  DIST="$OUT/notarized" "$TOOLS/notarize_app.sh" "$PWD/mKVMP4.app"
  /usr/bin/ditto -c -k --keepParent "$OUT/notarized/mKVMP4.app" "$ZIP"
  (cd "$OUT" && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
  python3 "$TOOLS/release_notes.py" mKVMP4 "$VERSION" --sha "$ZIP.sha256" -o "$OUT/notes.md"
  rm -rf "${PWD:?}/mKVMP4.app"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$OUT/notarized/mKVMP4.app" >/dev/null 2>&1 || true
  rm -rf "$OUT/notarized"
fi
[ -f "$ZIP" ] && [ -f "$ZIP.sha256" ] && [ -f "$OUT/notes.md" ] || { echo "Paquet introuvable dans $OUT." >&2; exit 1; }
[ -z "${NO_PUBLISH:-}" ] || { echo "Paquet prêt (non publié) : $ZIP"; exit 0; }
git tag -a "$TAG" -m "mKVMP4 $VERSION"
git push origin main "$TAG"
gh release create "$TAG" "$ZIP" "$ZIP.sha256" --title "mKVMP4 $VERSION" --notes-file "$OUT/notes.md"
echo "OK : release $TAG publiée"
