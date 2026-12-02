"""mKVMP4, document « Guide » (FR | EN)."""
from socle_pdf import *

d = Doc("guide", ("Guide de l'utilisateur", "User guide"), "cover-guide.jpg")
d.cover(("Installer l'appli, remplir la file, choisir un mode, suivre les conversions et comprendre ce qui a été copié, converti ou laissé de côté.",
         "Install the app, fill the queue, choose a mode, follow the conversions and see what was copied, converted or left out."))
d.toc()

# 1 -------------------------------------------------------------------------------------------------------------------------------
d.opener("1", ("Prise en main", "Getting started"),
         ("mKVMP4 met vos fichiers MKV dans des MP4 sans réencoder la vidéo. La qualité reste celle du fichier d'origine.",
          "mKVMP4 puts your MKV files into MP4 files without re-encoding the video. Quality stays that of the original."),
         "start.jpg", ("Démarrer", "Start"))

d.add(title(("Installation", "Installation"), ("En quatre étapes", "In four steps")) +
      cards([("1 · Télécharger", "Prenez le fichier <code>.zip</code> de la dernière version sur GitHub (page « Releases »).", "1 · Download", "Take the latest <code>.zip</code> from GitHub (“Releases” page)."),
             ("2 · Installer", "Décompressez, puis glissez <b>mKVMP4.app</b> dans Applications.", "2 · Install", "Unzip, then drag <b>mKVMP4.app</b> into Applications."),
             ("3 · Ajouter", "Déposez des fichiers MKV ou des dossiers entiers sur la fenêtre.", "3 · Add", "Drop MKV files or whole folders on the window."),
             ("4 · Convertir", "Vérifiez le mode et la destination, puis cliquez sur <b>CONVERTIR</b>.", "4 · Convert", "Check the mode and the destination, then click <b>CONVERT</b>.")]) +
      table((["Il vous faut", "Détail"], ["You need", "Detail"]),
            [(["Un Mac", "Apple Silicon, macOS 14 ou plus récent"], ["A Mac", "Apple Silicon, macOS 14 or later"]),
             (["Réseau", "Seulement pour chercher les mises à jour sur GitHub"], ["Network", "Only to look for updates on GitHub"]),
             (["Moteur", "FFmpeg, version LGPL, livré dans l'appli, sans accès au réseau"], ["Engine", "FFmpeg, LGPL build, shipped in the app, with no network access"]),
             (["Langues", "Français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"])]),
      ("Démarrer", "Start"))

d.add(title(("Fenêtre", "Window"), ("Avant de convertir", "Before you convert")) +
      shot_marked("pret", [(0, 12.8), (0, 23.4), (0, 46), (0, 69.8), (63.2, 16.4), (86.6, 96.3)],
            [("Ajoutez des fichiers MKV, ou glissez-les dans la fenêtre.", "Add MKV files, or drag them into the window."),
             ("Choisissez le mode de conversion.", "Choose the conversion mode."),
             ("Pistes audio, sous-titres et chapitres à garder.", "Audio tracks, subtitles and chapters to keep."),
             ("Destination, nombre de fichiers traités à la fois, mise à la corbeille facultative.", "Destination, number of files processed at once, optional move to the Trash."),
             ("La colonne Remarque signale ce qui demandera votre attention.", "The Note column flags what will need your attention."),
             ("CONVERTIR lance la file. La place libre s'affiche à gauche du bouton.", "CONVERT starts the queue. Free space is shown to the left of the button.")]),
      ("Démarrer", "Start"))

# 2 -------------------------------------------------------------------------------------------------------------------------------
d.opener("2", ("La file", "The queue"),
         ("Vous pouvez y mettre des centaines de fichiers. Jusqu'à huit conversions tournent en même temps.",
          "It can hold hundreds of files. Up to eight conversions run at the same time."),
         "queue.jpg", ("File", "Queue"), right=True)

d.add(title(("Suivre", "Follow"), ("Pendant la conversion", "While converting")) +
      shot_marked("file", [(100, 11), (100, 34), (63.2, 61.7), (51, 96.3), (75, 96.3)],
            [("Les onglets filtrent la file.", "The tabs filter the queue."),
             ("Chaque fichier en cours affiche son avancement et sa vitesse.", "Each running file shows its progress and speed."),
             ("La raison d'un échec s'affiche dans la colonne Remarque.", "The reason for a failure appears in the Note column."),
             ("Temps restant et débit pour l'ensemble.", "Time left and throughput for the whole batch."),
             ("Pause suspend les conversions. Arrêter les remet en attente.", "Pause suspends the conversions. Stop puts them back in the queue.")]),
      ("File", "Queue"))

