# mKVMP4

Convertisseur MKV → MP4 sans réencodage vidéo (Swift, SwiftUI, ffmpeg LGPL embarqué). DESKTOP MAC TOOLKIT, dépôt public.

- Interface : design system Socle (Socle standard, clair sable par défaut, accent bleu). Maquettes validées le 30/11/2026 : `maquettes/maquettes-detail.html`, à reproduire à l'identique.
- Build : `./build_app.sh` (installe), `DEV=1 ./build_app.sh` (édition « mKVMP4 Dev »). Release : `./release.sh x.y.z`.
- Tests : `./tests/run.sh` (règles, traductions et conversions réelles).
- Captures sans fenêtre au premier plan : `--silent --demo vide|pret|file|detail --theme sable|sombre --lang fr|en --open reglages|faq|apropos --capture image.png`. PDF (modèle Socle) : `/Volumes/SKYRIM/TOOLS/DESIGN/Socle/pdf/generer.py docs/pdf-src --pages <dossier>` ; sources dans `docs/pdf-src` (captures sombres dans `docs/img`) ; `docs/captures.sh` ne sert plus qu'à la capture du README.
- Textes : `Sources/Core/L10n.swift` (fr, en, es, it).
- `Sources/App/Socle.swift`, `Updater.swift` et `UpdaterView.swift` sont des copies : ne pas les modifier ici.
