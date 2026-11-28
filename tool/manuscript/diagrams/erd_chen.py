"""HeritageBot - Entity Relationship Diagram in the manuscript's original
Chen style: green entity rectangles, attribute ellipses on a connector line
(primary keys underlined), relationship diamonds with 1 / N cardinalities.
Entities and fields come from erd.ENTITIES (the real Firestore model).

Usage:  python tool/manuscript/diagrams/erd_chen.py OUT.svg
"""

import math
import sys
from html import escape

from PIL import ImageFont

import erd

FONT = "Times New Roman, Times, serif"
AF, EF, RF, CF = 20, 23, 19, 21           # attribute, entity, relationship, cardinality font
EH, AH, P = 48, 30, 36                    # entity height, ellipse height, attribute pitch
ENT_FILL, ENT_LINE = "#A9D18E", "#507E32"
ATT_FILL, ATT_LINE = "#E2F0D9", "#70AD47"
LINE = "#111111"

_fonts = {}


def tw(text, size, bold=False):
    key = (size, bold)
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(r"C:\Windows\Fonts\timesbd.ttf" if bold else r"C:\Windows\Fonts\times.ttf", size)
    return _fonts[key].getlength(text)


def attr_label(key, field):
    name = field.split(" (")[0]
    if "doc id" in field and key == "PK" and name != "general":
        return name + " (PK, FK)", True
    if key == "PK":
        return name + " (PK)", True
    if key == "FK":
        return name + " (FK)", False
    return name, False


def attrs(name):
    return [attr_label(k, f) for k, f, _ in erd.ENTITIES[name][2]]


def ell_w(label):
    return tw(label, AF) + 30