d.add(title(("Détail", "Detail"), ("Le sort de chaque piste", "What happened to each track")) +
      shot_marked("detail", [(26, 53.7), (100, 18.5), (72, 36), (72, 87.6)],
            [("Cliquez sur une ligne pour ouvrir son détail.", "Click a row to open its details."),
             ("La réserve explique ce que le MP4 n'a pas repris.", "The note explains what the MP4 left out."),
             ("Chaque piste est copiée, convertie ou ignorée.", "Each track is copied, converted or left out."),
             ("Reconvertir relance le fichier avec les réglages du moment.", "Convert again reruns the file with the current settings.")]) +
      table((["État", "Ce que cela veut dire"], ["Status", "What it means"]),
            [(["Terminé", "Toutes les pistes demandées sont reprises"], ["Done", "All the tracks you asked for were kept"]),
             (["Avec réserve", "Le MP4 est créé ; une piste demande votre attention"], ["With a note", "The MP4 was created; a track needs your attention"]),
             (["Échec", "Aucun MP4 ; le fichier partiel est supprimé"], ["Failed", "No MP4; the partial file is deleted"])]),
      ("File", "Queue"))

# 3 -------------------------------------------------------------------------------------------------------------------------------
d.opener("3", ("Les deux modes", "The two modes"),
         ("La vidéo est toujours copiée. Le mode décide de ce que devient l'audio.",
          "Video is always copied. The mode decides what happens to the audio."),
         "modes.jpg", ("Modes", "Modes"))

d.add(title(("Comparer", "Compare"), ("Rapide ou compatible", "Fast or compatible")) +
      table((["Piste", "Rapide", "Compatibilité parfaite"], ["Track", "Fast", "Maximum compatibility"]),
            [(["Vidéo", "copiée", "copiée"], ["Video", "copied", "copied"]),
             (["Audio AAC", "copié", "copié"], ["AAC audio", "copied", "copied"]),
             (["AC-3, E-AC-3, MP3", "copiés", "convertis en AAC"], ["AC-3, E-AC-3, MP3", "copied", "converted to AAC"]),
             (["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "convertis en AAC", "convertis en AAC"], ["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "converted to AAC", "converted to AAC"]),
             (["Pistes 5.1", "inchangées", "piste stéréo ajoutée"], ["5.1 tracks", "unchanged", "stereo track added"]),
             (["Index du MP4", "en fin de fichier", "au début"], ["MP4 index", "at the end of the file", "at the start"]),
             (["Sous-titres texte", "intégrés ou en .SRT", "intégrés ou en .SRT"], ["Text subtitles", "inside or as .SRT", "inside or as .SRT"]),
             (["Sous-titres PGS, VobSub", "non repris, signalés", "non repris, signalés"], ["PGS, VobSub subtitles", "left out, flagged", "left out, flagged"])]) +
      note(("Un lecteur qui ne sait pas lire le format vidéo d'origine ne lira pas le MP4, quel que soit le mode.",
            "A player that cannot decode the original video format will not play the MP4 in either mode.")),
      ("Modes", "Modes"))

d.add(title(("Sous-titres", "Subtitles"), ("Texte ou image", "Text or picture")) +
      text(["Les sous-titres texte (SRT, ASS, SSA, WebVTT) entrent dans le MP4 ou dans des fichiers .SRT posés à côté. Les styles des fichiers ASS (couleurs, polices, positions) sont perdus.",
            "Les sous-titres en images (PGS des Blu-ray, VobSub des DVD) ne sont pas repris. L'appli vous le signale sur le fichier et garde le MKV."],
           ["Text subtitles (SRT, ASS, SSA, WebVTT) go inside the MP4 or into .SRT files next to it. ASS styling (colours, fonts, positions) is lost.",
            "Picture subtitles (PGS from Blu-ray, VobSub from DVD) are not included. The app flags the file and keeps the MKV."], tags=True) +
      table((["Choix", "Résultat"], ["Choice", "Result"]),
            [(["Intégrés au MP4", "Les sous-titres sont dans le MP4"], ["Inside the MP4", "Subtitles are in the MP4"]),
             (["Fichiers .SRT", "Un fichier .SRT à côté du MP4"], ["Separate .SRT files", "A .SRT file next to the MP4"]),
             (["Les deux", "Dans le MP4 et en .SRT"], ["Both", "In the MP4 and as .SRT"]),
             (["Ignorés", "Aucun sous-titre"], ["Ignored", "No subtitles"])]) +
      note(("La PS3 et quelques autres lecteurs n'affichent pas les sous-titres contenus dans un MP4.",
            "The PS3 and some other players do not display subtitles stored inside an MP4.")),
      ("Modes", "Modes"))

# 4 -------------------------------------------------------------------------------------------------------------------------------
d.opener("4", ("Vos fichiers", "Your files"),
         ("mKVMP4 ne modifie pas vos MKV et n'écrase aucun MP4.",
          "mKVMP4 does not modify your MKV files and overwrites no MP4."),
         "safe.jpg", ("Fichiers", "Files"), right=True)

