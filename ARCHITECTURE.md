# Architecture de mKVMP4

Statut : validée le 30/11/2026 avec `maquettes/maquettes-detail.html`, puis développée.

## Base

- Swift et SwiftUI, compilation par `swiftc` (`build_app.sh`), macOS 14 ou plus récent, Apple Silicon.
- Design Socle standard. Thèmes : clair sable (clair par défaut de Socle), sombre commun, automatique.
- `ffmpeg` et `ffprobe` embarqués dans l'appli, compilés en version LGPL (aucun encodeur vidéo n'est nécessaire) et signés avec elle.
- Identifiants `fr.stephan.mkvmp4` et `fr.stephan.mkvmp4.dev`. Installation dans Applications Personnelles. Collection DESKTOP MAC TOOLKIT.
- Quatre langues : français, anglais, espagnol, italien.

## Modules

| Fichier | Rôle |
| --- | --- |
| `Core/Media.swift` | lit un MKV avec `ffprobe` (JSON) : pistes, durée, chapitres, taille |
| `Core/Planner.swift` | décide pour chaque piste (copier, convertir, ignorer) et produit les arguments `ffmpeg`. Sans accès disque |
| `Core/Converter.swift` | lance `ffmpeg`, suit la progression, contrôle le MP4 puis le renomme ; pause et arrêt |
| `App/QueueModel.swift` | file d'attente, analyses et conversions en parallèle, sauvegarde et reprise |
| `App/` (vues) | fenêtre principale, détail, réglages, FAQ, À propos |
| `App/Updater.swift` | module commun de mise à jour depuis les releases GitHub |

## Flux

```
fichiers déposés → Probe → Planner → Queue → Runner → Verify → terminé
                                                  ↘ échec : fichier partiel supprimé, raison affichée
```

## Règles de conversion

La vidéo est copiée dans les deux modes.

| Piste | Rapide | Compatibilité parfaite |
| --- | --- | --- |
| Audio AAC | copiée | copiée |
| Audio AC-3, E-AC-3, MP3 | copiée | convertie en AAC |
| Audio DTS, TrueHD, PCM, FLAC, Vorbis, Opus | convertie en AAC | convertie en AAC |
| Pistes 5.1 | inchangé | une piste stéréo est ajoutée |
| HEVC | étiquette `hvc1` | étiquette `hvc1` |
| Index du MP4 | en fin de fichier | au début (`faststart`) |
| Sous-titres SRT, ASS, WebVTT | `mov_text` (les styles ASS sont perdus) | idem |
| Sous-titres PGS, VobSub | ignorés, signalés | idem |
| Chapitres | gardés | gardés |

Une vidéo dont le format passe mal en MP4 (VC-1 par exemple) est copiée avec une réserve visible. Si `ffmpeg` la refuse, le fichier est marqué en échec.

## Sécurité des fichiers

- L'appli écrit d'abord un fichier caché `.part.mp4`, puis le renomme après contrôle.
- Un MP4 existant n'est jamais écrasé.
- Le MKV ne part à la corbeille que si la case est cochée, le contrôle réussi, aucune piste écartée et le fichier inchangé pendant la conversion.
- Le nom d'un fichier .SRT ne reprend de la langue annoncée que des lettres, des chiffres et des tirets.
- `ffmpeg` et `ffprobe` n'acceptent que le protocole `file` en entrée, reçoivent un environnement réduit et sont compilés sans réseau.
- L'espace libre est vérifié avant de lancer la file.
- L'arrêt tue `ffmpeg` (SIGKILL) : sur une demande douce, la version 8.0 traite tout le reste du fichier avant de sortir.
- La progression compte les images vidéo copiées, car `out_time` reste bloqué sur un sous-titre isolé.

## Tests

- `Planner` : un cas par ligne du tableau ci-dessus.
- Conversions réelles sur de petits MKV fabriqués par les tests (`tests/run.sh`).
