"""Mockups of the confirmation bubble and result states (G6 colours, Lucide icons)."""
import html, math, re, sys
W = 260; C = W / 2
HERE = sys.argv[1] if len(sys.argv) > 1 else "."
OPEN_BG, LOCK_BG, ICON = "#550055", "#005500", "#FFFFFF"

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

def icon(name, color, x, y, size, sw=2):
    s = re.sub(r"<!--.*?-->", "", open(f"{HERE}/lu-{name}.svg").read(), flags=re.S)
    inner = re.search(r"<svg[^>]*>(.*)</svg>", s, flags=re.S).group(1)
    return (f'<svg x="{x-size/2}" y="{y-size/2}" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
            f'stroke="{color}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{inner}</svg>')

def arc(cx, cy, r, frac, color, width):
    """Countdown ring: starts at 12 o'clock, goes clockwise, frac of a full turn remains."""
    a0 = -math.pi / 2; a1 = a0 + 2 * math.pi * frac
    x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    large = 1 if frac > 0.5 else 0
    return (f'<path d="M{x0:.2f},{y0:.2f} A{r},{r} 0 {large} 1 {x1:.2f},{y1:.2f}" fill="none" '
            f'stroke="{color}" stroke-width="{width}" stroke-linecap="round"/>')

def screen(body):
    return (f'<svg viewBox="0 0 {W} {W}" width="{W*1.3:.0f}" height="{W*1.3:.0f}">'
            f'<circle cx="{C}" cy="{C}" r="{C}" fill="#000"/>{body}</svg>')

def halves(top_icon="open", bottom_icon="lock", top_bg=OPEN_BG, bottom_bg=LOCK_BG):
    return (f'<path d="{half_path(True)}" fill="{top_bg}"/><path d="{half_path(False)}" fill="{bottom_bg}"/>'
            + (icon(top_icon, ICON, C, C - 56, 68) if top_icon else "")
            + (icon(bottom_icon, ICON, C, C + 56, 68) if bottom_icon else ""))

def text(x, y, s, size=20, color="#FFFFFF", weight=600):
    return (f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" font-weight="{weight}" '
            f'font-family="-apple-system,system-ui,sans-serif" text-anchor="middle">{html.escape(s)}</text>')

screens = [
    ("Ekran główny (G6)", screen(halves())),
    ("V1: okrągły dymek na środku", screen(
        halves(None, None)
        + f'<circle cx="{C}" cy="{C}" r="70" fill="#000"/>'
        + f'<circle cx="{C}" cy="{C}" r="60" fill="#AA00AA"/>'
        + icon("open", ICON, C, C - 2, 62)
        + arc(C, C, 66, 0.7, "#FFFFFF", 4))),
    ("V2: pigułka z napisem", screen(
        halves(None, None)
        + f'<rect x="30" y="88" width="200" height="84" rx="42" fill="#000"/>'
        + f'<rect x="36" y="94" width="188" height="72" rx="36" fill="#AA00AA"/>'
        + icon("open", ICON, 82, C, 40) + text(160, C + 8, "Otwórz", 26)
        + f'<rect x="60" y="180" width="140" height="5" rx="2.5" fill="#555555"/>'
        + f'<rect x="60" y="180" width="98" height="5" rx="2.5" fill="#FFFFFF"/>')),
    ("V3: pełny ekran, odliczanie na ramce", screen(
        arc(C, C, 124, 0.7, "#AA00AA", 7)
        + f'<circle cx="{C}" cy="{C - 12}" r="74" fill="#550055" stroke="#FFFFFF" stroke-width="3"/>'
        + icon("open", ICON, C, C - 14, 76)
        + icon("x", "#AAAAAA", C, 222, 30))),
    ("Wysyłanie (przez telefon)", screen(halves("loader-circle", "lock"))),
    ("Gotowe: ✓ + wibracja", screen(halves("check", "lock"))),
    ("Błąd: ✗ + kod", screen(halves(None, "lock") + icon("x", ICON, C, C - 66, 52, 2.5) + text(C, C - 22, "-104", 18))),
]
cards = "".join(f'<figure><div class="bezel">{svg}</div><figcaption>{html.escape(n)}</figcaption></figure>' for n, svg in screens)
print(f"""<!DOCTYPE html><html lang="pl"><meta charset="utf-8"><title>garmin-ha-door: potwierdzenie</title>
<style>body{{background:#1b1b1b;color:#ddd;font:15px -apple-system,system-ui,sans-serif;margin:24px}}
h1{{font-size:18px;font-weight:600}} .grid{{display:flex;flex-wrap:wrap;gap:24px}} figure{{margin:0;text-align:center}}
.bezel{{padding:12px;border-radius:50%;background:#3a3a3a;display:inline-block;line-height:0}}
figcaption{{margin-top:8px}} p{{color:#aaa;max-width:80ch}}</style>
<h1>Dymek potwierdzenia i stany po akcji (G6)</h1>
<p>Biały pasek/łuk to odliczanie: gdy się skończy, dymek znika bez otwierania. Stuknięcie poza dymkiem anuluje.
Przy drodze przez Wi-Fi zamiast „Wysyłanie” zegarek pokazuje swój systemowy ekran synchronizacji (nie da się go zmienić poza tekstem).</p>
<div class="grid">{cards}</div></html>""")
