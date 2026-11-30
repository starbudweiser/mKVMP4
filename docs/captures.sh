#!/bin/zsh
# Refait les captures des PDF et du README depuis l'édition de développement, sans fenêtre au premier plan.
set -euo pipefail
cd "$(dirname "$0")/.."
DEV=1 ./build_app.sh >/dev/null
B="./mKVMP4 Dev.app/Contents/MacOS/mKVMP4"
mkdir -p docs/screens
for l in fr en; do
  for s in vide pret file detail; do "$B" --silent --demo $s --theme sable --lang $l --capture "docs/screens/$s-$l.png"; done
  "$B" --silent --demo file --theme sombre --lang $l --capture "docs/screens/sombre-$l.png"
  for o in reglages faq apropos; do "$B" --silent --demo vide --theme sable --lang $l --open $o --capture "docs/screens/$o-$l.png"; done
done
cp docs/screens/file-en.png docs/screenshot.png
