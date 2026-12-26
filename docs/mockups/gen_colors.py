"""Generate colour mockups for the two-halves screen (Lucide icons, FR955 260x260).
Colours are limited to the MIP 64-colour palette (each channel 00/55/AA/FF)."""
import html, math, re, sys
W = 260; C = W / 2
HERE = sys.argv[1] if len(sys.argv) > 1 else "."
SET = sys.argv[2] if len(sys.argv) > 2 else "mix"

def half_path(top, m=6, gap=8, rc=18):
    R = C - m; h = gap / 2; s = -1 if top else 1
    fy = C + s * h; fcy = C + s * (h + rc)
    dx = math.sqrt((R - rc) ** 2 - (h + rc) ** 2)
    p = {}
    for side in (-1, 1):
        fcx = C + side * dx; k = R / (R - rc)
        p[side] = ((fcx, fy), (C + (fcx - C) * k, C + (fcy - C) * k))
    (ll, la), (rl, ra) = p[-1], p[1]
    sw = 0 if top else 1
    return (f"M{ll[0]:.2f},{ll[1]:.2f} L{rl[0]:.2f},{rl[1]:.2f} A{rc},{rc} 0 0 {sw} {ra[0]:.2f},{ra[1]:.2f} "
            f"A{R},{R} 0 0 {sw} {la[0]:.2f},{la[1]:.2f} A{rc},{rc} 0 0 {sw} {ll[0]:.2f},{ll[1]:.2f} Z")

def icon(name, color, x, y, size):
    s = re.sub(r"<!--.*?-->", "", open(f"{HERE}/{name}.svg").read(), flags=re.S)
    inner = re.search(r"<svg[^>]*>(.*)</svg>", s, flags=re.S).group(1)
    return (f'<svg x="{x-size/2}" y="{y-size/2}" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
            f'stroke="{color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">{inner}</svg>')

# name, open bg, open icon, lock bg, lock icon
PALETTES = [
    ("C1 (obecne): bursztyn + zieleń", "#FFAA00", "#000000", "#00AA55", "#000000"),
    ("P1: brzoskwinia + morski", "#FFAA55", "#000000", "#55AAAA", "#000000"),
    ("P2: koral + granat", "#FF5555", "#000000", "#0055AA", "#FFFFFF"),
    ("P3: piasek + szałwia", "#FFFFAA", "#000000", "#55AA55", "#000000"),
    ("P4: pomarańcz + indygo", "#FF5500", "#000000", "#5555AA", "#FFFFFF"),
    ("P5: róż + turkus", "#FFAAAA", "#000000", "#00AAAA", "#000000"),
    ("P6: grafit, kolorowe kontury", "#555555", "#FFAA55", "#555555", "#55FFAA"),
]
PURPLE_GREEN = [
    ("G1: fiolet + szałwia", "#AA55FF", "#000000", "#55AA55", "#000000"),
    ("G2: lawenda + mięta (pastel)", "#AAAAFF", "#000000", "#AAFFAA", "#000000"),
    ("G3: śliwka + mech (stonowane)", "#AA55AA", "#000000", "#55AA55", "#000000"),
    ("G4: głęboka purpura + zieleń", "#5500AA", "#FFFFFF", "#00AA55", "#000000"),
    ("G5: neon (purpura + limonka)", "#AA00FF", "#000000", "#55FF55", "#000000"),
    ("G6: ciemne (purpura + butelkowa)", "#550055", "#FFFFFF", "#005500", "#FFFFFF"),
    ("G7: indygo + jasna zieleń", "#5555AA", "#FFFFFF", "#55FF55", "#000000"),
    ("G8: wrzos + groszek", "#FFAAFF", "#000000", "#55AA00", "#000000"),
]
if SET == "purple-green":
    PALETTES = PURPLE_GREEN
cards = []
for name, ob, oi, lb, li in PALETTES:
    svg = (f'<svg viewBox="0 0 {W} {W}" width="{W*1.3:.0f}" height="{W*1.3:.0f}">'
           f'<circle cx="{C}" cy="{C}" r="{C}" fill="#000"/>'
           f'<path d="{half_path(True)}" fill="{ob}"/><path d="{half_path(False)}" fill="{lb}"/>'
           + icon("lu-open", oi, C, C - 56, 68) + icon("lu-lock", li, C, C + 56, 68) + "</svg>")
    cards.append(f'<figure><div class="bezel">{svg}</div><figcaption>{html.escape(name)}<br>'
                 f'<code>{ob} / {lb}</code></figcaption></figure>')
print(f"""<!DOCTYPE html><html lang="pl"><meta charset="utf-8"><title>garmin-ha-door: kolory</title>
<style>body{{background:#1b1b1b;color:#ddd;font:15px -apple-system,system-ui,sans-serif;margin:24px}}
h1{{font-size:18px;font-weight:600}} .grid{{display:flex;flex-wrap:wrap;gap:24px}} figure{{margin:0;text-align:center}}
.bezel{{padding:12px;border-radius:50%;background:#3a3a3a;display:inline-block;line-height:0}}
figcaption{{margin-top:8px;line-height:1.4}} code{{color:#999}} p{{color:#aaa;max-width:75ch}}</style>
<h1>Kolory dla wariantu C (Lucide), paleta MIP 64 kolorów: {'purpura + zieleń' if SET == 'purple-green' else 'mieszane'}</h1>
<p>Na prawdziwym ekranie MIP kolory wyjdą bledsze i mniej nasycone niż na monitorze.</p>
<div class="grid">{''.join(cards)}</div></html>""")
