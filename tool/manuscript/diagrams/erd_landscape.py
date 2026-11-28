"""HeritageBot - Entity Relationship Diagram, landscape layout (for the
manuscript's landscape figure page). Same entities/fields as erd.py.

Layout: users (top) drops into the middle row through one horizontal trunk;
heritage_sites (bottom) rises into the middle row through another.
Usage:  python tool/manuscript/diagrams/erd_landscape.py OUT.svg
"""

import sys

import erd
from erd import ENTITIES, FONT, LINE, _ln, draw_entity, label, legend, many, one

W = 300
GAP = 74
erd.W = W                      # box width used by erd.draw_entity / erd.box
# Larger text for the printed landscape page; data types are left to the
# Data Dictionary tables so the field names can be bigger.
erd.ROW, erd.HEAD, erd.SUB_H = 26, 40, 24
erd.TITLE_F, erd.SUB_F, erd.KEY_F, erd.FIELD_F = 21, 16, 17, 20
erd.KEY_COL, erd.SHOW_TYPES = 40, False
erd.LABEL_F, erd.LEGEND_F = 18, 19

order = ["notifications", "submissions", "bookmarks", "journal", "narratives", "usage"]
TOP = 24
MID = TOP + max(erd.height(n) for n in ("users", "settings")) + 100
BOT = MID + max(erd.height(n) for n in order) + 130
POS = {name: (40 + i * (W + GAP), MID) for i, name in enumerate(order)}
POS["users"] = (POS["bookmarks"][0] + (W + GAP) // 2, TOP)
POS["settings"] = (POS["usage"][0], TOP)
POS["sites"] = (POS["bookmarks"][0] + (W + GAP) // 2, BOT)
POS["contents"] = (POS["narratives"][0] + (W + GAP) // 2, BOT)
erd.POS = POS


def vline(x, y1, y2, hops=()):
    lo, hi = sorted((y1, y2))
    d = f"M {x} {lo}"
    for hy in sorted(h for h in hops if lo + 10 < h < hi - 10):
        d += f" L {x} {hy - 7} A 7 7 0 0 1 {x} {hy + 7}"
    d += f" L {x} {hi}"
    return f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="2"/>'


def hbus(src, down, bus_y, targets, offset):
    """Trunk from the bottom (down=True) or top of [src] to a horizontal bus,
    then a vertical branch into each target's top (or bottom) edge."""
    x, y, w, h = erd.box(src)
    sx = x + w / 2
    sy = y + h if down else y
    xs = []
    s = []
    for t, text in targets:
        tx, ty, tw, th = erd.box(t)
        bx = tx + tw / 2 + offset
        ey = ty if down else ty + th
        xs.append(bx)
        s += [_ln(bx, bus_y, bx, ey), many(bx, ey, 0, -1 if down else 1),
              f'<circle cx="{bx}" cy="{bus_y}" r="3.5" fill="{LINE}"/>',
              label(bx + 16, (bus_y + ey) / 2 + 5, text, "start")]
    s = [_ln(sx, sy, sx, bus_y), one(sx, sy, 0, 1 if down else -1),
         _ln(min(xs + [sx]), bus_y, max(xs + [sx]), bus_y)] + s
    return "\n".join(s)


def side_link(a, a_field, b, b_field, text, many_a=False):
    """Elbow between two horizontally adjacent boxes (a left of b or vice versa)."""
    ax, ay, aw, ah = erd.box(a)
    bx, by, bw, bh = erd.box(b)
    y1, y2 = erd.row_y(a, a_field), erd.row_y(b, b_field)
    if ax < bx:
        x1, x2, u1, u2 = ax + aw, bx, 1, -1
    else:
        x1, x2, u1, u2 = ax, bx + bw, -1, 1
    lane = (x1 + x2) / 2
    s = [_ln(x1, y1, lane, y1), _ln(lane, y1, lane, y2), _ln(lane, y2, x2, y2),
         (many if many_a else one)(x1, y1, u1, 0), many(x2, y2, u2, 0),
         label(lane, min(y1, y2) - 10, text)]
    return "\n".join(s)


def main(out):
    width = POS["usage"][0] + W + 40
    bottom = max(POS[n][1] + erd.height(n) for n in POS)
    height_px = bottom + 70
    users_bus = MID - 50
    sites_bus = max(POS[n][1] + erd.height(n) for n in order) + 62
    nx, ny, nw, nh = erd.box("narratives")
    cx, cy, cw, ch = erd.box("contents")
    gx = nx + nw - 25  # 'grounds' line: contents top -> narratives bottom
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height_px}" viewBox="0 0 {width} {height_px}">',
             f'<rect width="{width}" height="{height_px}" fill="#FFFFFF"/>',
             hbus("users", True, users_bus, [
                 ("notifications", "is notified"), ("submissions", "submits"),
                 ("bookmarks", "saves"), ("journal", "writes"),
                 ("narratives", "receives"), ("usage", "generates")], -60),
             hbus("sites", False, sites_bus, [
                 ("submissions", "described in"), ("bookmarks", "saved in"),
                 ("journal", "recalled in"), ("narratives", "narrated in"),
                 ("usage", "viewed in")], -60),
             side_link("submissions", "id", "notifications", "submissionId", "triggers"),
             side_link("sites", "id", "contents", "siteId", "has sources"),
             vline(gx, cy, ny + nh, hops=(sites_bus,)),
             many(gx, cy, 0, -1), many(gx, ny + nh, 0, 1),
             label(gx + 16, cy - 40, "grounds", "start")]
    parts += [draw_entity(n) for n in ENTITIES]
    parts.append(legend(40, height_px - 26))
    parts.append("</svg>")
    open(out, "w", encoding="utf-8").write("\n".join(parts))
    print(f"{out}: {width}x{height_px}")


if __name__ == "__main__":
    main(sys.argv[1])
