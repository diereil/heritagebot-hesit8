"""HeritageBot - Network Design (Fig. 73), Network Model (Fig. 74) and Network
Topology (Fig. 75), redrawn to match the real app: one Android application
(tourist, community contributor and administrator roles) that reaches the
cloud services directly through the internet; no separate application server.
Black line icons with upper-case labels, like the manuscript's originals.

Usage:  python tool/manuscript/diagrams/network_diagrams.py OUT_DIR
        (writes network_design.svg, network_model.svg, network_topology.svg)
"""

import math
import pathlib
import sys
from html import escape

FONT = "Times New Roman, Times, serif"
K = "#111111"
SKY, HILL, HILL2 = "#BFE0F5", "#9CC86A", "#6FA23C"


def label(x, y, s, size=22, weight="400", anchor="middle"):
    out = []
    for i, part in enumerate(s.split("\n")):
        out.append(f'<text x="{x:.1f}" y="{y + i * size * 1.15:.1f}" text-anchor="{anchor}" font-family="{FONT}" '
                   f'font-size="{size}" font-weight="{weight}" fill="{K}">{escape(part)}</text>')
    return "\n".join(out)


# ---------------------------------------------------------------- icons
def phone(cx, cy, h):
    w = h * 0.52
    x, y = cx - w / 2, cy - h / 2
    sx, sy, sw, sh = x + w * 0.08, y + h * 0.09, w * 0.84, h * 0.80
    return "\n".join([
        f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{w * 0.14:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="3.5"/>',
        f'<rect x="{sx:.1f}" y="{sy:.1f}" width="{sw:.1f}" height="{sh:.1f}" fill="{SKY}"/>',
        f'<path d="M {sx:.1f} {sy + sh * 0.72:.1f} Q {sx + sw * 0.35:.1f} {sy + sh * 0.55:.1f} {sx + sw:.1f} {sy + sh * 0.66:.1f} '
        f'L {sx + sw:.1f} {sy + sh:.1f} L {sx:.1f} {sy + sh:.1f} Z" fill="{HILL}"/>',
        f'<path d="M {sx:.1f} {sy + sh * 0.86:.1f} Q {sx + sw * 0.6:.1f} {sy + sh * 0.74:.1f} {sx + sw:.1f} {sy + sh * 0.84:.1f} '
        f'L {sx + sw:.1f} {sy + sh:.1f} L {sx:.1f} {sy + sh:.1f} Z" fill="{HILL2}"/>',
        f'<rect x="{sx:.1f}" y="{sy:.1f}" width="{sw:.1f}" height="{sh * 0.13:.1f}" fill="#FFFFFF"/>',
        f'<circle cx="{sx + sw * 0.12:.1f}" cy="{sy + sh * 0.065:.1f}" r="{sw * 0.06:.1f}" fill="#4A90D9"/>',
        f'<line x1="{sx + sw * 0.24:.1f}" y1="{sy + sh * 0.05:.1f}" x2="{sx + sw * 0.7:.1f}" y2="{sy + sh * 0.05:.1f}" stroke="#AAAAAA" stroke-width="3"/>',
        f'<ellipse cx="{sx + sw * 0.45:.1f}" cy="{sy + sh * 0.36:.1f}" rx="{sw * 0.16:.1f}" ry="{sh * 0.05:.1f}" fill="#FFFFFF"/>',
        f'<rect x="{cx - w * 0.15:.1f}" y="{y + h * 0.035:.1f}" width="{w * 0.3:.1f}" height="{h * 0.02:.1f}" rx="2" fill="{K}"/>'])


def router(cx, cy, s):
    w, h = s, s * 0.28
    x, y = cx - w / 2, cy - h / 2 + s * 0.18
    p = [f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h * 0.25:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="5"/>']
    for ax in (cx - w * 0.22, cx + w * 0.22):
        p.append(f'<line x1="{ax:.1f}" y1="{y:.1f}" x2="{ax:.1f}" y2="{y - s * 0.38:.1f}" stroke="{K}" stroke-width="5"/>')
        p.append(f'<circle cx="{ax:.1f}" cy="{y - s * 0.03:.1f}" r="{s * 0.04:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="4"/>')
        for r in (s * 0.12, s * 0.2):
            top = y - s * 0.38
            p.append(f'<path d="M {ax - r * 0.2:.1f} {top - r * 0.9:.1f} A {r:.1f} {r:.1f} 0 0 1 {ax + r * 0.9:.1f} {top + r * 0.2:.1f}" '
                     f'fill="none" stroke="{K}" stroke-width="5" stroke-linecap="round"/>')
    for i in range(4):
        p.append(f'<circle cx="{x + w * 0.12 + i * w * 0.08:.1f}" cy="{y + h / 2:.1f}" r="{s * 0.022:.1f}" fill="{K}"/>')
    p.append(f'<line x1="{x + w * 0.55:.1f}" y1="{y + h / 2:.1f}" x2="{x + w * 0.88:.1f}" y2="{y + h / 2:.1f}" stroke="{K}" stroke-width="5" stroke-linecap="round"/>')
    for fx in (x + w * 0.15, x + w * 0.85):
        p.append(f'<rect x="{fx - s * 0.05:.1f}" y="{y + h:.1f}" width="{s * 0.1:.1f}" height="{s * 0.06:.1f}" fill="{K}"/>')
    return "\n".join(p)


def database(cx, cy, s):
    w, h = s * 0.8, s
    x, y = cx - w / 2, cy - h / 2
    ry = h * 0.11
    p = [f'<path d="M {x:.1f} {y + ry:.1f} L {x:.1f} {y + h - ry:.1f} A {w / 2:.1f} {ry:.1f} 0 0 0 {x + w:.1f} {y + h - ry:.1f} '
         f'L {x + w:.1f} {y + ry:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="4.5"/>',
         f'<ellipse cx="{cx:.1f}" cy="{y + ry:.1f}" rx="{w / 2:.1f}" ry="{ry:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="4.5"/>']
    for i in (1, 2, 3):
        yy = y + ry + i * (h - 2 * ry) / 4
        p.append(f'<path d="M {x:.1f} {yy:.1f} A {w / 2:.1f} {ry:.1f} 0 0 0 {x + w:.1f} {yy:.1f}" fill="none" stroke="{K}" stroke-width="4.5"/>')
        p.append(f'<circle cx="{x + w * 0.1:.1f}" cy="{yy + ry * 0.55:.1f}" r="{s * 0.022:.1f}" fill="#FFFFFF" stroke="{K}" stroke-width="2.5"/>')
    return "\n".join(p)


def chip(cx, cy, s):
    w = s * 0.62
    x, y = cx - w / 2, cy - w / 2
    p = [f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{w:.1f}" rx="6" fill="#FFFFFF" stroke="{K}" stroke-width="4"/>',
         f'<rect x="{x + w * 0.2:.1f}" y="{y + w * 0.2:.1f}" width="{w * 0.6:.1f}" height="{w * 0.6:.1f}" rx="4" fill="#FFFFFF" stroke="{K}" stroke-width="3"/>',
         f'<text x="{cx:.1f}" y="{cy + s * 0.08:.1f}" text-anchor="middle" font-family="Arial, sans-serif" font-size="{s * 0.22:.0f}" font-weight="700" fill="{K}">AI</text>']
    for i in range(5):
        o = w * (0.14 + i * 0.18)
        for x1, y1, x2, y2 in ((x + o, y, x + o, y - s * 0.14), (x + o, y + w, x + o, y + w + s * 0.14),
                               (x, y + o, x - s * 0.14, y + o), (x + w, y + o, x + w + s * 0.14, y + o)):
            p.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{K}" stroke-width="3"/>')
            p.append(f'<circle cx="{x2:.1f}" cy="{y2:.1f}" r="3.5" fill="#FFFFFF" stroke="{K}" stroke-width="2.5"/>')
    return "\n".join(p)


def shield(cx, cy, s):
    w, h = s * 0.7, s * 0.86
    x, y = cx - w / 2, cy - h / 2
    d = (f"M {cx:.1f} {y:.1f} L {x + w:.1f} {y + h * 0.16:.1f} L {x + w:.1f} {y + h * 0.48:.1f} "
         f"Q {x + w:.1f} {y + h * 0.85:.1f} {cx:.1f} {y + h:.1f} Q {x:.1f} {y + h * 0.85:.1f} {x:.1f} {y + h * 0.48:.1f} "
         f"L {x:.1f} {y + h * 0.16:.1f} Z")
    lw, lh = w * 0.4, h * 0.26
    lx, ly = cx - lw / 2, cy - h * 0.02
    return "\n".join([
        f'<path d="{d}" fill="#FFFFFF" stroke="{K}" stroke-width="4.5" stroke-linejoin="round"/>',
        f'<path d="M {lx + lw * 0.2:.1f} {ly:.1f} L {lx + lw * 0.2:.1f} {ly - lh * 0.45:.1f} A {lw * 0.3:.1f} {lw * 0.3:.1f} 0 0 1 '
        f'{lx + lw * 0.8:.1f} {ly - lh * 0.45:.1f} L {lx + lw * 0.8:.1f} {ly:.1f}" fill="none" stroke="{K}" stroke-width="4"/>',
        f'<rect x="{lx:.1f}" y="{ly:.1f}" width="{lw:.1f}" height="{lh:.1f}" rx="4" fill="{K}"/>',
        f'<circle cx="{cx:.1f}" cy="{ly + lh * 0.45:.1f}" r="{lw * 0.09:.1f}" fill="#FFFFFF"/>'])


def cloud_path(cx, cy, s):
    w = s * 0.95
    x, y = cx - w / 2, cy - s * 0.1
    return (f"M {x + w * 0.18:.1f} {y + s * 0.3:.1f} "
            f"A {s * 0.16:.1f} {s * 0.16:.1f} 0 0 1 {x + w * 0.2:.1f} {y - s * 0.02:.1f} "
            f"A {s * 0.22:.1f} {s * 0.22:.1f} 0 0 1 {x + w * 0.62:.1f} {y - s * 0.12:.1f} "
            f"A {s * 0.17:.1f} {s * 0.17:.1f} 0 0 1 {x + w * 0.84:.1f} {y + s * 0.3:.1f} Z")


def media_cloud(cx, cy, s):
    p = [f'<path d="{cloud_path(cx, cy - s * 0.12, s)}" fill="#FFFFFF" stroke="{K}" stroke-width="4.5" stroke-linejoin="round"/>']
    fw, fh = s * 0.46, s * 0.34
    fx, fy = cx - fw / 2, cy + s * 0.08
    p += [f'<rect x="{fx:.1f}" y="{fy:.1f}" width="{fw:.1f}" height="{fh:.1f}" rx="4" fill="#FFFFFF" stroke="{K}" stroke-width="4"/>',
          f'<path d="M {fx + 4:.1f} {fy + fh - 4:.1f} L {fx + fw * 0.35:.1f} {fy + fh * 0.45:.1f} L {fx + fw * 0.55:.1f} {fy + fh * 0.7:.1f} '
          f'L {fx + fw * 0.72:.1f} {fy + fh * 0.5:.1f} L {fx + fw - 4:.1f} {fy + fh - 4:.1f} Z" fill="{K}"/>',
          f'<circle cx="{fx + fw * 0.75:.1f}" cy="{fy + fh * 0.27:.1f}" r="{s * 0.035:.1f}" fill="{K}"/>',
          f'<line x1="{cx:.1f}" y1="{cy - s * 0.02:.1f}" x2="{cx:.1f}" y2="{fy:.1f}" stroke="{K}" stroke-width="4"/>']
    return "\n".join(p)


def map_icon(cx, cy, s):
    w, h = s * 0.84, s * 0.6
    x, y = cx - w / 2, cy - h / 2 + s * 0.12
    pts = [(x, y + h * 0.08), (x + w / 3, y), (x + 2 * w / 3, y + h * 0.08), (x + w, y),
           (x + w, y + h * 0.92), (x + 2 * w / 3, y + h), (x + w / 3, y + h * 0.92), (x, y + h)]
    poly = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
    px, py = cx + s * 0.05, y - s * 0.05
    r = s * 0.16
    return "\n".join([
        f'<polygon points="{poly}" fill="#FFFFFF" stroke="{K}" stroke-width="4.5" stroke-linejoin="round"/>',
        f'<line x1="{x + w / 3:.1f}" y1="{y:.1f}" x2="{x + w / 3:.1f}" y2="{y + h * 0.92:.1f}" stroke="{K}" stroke-width="3.5"/>',
        f'<line x1="{x + 2 * w / 3:.1f}" y1="{y + h * 0.08:.1f}" x2="{x + 2 * w / 3:.1f}" y2="{y + h:.1f}" stroke="{K}" stroke-width="3.5"/>',
        f'<path d="M {x + w * 0.06:.1f} {y + h * 0.7:.1f} Q {x + w * 0.3:.1f} {y + h * 0.45:.1f} {x + w * 0.5:.1f} {y + h * 0.62:.1f} '
        f'T {x + w * 0.94:.1f} {y + h * 0.5:.1f}" fill="none" stroke="{K}" stroke-width="3.5" stroke-dasharray="8 6"/>',
        f'<path d="M {px:.1f} {py + r * 2.3:.1f} L {px - r * 0.9:.1f} {py + r * 0.4:.1f} A {r:.1f} {r:.1f} 0 1 1 {px + r * 0.9:.1f} {py + r * 0.4:.1f} Z" '
        f'fill="{K}"/>',
        f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{r * 0.42:.1f}" fill="#FFFFFF"/>'])


SERVICES = [  # (icon, label, detail)
    (shield, "FIREBASE AUTHENTICATION", "sign-in, Google sign-in,\nemail verification"),
    (database, "CLOUD FIRESTORE", "records and vector\nembeddings"),
    (chip, "GOOGLE GEMINI API", "embeddings, narratives,\ntranslation"),
    (media_cloud, "CLOUDINARY", "photos and videos"),
    (map_icon, "MAP AND REFERENCE SERVICES", "OpenStreetMap, Valhalla, Overpass,\nNominatim, Wikipedia"),
]
USERS = [("TOURIST", "HeritageBot Android app"), ("COMMUNITY CONTRIBUTOR", "HeritageBot Android app"),
         ("ADMINISTRATOR", "HeritageBot Android app")]


def defs():
    return ('<defs><marker id="ah" markerWidth="16" markerHeight="16" refX="14" refY="8" orient="auto-start-reverse" '
            f'markerUnits="userSpaceOnUse"><path d="M0,1 L15,8 L0,15 z" fill="{K}"/></marker></defs>')


def arrow(x1, y1, x2, y2, both=True, gap=0):
    if gap:
        d = math.hypot(x2 - x1, y2 - y1)
        ux, uy = (x2 - x1) / d, (y2 - y1) / d
        x1, y1, x2, y2 = x1 + ux * gap, y1 + uy * gap, x2 - ux * gap, y2 - uy * gap
    start = ' marker-start="url(#ah)"' if both else ""
    return (f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{K}" stroke-width="3.5"'
            f'{start} marker-end="url(#ah)"/>')


def svg(w, h, body):
    return "\n".join([f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
                      defs(), f'<rect width="{w}" height="{h}" fill="#FFFFFF"/>', *body, "</svg>"])


def user_column(x, ys, ph=150, size=21):
    out = []
    for (name, sub), y in zip(USERS, ys):
        out += [phone(x, y, ph), label(x, y + ph / 2 + 30, name, size), label(x, y + ph / 2 + 54, sub, size - 4)]
    return out


# ---------------------------------------------------------------- figures
def network_design():
    W, H = 1853, 1000
    b = []
    ux, uys = 230, [150, 470, 790]
    rx, ry = 820, 470
    b += user_column(ux, uys, 165)
    b += [router(rx, ry, 230), label(rx, ry + 125, "INTERNET SERVICE", 23, "700"),
          label(rx, ry + 152, "Wi-Fi or mobile data", 18)]
    for y in uys:
        b.append(arrow(ux + 70, y, rx - 140, ry + (y - ry) * 0.25))
    sx = 1530
    sys_ = [95, 285, 475, 665, 855]
    for (icon, name, detail), y in zip(SERVICES, sys_):
        b += [icon(sx - 230, y, 120), label(sx - 140, y - 12, name, 21, "700", "start"),
              label(sx - 140, y + 16, detail, 17, anchor="start")]
        b.append(arrow(rx + 140, ry + (y - ry) * 0.25, sx - 305, y))
    b.append(label(W / 2, H - 18, "All three user roles use the same HeritageBot Android application; there is no separate application server.", 18))
    return svg(W, H, b)


def layer_box(x, y, w, h, title):
    return [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#FFFFFF" stroke="{K}" stroke-width="4"/>',
            label(x + w / 2, y + 44, title, 28, "700")]


def network_model():
    W, H = 1778, 1000
    b = []
    b += layer_box(30, 30, 400, 940, "CLIENT LAYER")
    b += user_column(230, [210, 500, 790], 150)
    b += layer_box(560, 300, 420, 400, "INTERNET ACCESS LAYER")
    b += [router(770, 520, 220), label(770, 640, "INTERNET SERVICE", 22), label(770, 666, "Wi-Fi or mobile data", 17)]
    b += layer_box(1110, 30, 640, 940, "CLOUD SERVICES LAYER")
    ys = [175, 355, 535, 715, 880]
    for (icon, name, detail), y in zip(SERVICES, ys):
        b += [icon(1215, y, 112), label(1300, y - 10, name, 20, "700", "start"),
              label(1300, y + 16, detail, 16, anchor="start")]
    b.append(arrow(434, 500, 556, 500))
    b.append(arrow(984, 500, 1106, 500))
    return svg(W, H, b)


def network_topology():
    W, H = 1778, 1000
    b = []
    hx, hy = 860, 500
    b += [router(hx, hy - 20, 230), label(hx, hy + 105, "INTERNET SERVICE", 23, "700"),
          label(hx, hy + 132, "(central connection point)", 18)]
    users = [(200, 160), (200, 480), (200, 800)]
    for (name, sub), (x, y) in zip(USERS, users):
        b += [phone(x, y, 150), label(x, y + 105, name, 20), label(x, y + 128, sub, 16)]
        b.append(arrow(x + 60, y, hx - 125, hy + (y - hy) * 0.3))
    for k, (icon, name, detail) in enumerate(SERVICES):
        ang = math.radians(-62 + k * 31)
        x, y = hx + 470 * math.cos(ang) + 40, hy - 10 + 400 * math.sin(ang)
        b += [icon(x, y, 105), label(x + 75, y - 8, name, 19, "700", "start"),
              label(x + 75, y + 16, detail, 15, anchor="start")]
        b.append(arrow(hx + 128, hy + 25 + 45 * math.sin(ang), x - 62 * math.cos(ang), y - 62 * math.sin(ang)))
    return svg(W, H, b)


def main(out_dir):
    out = pathlib.Path(out_dir)
    for name, fn in (("network_design", network_design), ("network_model", network_model),
                     ("network_topology", network_topology)):
        (out / f"{name}.svg").write_text(fn(), encoding="utf-8")
        print(out / f"{name}.svg")


if __name__ == "__main__":
    main(sys.argv[1])
