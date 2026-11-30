#!/usr/bin/env python3
"""Génère les deux PDF de mKVMP4 (français puis anglais) : HTML → PDF par un navigateur sans interface.
Captures attendues dans docs/screens (voir docs/captures.sh)."""
import glob, os, pathlib, shutil, signal, subprocess, tempfile, time

D = os.path.dirname(os.path.abspath(__file__))
# Chromium sans interface installé par Playwright ; à défaut, Brave sans fenêtre.
SHELLS = sorted(glob.glob(os.path.expanduser("~/Library/Caches/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell")))
BRAVE = SHELLS[-1] if SHELLS else "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser"
BRAND = '<span class="m">m</span>KVMP4'

CSS = """
@page{size:297mm 210mm;margin:0}
*{box-sizing:border-box;margin:0;padding:0;-webkit-print-color-adjust:exact;print-color-adjust:exact}
body{font:14px/1.5 -apple-system,"SF Pro Text",system-ui,sans-serif;color:#2b2619}
.page{width:297mm;height:210mm;padding:14mm 18mm 12mm;page-break-after:always;overflow:hidden;background:#ece3d0;display:flex;flex-direction:column;position:relative}
.lang{position:absolute;top:9mm;right:14mm;font-size:11px;font-weight:700;color:#5c533d;background:#e1d6bd;padding:3px 10px;border-radius:4px}
h1{font-size:52px;line-height:1.05;color:#1c180e}
h2{font-size:34px;color:#1c180e;margin-bottom:8mm}
.m{color:#0f6a63}
.sub{font-size:20px;color:#5c533d;margin-top:5mm;max-width:200mm}
.body{flex:1;display:flex;flex-direction:column;justify-content:center;min-height:0}
.foot{font-size:11px;color:#5c533d;display:flex;justify-content:space-between;padding-top:4mm}
.cover{display:flex;flex-direction:column;align-items:flex-start}
.cover img{width:48mm;height:48mm;margin-bottom:8mm}
.cards{display:grid;grid-template-columns:1fr 1fr;gap:6mm}
.card{background:#f7f1e3;border:1px solid #d6c9ab;border-radius:4px;padding:11mm 10mm}
.card b{display:block;font-size:22px;margin-bottom:3mm;color:#1c180e}
.card p{color:#5c533d;font-size:18px}
table{border-collapse:collapse;background:#f7f1e3;width:100%;font-size:17px}
th,td{border:1px solid #d6c9ab;padding:3.6mm 5mm;text-align:left;vertical-align:top}
th{background:#e1d6bd;font-size:14px}
.note{margin-top:7mm;color:#5c533d;font-size:16px}
.shot{position:relative;line-height:0;border:1px solid #c0b08c;border-radius:8px;overflow:hidden}
.shot img{width:100%}
.pin,.legend em{width:6.4mm;height:6.4mm;border-radius:50%;background:#fbbf24;color:#1a1a1a;font-style:normal;font-weight:800;font-size:12px;display:grid;place-items:center;line-height:1}
.pin{position:absolute;transform:translate(-50%,-50%);border:1.5px solid #1a1a1a}
.row{display:flex;gap:8mm;align-items:flex-start}
.legend{list-style:none;flex:1;font-size:13px}
.legend li{display:flex;gap:3mm;padding:2.2mm 0;border-bottom:1px solid #d6c9ab}
.legend em{flex:none}
"""

def page(lang, body, n, total, doc):
    return (f'<section class="page"><div class="lang">{lang.upper()}</div><div class="body">{body}</div>'
            f'<div class="foot"><span>mKVMP4 · {doc} · DESKTOP MAC TOOLKIT</span><span>{n}/{total}</span></div></section>')

def cover(title_sub):
    return f'<div class="cover"><img src="../assets/icone-1024.png" alt=""><h1>{BRAND}</h1><p class="sub">{title_sub}</p></div>'

def cards(title, items):
    return f'<h2>{title}</h2><div class="cards">' + "".join(f'<div class="card"><b>{a}</b><p>{b}</p></div>' for a, b in items) + "</div>"

def table(title, head, rows, note=""):
    t = "<tr>" + "".join(f"<th>{h}</th>" for h in head) + "</tr>"
    t += "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows)
    return f'<h2>{title}</h2><table>{t}</table>' + (f'<p class="note">{note}</p>' if note else "")

def shot(title, name, pins, lines, w=1160, h=720, width="194mm"):
    dots = "".join(f'<div class="pin" style="left:{x/w*100:.1f}%;top:{y/h*100:.1f}%">{i}</div>' for i, (x, y) in enumerate(pins, 1))
    legend = "".join(f"<li><em>{i}</em><div>{t}</div></li>" for i, t in enumerate(lines, 1))
    return (f'<h2>{title}</h2><div class="row"><div class="shot" style="width:{width};flex:none"><img src="screens/{name}.png" alt="">{dots}</div>'
            f'<ul class="legend">{legend}</ul></div>')