d.add(title(("Sécurité", "Safety"), ("Contrôlés avant d'être gardés", "Checked before they are kept")) +
      cards([("Rien n'est écrasé", "Si un MP4 existe déjà, le nouveau reçoit un numéro, ou le fichier est ignoré.", "Nothing is overwritten", "If an MP4 already exists, the new one gets a number, or the file is skipped."),
             ("Durée comparée", "Le MP4 est écrit dans un fichier partiel, puis sa durée est comparée à celle du MKV.", "Duration compared", "The MP4 is written to a partial file, then its duration is compared with the MKV."),
             ("Corbeille prudente", "L'option est décochée au départ. Un MKV ne part qu'après le contrôle de son MP4.", "A careful Trash option", "It is off by default. An MKV is moved only after its MP4 has been checked."),
             ("MKV gardé", "Il reste en place dès qu'une piste ou les chapitres n'ont pas été repris.", "MKV kept", "It stays in place as soon as a track or the chapters were left out.")]) +
      h3(("Si un fichier échoue", "If a file fails")) +
      table((["Remarque", "Que faire"], ["Note", "What to do"]),
            [(["Fichier incomplet", "Récupérez une copie complète, puis recommencez"], ["Incomplete file", "Get a complete copy and try again"]),
             (["Disque plein", "Libérez de la place sur le disque de destination"], ["Disk full", "Free some room on the destination disk"]),
             (["Dossier refusé", "Choisissez un autre dossier de destination"], ["Folder refused", "Choose another destination folder"]),
             (["Vidéo refusée", "Ce format n'entre pas dans un MP4 sans réencodage"], ["Video refused", "This format cannot go into an MP4 without re-encoding"])]),
      ("Fichiers", "Files"))

# 5 -------------------------------------------------------------------------------------------------------------------------------
d.opener("5", ("Les réglages", "Settings"),
         ("Une seule fenêtre, rangée en quatre cartes.",
          "A single window, arranged in four cards."),
         "settings.jpg", ("Réglages", "Settings"))

d.add(title(("Réglages", "Settings"), ("Les quatre cartes", "The four cards")) +
      shot_marked("reglages", [(3.2, 14.5), (51, 14.5), (3.2, 64.3), (51, 64.8)],
            [("Langue, apparence, notification en fin de file, veille empêchée pendant la conversion.", "Language, appearance, notification when the queue ends, no sleep while converting."),
             ("Que faire si le MP4 existe, dossier par défaut, dates gardées, conversion dès le dépôt.", "What to do if the MP4 exists, default folder, dates kept, conversion as soon as files are added."),
             ("Mises à jour cherchées chaque jour, installation automatique en option.", "Updates checked daily, optional automatic install."),
             ("Débit AAC, piste stéréo et index, pour le mode Compatibilité parfaite.", "AAC bitrate, stereo track and index, for Maximum compatibility.")]),
      ("Réglages", "Settings"))

# 6 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("6", ("Questions fréquentes", "Frequently asked questions"))
d.add(title(("Aide", "Help"), ("Questions fréquentes", "Frequently asked questions")) +
      shot("faq", ("Les six réponses de l'appli : bouton FAQ ou menu Aide.", "The app's six answers: FAQ button or Help menu."), width="78mm") +
      table((["Question", "Réponse"], ["Question", "Answer"]),
            [(["La qualité change-t-elle ?", "Non. La vidéo est copiée telle quelle."], ["Does quality change?", "No. The video is copied as is."]),
             (["Pas de sous-titres sur la PS3 ?", "Elle n'affiche pas ceux d'un MP4. Aucun réglage n'y change rien."], ["No subtitles on the PS3?", "It does not show those inside an MP4. No setting changes that."]),
             (["Que deviennent mes MKV ?", "Ils ne sont jamais modifiés."], ["What happens to my MKV files?", "They are never modified."]),
             (["Pourquoi un échec ?", "Cliquez sur la ligne du fichier pour lire la raison."], ["Why did it fail?", "Click the file's row to read the reason."])]),
      ("Aide", "Help"))

# 7 -------------------------------------------------------------------------------------------------------------------------------
d.chapter("7", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mKVMP4 fait partie du DESKTOP MAC TOOLKIT.", "mKVMP4 is part of the DESKTOP MAC TOOLKIT.") +
      text(["L'appli est publiée sous <b>licence MIT</b>, en l'état et sans garantie. Le code est sur <b>github.com/starbudweiser/mKVMP4</b>.",
            "Elle utilise <b>FFmpeg</b> (licence LGPL), sans lien avec ses auteurs. Les licences des composants sont dans <code>THIRD_PARTY_LICENSES.md</code>."],
           ["The app is published under the <b>MIT license</b>, as is and without warranty. The code is at <b>github.com/starbudweiser/mKVMP4</b>.",
            "It uses <b>FFmpeg</b> (LGPL license) and is not affiliated with its authors. Component licenses are listed in <code>THIRD_PARTY_LICENSES.md</code>."], tags=True) +
      note(("<b>♥ Soutenir le projet</b> : facultatif, aucune fonction bloquée. Lien en bas de la fenêtre « À propos » : github.com/sponsors/starbudweiser.",
            "<b>♥ Support the project</b>: optional, no feature locked. Link at the bottom of the “About” window: github.com/sponsors/starbudweiser.")) +
      stats([("2", ("modes", "modes")), ("8", ("conversions à la fois", "conversions at once")), ("4", ("langues", "languages")), ("1.0", ("version décrite ici", "version described here"))]),
      ("Licence", "License"))