class Diagram:
    def __init__(self):
        self.shapes, self.lines, self.texts = [], [], []
        self.box = {}

    # ---- primitives -------------------------------------------------
    def line(self, pts, hops=()):
        d = f"M {pts[0][0]:.1f} {pts[0][1]:.1f}"
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            if x1 == x2:
                step = 1 if y2 > y1 else -1
                for hy in sorted((h for h in hops if min(y1, y2) + 10 < h < max(y1, y2) - 10), reverse=step < 0):
                    d += f" L {x1:.1f} {hy - 8 * step:.1f} A 8 8 0 0 {1 if step > 0 else 0} {x1:.1f} {hy + 8 * step:.1f}"
            d += f" L {x2:.1f} {y2:.1f}"
        self.lines.append(f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="1.8"/>')

    def arrow(self, x1, y1, x2, y2):
        self.lines.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{LINE}" '
                          f'stroke-width="1.5" marker-end="url(#arrow)"/>')

    def text(self, x, y, s, size, anchor="middle", underline=False, weight="400", italic=False):
        deco = ' text-decoration="underline"' if underline else ""
        st = ' font-style="italic"' if italic else ""
        self.texts.append(f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" font-family="{FONT}" '
                          f'font-size="{size}" font-weight="{weight}"{deco}{st} fill="#000">{escape(s)}</text>')

    def card(self, x, y, s):
        self.text(x, y, s, CF, weight="700")

    # ---- Chen shapes ------------------------------------------------
    def entity(self, name, cx, top, min_w=190):
        title = erd.ENTITIES[name][0]
        w = max(tw(title, EF) + 44, min_w)
        x = cx - w / 2
        self.box[name] = (x, top, w, EH)
        self.shapes.append(f'<rect x="{x:.1f}" y="{top}" width="{w:.1f}" height="{EH}" fill="{ENT_FILL}" '
                           f'stroke="{ENT_LINE}" stroke-width="2.2"/>')
        self.text(cx, top + EH / 2 + EF * 0.34, title, EF)
        return self.box[name]

    def ellipse(self, left, cy, label, pk):
        w = ell_w(label)
        self.shapes.append(f'<ellipse cx="{left + w / 2:.1f}" cy="{cy:.1f}" rx="{w / 2:.1f}" ry="{AH / 2}" '
                           f'fill="{ATT_FILL}" stroke="{ATT_LINE}" stroke-width="1.6"/>')
        self.text(left + w / 2, cy + AF * 0.33, label, AF, underline=pk)
        return w

    def comb_single(self, name, side="right", offset=26):
        """Spine from the bottom of the entity; one column of ellipses beside it."""
        x, y, w, h = self.box[name]
        items = attrs(name)
        sx = x + offset if side == "right" else x + w - offset
        ys = [y + h + 30 + k * P for k in range(len(items))]
        self.line([(sx, y + h), (sx, ys[-1])])
        for (label, pk), cy in zip(items, ys):
            ew = ell_w(label)
            if side == "right":
                self.arrow(sx, cy, sx + 26, cy)
                self.ellipse(sx + 28, cy, label, pk)
            else:
                self.arrow(sx, cy, sx - 26, cy)
                self.ellipse(sx - 28 - ew, cy, label, pk)
        return max(ell_w(lbl) for lbl, _ in items) + 28 + (sx - x)

    def comb_double(self, name, up):
        """Spine from the top (up) or bottom of the entity; ellipses both sides."""
        x, y, w, h = self.box[name]
        items = attrs(name)
        rows = math.ceil(len(items) / 2)
        sx = x + w / 2
        if up:
            ys = [y - 30 - (rows - 1 - i) * P for i in range(rows)]
            self.line([(sx, y), (sx, ys[0])])
        else:
            ys = [y + h + 30 + i * P for i in range(rows)]
            self.line([(sx, y + h), (sx, ys[-1])])
        for i, (label, pk) in enumerate(items):
            cy = ys[i % rows]
            if i < rows:
                self.arrow(sx, cy, sx - 26, cy)
                self.ellipse(sx - 28 - ell_w(label), cy, label, pk)
            else:
                self.arrow(sx, cy, sx + 26, cy)
                self.ellipse(sx + 28, cy, label, pk)

    def diamond(self, cx, cy, label):
        lines = label.split("\n")
        hw = max(tw(s, RF) for s in lines) / 2 + 44
        hh = len(lines) * RF * 0.62 + 22
        self.shapes.append(f'<polygon points="{cx - hw:.1f},{cy} {cx},{cy - hh:.1f} {cx + hw:.1f},{cy} {cx},{cy + hh:.1f}" '
                           f'fill="#FFFFFF" stroke="{ENT_LINE}" stroke-width="2"/>')
        top = cy - (len(lines) - 1) * RF * 0.55 + RF * 0.33
        for i, s in enumerate(lines):
            self.text(cx, top + i * RF * 1.1, s, RF)
        return hw, hh

    def svg(self, width, height):
        return "\n".join([
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
            '<defs><marker id="arrow" markerWidth="10" markerHeight="10" refX="9" refY="5" orient="auto" markerUnits="userSpaceOnUse">'
            f'<path d="M0,1 L9,5 L0,9 z" fill="{LINE}"/></marker></defs>',
            f'<rect width="{width}" height="{height}" fill="#FFFFFF"/>',
            f'<rect x="5" y="5" width="{width - 10}" height="{height - 10}" fill="none" stroke="#333" stroke-width="2"/>',
            *self.lines, *self.shapes, *self.texts, "</svg>"])


