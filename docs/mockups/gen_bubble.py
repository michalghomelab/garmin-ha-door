"""Refined variants of the V1 confirmation bubble (G6 colours, Lucide icons)."""
import html, sys
sys.argv = [sys.argv[0], sys.argv[1] if len(sys.argv) > 1 else "."]
import importlib.util
spec = importlib.util.spec_from_file_location("gc", "gen_confirm.py")
# reuse helpers without running the page print: exec only the definitions
src = open("gen_confirm.py").read().split("screens = [")[0]
ns = {}
exec(src, ns)
C, half_path, icon, arc, screen = ns["C"], ns["half_path"], ns["icon"], ns["arc"], ns["screen"]
OPEN_BG, LOCK_BG = "#550055", "#005500"

def halves_outline(width=3):
    return (f'<path d="{half_path(True)}" fill="none" stroke="{OPEN_BG}" stroke-width="{width}"/>'
            f'<path d="{half_path(False)}" fill="none" stroke="{LOCK_BG}" stroke-width="{width}"/>')

def halves_filled():
    return f'<path d="{half_path(True)}" fill="{OPEN_BG}"/><path d="{half_path(False)}" fill="{LOCK_BG}"/>'

V = []
# V1a: halves stay, black halo, bright plum bubble, white countdown ring in the halo
V.append(("V1a: połówki zostają, jasna purpura, biały pierścień", screen(
    halves_filled()
    + f'<circle cx="{C}" cy="{C}" r="78" fill="#000"/>'
    + arc(C, C, 71, 0.72, "#FFFFFF", 5)
    + f'<circle cx="{C}" cy="{C}" r="62" fill="#AA00AA"/>'
    + icon("open", "#FFFFFF", C, C - 1, 58))))
# V1b: halves fade to outlines, bubble in G6 plum with white rim, lilac countdown
V.append(("V1b: połówki przygasają do konturów, lila pierścień", screen(
    halves_outline()
    + arc(C, C, 78, 0.72, "#AA55FF", 7)
    + f'<circle cx="{C}" cy="{C}" r="64" fill="{OPEN_BG}" stroke="#FFFFFF" stroke-width="3"/>'
    + icon("open", "#FFFFFF", C, C - 1, 60))))
# V1c: white disc with plum icon, plum countdown in a black halo
V.append(("V1c: biały dysk, purpurowa kłódka", screen(
    halves_filled()
    + f'<circle cx="{C}" cy="{C}" r="80" fill="#000"/>'
    + arc(C, C, 72, 0.72, "#AA00AA", 7)
    + f'<circle cx="{C}" cy="{C}" r="60" fill="#FFFFFF"/>'
    + icon("open", OPEN_BG, C, C - 1, 56, 2.4))))
# V1d: halves outlines, white disc, white countdown — calm, monochrome bubble
V.append(("V1d: kontury + biały dysk, biały pierścień", screen(
    halves_outline()
    + arc(C, C, 76, 0.72, "#FFFFFF", 5)
    + f'<circle cx="{C}" cy="{C}" r="62" fill="#FFFFFF"/>'
    + icon("open", OPEN_BG, C, C - 1, 58, 2.4))))
cards = "".join(f'<figure><div class="bezel">{svg}</div><figcaption>{html.escape(n)}</figcaption></figure>' for n, svg in V)
print(f"""<!DOCTYPE html><html lang="pl"><meta charset="utf-8"><title>garmin-ha-door: dymek V1</title>
<style>body{{background:#1b1b1b;color:#ddd;font:15px -apple-system,system-ui,sans-serif;margin:24px}}
h1{{font-size:18px;font-weight:600}} .grid{{display:flex;flex-wrap:wrap;gap:24px}} figure{{margin:0;text-align:center}}
.bezel{{padding:12px;border-radius:50%;background:#3a3a3a;display:inline-block;line-height:0}}
figcaption{{margin-top:8px}} p{{color:#aaa;max-width:80ch}}</style>
<h1>Dymek V1, dopracowane warianty</h1>
<p>Pierścień to odliczanie (tu 72% czasu zostało): kurczy się zgodnie z ruchem wskazówek i dymek znika. Stuknięcie w dymek otwiera, gdziekolwiek indziej anuluje.</p>
<div class="grid">{cards}</div></html>""")
