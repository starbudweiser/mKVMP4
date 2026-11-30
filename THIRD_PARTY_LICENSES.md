# Composants tiers / Third-party components

mKVMP4 embarque deux programmes en ligne de commande, `ffmpeg` et `ffprobe` (dans `mKVMP4.app/Contents/Helpers`), compilés avec `ffmpeg/build_ffmpeg.sh` à partir de la source officielle de FFmpeg, sans modification. Ils tournent comme des processus séparés et vous pouvez les remplacer par une autre version dans ce dossier.

mKVMP4 bundles two command-line programs, `ffmpeg` and `ffprobe` (in `mKVMP4.app/Contents/Helpers`), built with `ffmpeg/build_ffmpeg.sh` from the official, unmodified FFmpeg source. They run as separate processes, and you can replace them with another build in that folder.

| Composant | Version | Licence | Fichier |
| --- | --- | --- | --- |
| FFmpeg, configuré sans `--enable-gpl` ni `--enable-nonfree` | 8.0 | GNU LGPL 2.1 ou ultérieure | `licenses/ffmpeg-COPYING.LGPLv2.1.txt` |
| LAME | 3.100 | GNU LGPL 2 | `licenses/lame-COPYING.txt` |
| mpg123 | 1.32 | GNU LGPL 2.1 | `licenses/mpg123-COPYING.txt` |
| Opus | 1.5 | BSD 3 clauses | `licenses/opus-COPYING.txt` |
| libvpx | 1.15 | BSD 3 clauses | `licenses/libvpx-LICENSE.txt` |

- Source : https://ffmpeg.org/releases/ffmpeg-8.0.tar.xz
- « FFmpeg » est une marque de Fabrice Bellard. mKVMP4 n'est ni approuvé ni affilié au projet FFmpeg.