PRESENTATION = {
"fr": dict(doc="Présentation", sub="Vos fichiers MKV en MP4, sans réencoder la vidéo. La qualité reste celle du fichier d’origine.",
  why="Ce que fait l’application", cards=[
   ("Une conversion rapide", "La piste vidéo est copiée telle quelle. La durée dépend surtout de la vitesse du disque."),
   ("Une file pour des centaines de fichiers", "Déposez des fichiers ou des dossiers entiers. Jusqu’à huit conversions tournent en même temps, avec pause et reprise."),
   ("Deux modes", "Rapide pour la plupart des lecteurs, Compatibilité parfaite pour les plus exigeants."),
   ("Sous-titres et chapitres", "Les sous-titres texte vont dans le MP4 ou dans des fichiers .SRT. Les chapitres sont gardés.")],
  modes="Les deux modes", head=["Piste", "Rapide", "Compatibilité parfaite"], rows=[
   ["Vidéo", "copiée", "copiée"], ["Audio AAC", "copié", "copié"], ["AC-3, E-AC-3, MP3", "copiés", "convertis en AAC"],
   ["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "convertis en AAC", "convertis en AAC"], ["Pistes 5.1", "inchangées", "piste stéréo ajoutée"],
   ["Index du MP4", "en fin de fichier", "au début"], ["Sous-titres texte", "intégrés ou en .SRT", "intégrés ou en .SRT"],
   ["Sous-titres PGS et VobSub", "non repris, signalés", "non repris, signalés"]],
  note="La vidéo n’est jamais réencodée. Un lecteur qui ne sait pas lire le format vidéo d’origine ne lira pas le MP4.",
  safe="Vos fichiers", safecards=[
   ("Rien n’est écrasé", "Un MP4 existant garde son nom ; le nouveau reçoit un numéro, ou le fichier est ignoré."),
   ("Contrôle avant validation", "Le MP4 est écrit dans un fichier partiel, puis sa durée est comparée à celle de la source."),
   ("Corbeille prudente", "L’option est désactivée au départ. Un MKV dont une piste n’a pas été reprise reste en place."),
   ("En bref", "macOS 14 ou plus, Apple Silicon. Français, anglais, espagnol, italien. Licence MIT. Moteur FFmpeg en version LGPL, embarqué, sans accès au réseau.")]),
"en": dict(doc="Overview", sub="Your MKV files as MP4, without re-encoding the video. Quality stays exactly that of the original.",
  why="What the app does", cards=[
   ("Fast conversion", "The video track is copied as is. Speed depends mostly on your disk."),
   ("A queue for hundreds of files", "Drop files or whole folders. Up to eight conversions run at once, with pause and resume."),
   ("Two modes", "Fast for most players, Maximum compatibility for the demanding ones."),
   ("Subtitles and chapters", "Text subtitles go inside the MP4 or into .SRT files. Chapters are kept.")],
  modes="The two modes", head=["Track", "Fast", "Maximum compatibility"], rows=[
   ["Video", "copied", "copied"], ["AAC audio", "copied", "copied"], ["AC-3, E-AC-3, MP3", "copied", "converted to AAC"],
   ["DTS, TrueHD, PCM, FLAC, Vorbis, Opus", "converted to AAC", "converted to AAC"], ["5.1 tracks", "unchanged", "stereo track added"],
   ["MP4 index", "at the end of the file", "at the start"], ["Text subtitles", "inside or as .SRT", "inside or as .SRT"],
   ["PGS and VobSub subtitles", "left out, flagged", "left out, flagged"]],
  note="Video is never re-encoded. A player that cannot decode the original video format will not play the MP4.",
  safe="Your files", safecards=[
   ("Nothing is overwritten", "An existing MP4 keeps its name; the new one gets a number, or the file is skipped."),
   ("Checked before it counts", "The MP4 is written to a partial file, then its duration is compared with the source."),
   ("A careful Trash option", "It is off by default. An MKV with a track left out stays where it is."),
   ("In short", "macOS 14 or later, Apple Silicon. English, French, Spanish, Italian. MIT license. Bundled LGPL build of FFmpeg, with no network access.")]),
}

GUIDE = {
"fr": dict(doc="Guide", sub="Prise en main en cinq écrans.",
  t=["La fenêtre principale", "Pendant la conversion", "Le détail d’un fichier", "Les réglages", "Questions fréquentes"],
  l1=["Ajoutez des fichiers MKV, ou glissez-les dans la fenêtre.", "Choisissez le mode de conversion.", "Audio : toutes les pistes ou la principale. Sous-titres : dans le MP4, en .SRT, les deux ou aucun.",
      "Destination, nombre de fichiers traités à la fois et mise à la corbeille facultative.", "La remarque signale ce qui demandera votre attention avant même de lancer.", "CONVERTIR lance la file."],
  l2=["Les onglets filtrent la file.", "Chaque fichier en cours affiche son avancement et sa vitesse.", "La raison d’un échec s’affiche dans la colonne Remarque.", "Temps restant et débit pour l’ensemble.", "Pause suspend les conversions ; Arrêter les remet en attente."],
  l3=["Cliquez sur une ligne pour ouvrir son détail.", "La réserve explique ce qui n’a pas été repris.", "Chaque piste indique si elle est copiée, convertie ou ignorée.", "Reconvertir relance le fichier avec les réglages du moment."],
  l4=["Langue et apparence : sable, sombre ou automatique.", "Mises à jour vérifiées chaque jour.", "Conduite à tenir si le MP4 existe, dossier par défaut, dates.", "Options du mode Compatibilité parfaite."],
  l5=["Six réponses sur la qualité, les modes, les sous-titres, la PS3, vos MKV et les échecs.", "Ouvrez-les avec le bouton FAQ ou le menu Aide."]),
"en": dict(doc="Guide", sub="Getting started in five screens.",
  t=["The main window", "While converting", "A file in detail", "Settings", "Frequently asked questions"],
  l1=["Add MKV files, or drag them into the window.", "Pick the conversion mode.", "Audio: all tracks or the main one. Subtitles: inside the MP4, as .SRT, both or none.",
      "Destination, number of files processed at once and the optional Trash setting.", "The note column flags what needs attention before you start.", "CONVERT starts the queue."],
  l2=["Tabs filter the queue.", "Each running file shows its progress and speed.", "The reason for a failure appears in the Note column.", "Time left and throughput for the whole batch.", "Pause suspends conversions; Stop puts them back in the queue."],
  l3=["Click a row to open its details.", "The note explains what was left out.", "Each track says whether it is copied, converted or left out.", "Convert again reruns the file with the current settings."],
  l4=["Language and appearance: sand, dark or automatic.", "Updates are checked daily.", "What to do when the MP4 exists, default folder, dates.", "Options of the Maximum compatibility mode."],
  l5=["Six answers about quality, modes, subtitles, the PS3, your MKV files and failures.", "Open them with the FAQ button or the Help menu."]),
}

def presentation(lang, c):
    bodies = [cover(c["sub"]), cards(c["why"], c["cards"]), table(c["modes"], c["head"], c["rows"], c["note"]), cards(c["safe"], c["safecards"])]
    return [(lang, b, c["doc"]) for b in bodies]

def guide(lang, c):
    t = c["t"]
    bodies = [cover(c["sub"]),
        shot(t[0], f"pret-{lang}", [(40, 92), (40, 170), (40, 335), (40, 500), (805, 120), (1040, 693)], c["l1"]),
        shot(t[1], f"file-{lang}", [(1150, 92), (1150, 250), (868, 444), (600, 692), (990, 693)], c["l2"]),
        shot(t[2], f"detail-{lang}", [(750, 386), (1135, 140), (1010, 200), (865, 610)], c["l3"]),
        shot(t[3], f"reglages-{lang}", [(30, 80), (30, 345), (735, 80), (735, 345)], c["l4"], w=760, h=535, width="170mm"),
        shot(t[4], f"faq-{lang}", [(280, 95), (780, 70)], c["l5"], w=820, h=500, width="180mm")]
    return [(lang, b, c["doc"]) for b in bodies]

def write(name, pages):
    html = f'<!doctype html><meta charset="utf-8"><title>mKVMP4</title><style>{CSS}</style>'
    per = len(pages) // 2
    html += "".join(page(l, b, i % per + 1, per, d) for i, (l, b, d) in enumerate(pages))
    src = os.path.join(D, name + ".html")
    open(src, "w").write(html)
    out = os.path.join(D, name + ".pdf")
    if os.path.exists(out):
        os.remove(out)
    profile = tempfile.mkdtemp(prefix="mkvmp4-pdf-")
    # Le navigateur ne se ferme pas toujours après l'impression : on attend le fichier, puis on l'arrête.
    p = subprocess.Popen([BRAVE, "--headless=new", "--disable-gpu", "--no-first-run", "--disable-extensions", "--use-mock-keychain",
                          "--no-pdf-header-footer", f"--user-data-dir={profile}", f"--print-to-pdf={out}", pathlib.Path(src).as_uri()],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    size, stable, start = -1, 0, time.time()
    while time.time() - start < 90 and p.poll() is None and stable < 4:
        time.sleep(0.5)
        now = os.path.getsize(out) if os.path.exists(out) else -1
        stable, size = (stable + 1 if now == size and now > 0 else 0), now
    if p.poll() is None:
        os.killpg(p.pid, signal.SIGKILL)
        p.wait()
    shutil.rmtree(profile, ignore_errors=True)
    if not os.path.exists(out):
        raise SystemExit("PDF non produit : " + out)
    print("OK", out)

write("mKVMP4-presentation-FR-EN", [p for l in ("fr", "en") for p in presentation(l, PRESENTATION[l])])
write("mKVMP4-guide-FR-EN", [p for l in ("fr", "en") for p in guide(l, GUIDE[l])])
