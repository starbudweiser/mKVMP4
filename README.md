<p align="center"><img src="assets/icon-1024.png" width="128" alt="mKVMP4"></p>

# mKVMP4

[![Latest release](https://img.shields.io/github/v/release/starbudweiser/mKVMP4)](https://github.com/starbudweiser/mKVMP4/releases/latest) [![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

Convert MKV files to MP4 on your Mac without re-encoding the video.

🇬🇧 English · 🇫🇷 [Français](#français)

## About

mKVMP4 is made by Starbudweiser & Claude Code (Anthropic). MIT License, © 2026 Starbudweiser. Provided as is, without warranty. It uses FFmpeg (LGPL build) and is not affiliated with its authors. See "About mKVMP4" in the app menu.

mKVMP4 is part of the **DESKTOP MAC TOOLKIT**, Starbudweiser's collection of macOS apps.

![The mKVMP4 window with a conversion queue.](docs/screenshot.png)

## Features

- The video track is copied into the MP4 as is, so quality is exactly that of the source and conversion is fast.
- A queue for hundreds of files: drop files or whole folders, run up to eight conversions at once, pause, resume or stop.
- Fast mode copies the audio formats MP4 players handle well and converts the others (DTS, TrueHD, PCM, FLAC, Vorbis, Opus) to AAC.
- Maximum compatibility mode converts all audio to AAC, adds a stereo track to 5.1 tracks and puts the index at the start of the file.
- Text subtitles (SRT, ASS, WebVTT) go inside the MP4 or into .SRT files. ASS styling is lost.
- Chapters, languages and file dates are kept.
- Each file shows what will be copied, converted or left out, before and after conversion.

## Limits

- Video is never re-encoded. A player that cannot decode the original video format will not play the MP4.
- Picture subtitles (PGS, VobSub) are not included. The app flags the file.
- Some players, the PS3 among them, do not display subtitles stored inside an MP4.

The in-app FAQ gives the details.

## Safety

- Your MKV files are never modified, and an existing MP4 is never overwritten.
- Each MP4 is written to a partial file and its duration is checked against the source before it gets its final name.
- Moving the MKV to the Trash is off by default. A file with a track or chapters left out, or one that changed during conversion, stays in place.
- The bundled FFmpeg is built without network support and only receives local files. The app contacts GitHub to look for updates.

## Install

**[Download the latest notarized release](https://github.com/starbudweiser/mKVMP4/releases/latest)** (zip), unzip it and move **mKVMP4.app** to your Applications folder. Requires **macOS 14** or later on Apple Silicon.

## Documentation

- [Overview (PDF, French then English)](docs/mKVMP4-presentation-FR-EN.pdf)
- [Guide (PDF, French then English)](docs/mKVMP4-guide-FR-EN.pdf)

## Build

```bash
./build_app.sh     # builds, signs and installs ~/Applications/Applications Personnelles/mKVMP4.app
./tests/run.sh     # engine tests, with real conversions
```

`ffmpeg/build_ffmpeg.sh` builds FFmpeg 8.0 from a source archive already on disk and the static LAME, mpg123, Opus and libvpx libraries from Homebrew. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md). The build script also uses the author's shared design and update files when they are present, and the copies in `Sources/App` otherwise.

## Languages

English, French, Spanish and Italian. The app follows your Mac's preferred language (English if it is none of these four), and you can choose another one in the settings.

## Support

Bug reports and suggestions: [GitHub Issues](https://github.com/starbudweiser/mKVMP4/issues). To support the project, see [GitHub Sponsors](https://github.com/sponsors/starbudweiser).

## License

Released under the **MIT License**, © 2026 Starbudweiser. See [LICENSE](LICENSE). The bundled FFmpeg programs are under the GNU LGPL 2.1 or later.

---

## Français

Convertissez vos fichiers MKV en MP4 sur votre Mac sans réencoder la vidéo.

### Fonctions

- La piste vidéo est copiée telle quelle dans le MP4. La qualité reste celle de la source et la conversion est rapide.
- Une file d'attente pour des centaines de fichiers : déposez des fichiers ou des dossiers entiers, lancez jusqu'à huit conversions à la fois, mettez en pause, reprenez ou arrêtez.
- Le mode Rapide copie les formats audio que les lecteurs MP4 gèrent bien et convertit les autres (DTS, TrueHD, PCM, FLAC, Vorbis, Opus) en AAC.
- Le mode Compatibilité parfaite convertit tout l'audio en AAC, ajoute une piste stéréo aux pistes 5.1 et place l'index au début du fichier.
- Les sous-titres texte (SRT, ASS, WebVTT) vont dans le MP4 ou dans des fichiers .SRT. Les styles ASS sont perdus.
- Les chapitres, les langues et les dates des fichiers sont gardés.
- Chaque fichier indique ce qui sera copié, converti ou ignoré, avant et après la conversion.

### Limites

- La vidéo n'est jamais réencodée. Un lecteur qui ne sait pas lire le format vidéo d'origine ne lira pas le MP4.
- Les sous-titres en images (PGS, VobSub) ne sont pas repris. L'appli signale le fichier.
- Certains lecteurs, dont la PS3, n'affichent pas les sous-titres contenus dans un MP4.

La FAQ de l'appli donne le détail.

### Sécurité

- Vos MKV ne sont jamais modifiés et un MP4 existant n'est jamais écrasé.
- Chaque MP4 est écrit dans un fichier partiel ; sa durée est comparée à celle de la source avant qu'il prenne son nom définitif.
- La mise à la corbeille du MKV est désactivée au départ. Un fichier dont une piste ou les chapitres n'ont pas été repris, ou qui a changé pendant la conversion, reste en place.
- Le FFmpeg embarqué est compilé sans réseau et ne reçoit que des fichiers locaux. L'appli contacte GitHub pour chercher les mises à jour.

### Installation

[Téléchargez la dernière version notarisée](https://github.com/starbudweiser/mKVMP4/releases/latest), décompressez-la et déplacez **mKVMP4.app** dans votre dossier Applications. **macOS 14** ou plus récent, Apple Silicon.

### À propos et soutien

mKVMP4 est réalisé par Starbudweiser & Claude Code (Anthropic), sous licence MIT, fourni en l'état et sans garantie. Il fait partie du **DESKTOP MAC TOOLKIT**. Pour le soutenir : [GitHub Sponsors](https://github.com/sponsors/starbudweiser).