def main(out):
    d = Diagram()
    # ---- band 3: the five collections linked to both users and heritage sites
    CHILD_TOP, PITCH, X0 = 480, 420, 165
    kids = ["submissions", "bookmarks", "journal", "usage", "narratives"]
    kx = {}
    for i, n in enumerate(kids):
        bx = X0 + i * PITCH
        w = max(tw(erd.ENTITIES[n][0], EF) + 44, 190)
        d.entity(n, bx + w / 2, CHILD_TOP)
        kx[n] = bx
    extent = {n: d.comb_single(n) for n in kids}
    centre = {n: d.box[n][0] + d.box[n][2] / 2 for n in kids}

    # ---- band 1: notifications, users, settings (attributes above)
    B1_TOP = 222
    ux = centre["journal"]
    d.entity("users", ux, B1_TOP, min_w=270)
    d.entity("notifications", 345, B1_TOP)
    d.entity("settings", 1920, B1_TOP)
    for n in ("users", "notifications", "settings"):
        d.comb_double(n, up=True)
    mid1 = B1_TOP + EH / 2

    def horiz_rel(a, b, label, ca, cb):
        ax, ay, aw, ah = d.box[a]
        bx, by, bw, bh = d.box[b]
        x1, x2 = ax + aw, bx
        cx = (x1 + x2) / 2
        hw, _ = d.diamond(cx, mid1 if ay == B1_TOP else ay + EH / 2, label)
        y = ay + EH / 2
        d.line([(x1, y), (cx - hw, y)])
        d.line([(cx + hw, y), (x2, y)])
        d.card(x1 + 16, y - 10, ca)
        d.card(x2 - 16, y - 10, cb)

    horiz_rel("notifications", "users", "receives\nnotifications", "N", "1")
    horiz_rel("users", "settings", "configures", "N", "1")

    # ---- band 2: users -> each child (nested elbows from the users box bottom)
    D2 = 410
    ubx, uby, ubw, ubh = d.box["users"]
    ubot = uby + ubh
    rels_u = {  # child: (label, diamond x, entry offset on users bottom, level y)
        "submissions": ("submits\nstory", centre["submissions"] + 62, -105, 304),
        "bookmarks": ("saves", centre["bookmarks"], -55, 334),
        "journal": ("writes", centre["journal"], 0, None),
        "usage": ("generates", centre["usage"], 55, 334),
        "narratives": ("receives\nnarratives", centre["narratives"], 105, 304),
    }
    for n, (label, x_d, off, level) in rels_u.items():
        hw, hh = d.diamond(x_d, D2, label)
        ex = ux + off
        pts = [(ex, ubot)] + ([(ex, level), (x_d, level)] if level else []) + [(x_d, D2 - hh)]
        d.line(pts)
        d.line([(x_d, D2 + hh), (x_d, CHILD_TOP)])
        d.card(ex + (12 if off >= 0 else -12), ubot + 20, "1")
        d.card(x_d + 14, CHILD_TOP - 8, "N")

    # submissions -> notifications ("triggers")
    nbx, nby, nbw, nbh = d.box["notifications"]
    tx = d.box["submissions"][0] + 52
    hw, hh = d.diamond(tx, 372, "triggers")
    d.line([(tx, nby + nbh), (tx, 372 - hh)])
    d.line([(tx, 372 + hh), (tx, CHILD_TOP)])
    d.card(tx - 14, nby + nbh + 20, "N")
    d.card(tx - 14, CHILD_TOP - 8, "1")

    # ---- band 5: heritage sites and historical contents (attributes below)
    B5_TOP, SX, CX = 1292, 1175, 1955
    d.entity("sites", SX, B5_TOP, min_w=300)
    d.entity("contents", CX, B5_TOP)
    d.comb_double("sites", up=False)
    d.comb_double("contents", up=False)
    horiz_rel("sites", "contents", "has historical\ndata", "1", "N")

    # ---- band 4: each child -> heritage sites (lane left of the child box)
    D4 = 1128
    rels_s = {  # child: (label, entry offset on sites top, level y)
        "submissions": ("belongs to", -120, 1262),
        "bookmarks": ("saved as", -80, 1232),
        "journal": ("recalled in", -40, 1202),
        "usage": ("viewed in", 60, 1202),
        "narratives": ("narrated in", 105, 1232),
    }
    for n, (label, off, level) in rels_s.items():
        bx, by, bw, bh = d.box[n]
        lane = bx - 34
        hw, hh = d.diamond(lane, D4, label)
        d.line([(bx, by + bh / 2), (lane, by + bh / 2), (lane, D4 - hh)])
        ex = SX + off
        d.line([(lane, D4 + hh), (lane, level), (ex, level), (ex, B5_TOP)])
        d.card(bx - 14, by + bh / 2 - 8, "N")
        d.card(ex + (12 if off >= 0 else -12), B5_TOP - 8, "1")

    # historical_contents <-> ai_narratives ("grounds", many to many)
    nx, ny, nw, nh = d.box["narratives"]
    g = kx["narratives"] + extent["narratives"] + 30
    hw, hh = d.diamond(g, D4, "grounds")
    d.line([(nx + nw, ny + nh / 2), (g, ny + nh / 2), (g, D4 - hh)])
    entry = CX + 70
    d.line([(g, D4 + hh), (g, 1250), (entry, 1250), (entry, B5_TOP)])
    d.card(nx + nw + 16, ny + nh / 2 - 8, "N")
    d.card(entry + 14, B5_TOP - 8, "M")

    width = int(g + hw + 30)
    height = int(B5_TOP + EH + 30 + 7 * P + AH / 2 + 30)
    open(out, "w", encoding="utf-8").write(d.svg(width, height))
    print(f"{out}: {width}x{height}")


if __name__ == "__main__":
    main(sys.argv[1])
