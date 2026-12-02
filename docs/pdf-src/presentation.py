"""mKVMP4, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Vos fichiers MKV en MP4, sans réencoder la vidéo. La qualité reste celle du fichier d'origine.",
         "Your MKV files as MP4, without re-encoding the video. Quality stays exactly that of the original."))
d.toc()

# 1 -------------------------------------------------------------------------------------------------------------------------------
d.opener("1", ("Ce que fait l'appli", "What the app does"),
         ("Une file de conversion pour des centaines de fichiers, avec la vidéo copiée telle quelle.",
          "A conversion queue for hundreds of files, with the video copied as is."),
         "start.jpg", ("Présentation", "Overview"))

d.add(title(("Présentation", "Overview"), ("Quatre points forts", "Four strong points")) +
      cards([("Une conversion rapide", "La piste vidéo est copiée telle quelle. La durée dépend surtout de la vitesse du disque.", "Fast conversion", "The video track is copied as is. Speed depends mostly on your disk."),
             ("Une file pour des centaines de fichiers", "Déposez des fichiers ou des dossiers entiers. Jusqu'à huit conversions tournent en même temps, avec pause et reprise.", "A queue for hundreds of files", "Drop files or whole folders. Up to eight conversions run at once, with pause and resume."),
             ("Deux modes", "Rapide pour la plupart des lecteurs, Compatibilité parfaite pour les plus exigeants.", "Two modes", "Fast for most players, Maximum compatibility for the demanding ones."),
             ("Sous-titres et chapitres", "Les sous-titres texte vont dans le MP4 ou dans des fichiers .SRT. Les chapitres sont gardés.", "Subtitles and chapters", "Text subtitles go inside the MP4 or into .SRT files. Chapters are kept.")]),
      ("Présentation", "Overview"))

d.add(title(("Fenêtre", "Window"), ("La file en cours", "The queue at work")) +
      shot("file", ("Chaque fichier affiche son avancement et sa vitesse ; le temps restant est calculé pour l'ensemble.",
                    "Each file shows its progress and speed; the time left is worked out for the whole batch.")),
      ("Présentation", "Overview"))

# 2 -------------------------------------------------------------------------------------------------------------------------------
d.opener("2", ("Les deux modes", "The two modes"),
         ("La vidéo est toujours copiée. Le mode décide de ce que devient l'audio.",
          "Video is always copied. The mode decides what happens to the audio."),
         "modes.jpg", ("Modes", "Modes"), right=True)

d.add(title(("Comparer", "Compare"), ("Rapide ou compatible", "Fast or compatible")) +
      table((["Piste", "Rapide", "Compatibilité parfaite"], ["Track", "Fast", "Maximum compatibility"]),
            [(["Vidéo", "copiée", "copiée"], ["Video", "copied", "copied"]),
             (["Audio AAC", "copié", "copié"], ["AAC audio", "copied", "copied"]),
             (["AC-3, E-AC-3, MP3", "copiés", "convertis en AAC"], ["AC-3, E-AC-3, MP3", "copied", "converted to AAC"]),
             (["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "convertis en AAC", "convertis en AAC"], ["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "converted to AAC", "converted to AAC"]),
             (["Pistes 5.1", "inchangées", "piste stéréo ajoutée"], ["5.1 tracks", "unchanged", "stereo track added"]),
             (["Index du MP4", "en fin de fichier", "au début"], ["MP4 index", "at the end of the file", "at the start"]),
             (["Sous-titres texte", "intégrés ou en .SRT", "intégrés ou en .SRT"], ["Text subtitles", "inside or as .SRT", "inside or as .SRT"]),
             (["Sous-titres PGS et VobSub", "non repris, signalés", "non repris, signalés"], ["PGS and VobSub subtitles", "left out, flagged", "left out, flagged"])]) +
      note(("La vidéo n'est jamais réencodée. Un lecteur qui ne sait pas lire le format vidéo d'origine ne lira pas le MP4.",
            "Video is never re-encoded. A player that cannot decode the original video format will not play the MP4.")),
      ("Modes", "Modes"))

# 3 -------------------------------------------------------------------------------------------------------------------------------
d.opener("3", ("Vos fichiers", "Your files"),
         ("Rien n'est écrasé, et chaque MP4 est contrôlé avant d'être validé.",
          "Nothing is overwritten, and each MP4 is checked before it counts."),
         "safe.jpg", ("Fichiers", "Files"))

d.add(title(("Sécurité", "Safety"), ("Ce qui protège vos fichiers", "What protects your files")) +
      cards([("Rien n'est écrasé", "Un MP4 existant garde son nom ; le nouveau reçoit un numéro, ou le fichier est ignoré.", "Nothing is overwritten", "An existing MP4 keeps its name; the new one gets a number, or the file is skipped."),
             ("Contrôle avant validation", "Le MP4 est écrit dans un fichier partiel, puis sa durée est comparée à celle de la source.", "Checked before it counts", "The MP4 is written to a partial file, then its duration is compared with the source."),
             ("Corbeille prudente", "L'option est désactivée au départ. Un MKV dont une piste n'a pas été reprise reste en place.", "A careful Trash option", "It is off by default. An MKV with a track left out stays where it is."),
             ("En bref", "macOS 14 ou plus, Apple Silicon. Français, anglais, espagnol, italien. Licence MIT. Moteur FFmpeg en version LGPL, embarqué, sans accès au réseau.", "In short", "macOS 14 or later, Apple Silicon. English, French, Spanish, Italian. MIT license. Bundled LGPL build of FFmpeg, with no network access.")]) +
      identity("mKVMP4 fait partie du DESKTOP MAC TOOLKIT. Libre et gratuit, licence MIT.", "mKVMP4 is part of the DESKTOP MAC TOOLKIT. Free and open source, MIT license."),
      ("Fichiers", "Files"))
