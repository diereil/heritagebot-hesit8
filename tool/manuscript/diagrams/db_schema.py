"""HeritageBot - Database Design figure in the manuscript's original style:
green-headed table boxes (PK / FK prefixes) with arrows from every foreign
key to the collection it references. Fields come from erd.ENTITIES.

Usage:  python tool/manuscript/diagrams/db_schema.py OUT.svg
"""

import sys
from html import escape

import erd

FONT = "Arial, Helvetica, sans-serif"
HEADER = "#70AD47"
LINE = "#111111"
W, ROW, HEAD, GAP = 300, 26, 36, 96
FIELD_F, TITLE_F = 19, 21
LANES = (24, 48, 72)          # x offsets of the three lanes inside each gap

ORDER = ["notifications", "submissions", "bookmarks", "journal", "narratives", "usage"]
TOP = 36


def rows(name):
    return erd.ENTITIES[name][2]


def height(name):
    return HEAD + len(rows(name)) * ROW


MID = TOP + max(height(n) for n in ("users", "settings")) + 100
BOT = MID + max(height(n) for n in ORDER) + 110
POS = {n: (40 + i * (W + GAP), MID) for i, n in enumerate(ORDER)}
POS["users"] = (POS["bookmarks"][0] + (W + GAP) // 2 + 100, TOP)
POS["settings"] = (POS["usage"][0], TOP)
POS["sites"] = (POS["bookmarks"][0] + (W + GAP) // 2 + 100, BOT)
POS["contents"] = (POS["narratives"][0] + (W + GAP) // 2, BOT)


def box(name):
    x, y = POS[name]
    return x, y, W, height(name)


def row_y(name, field):
    x, y, w, h = box(name)
    for i, (_, f, _) in enumerate(rows(name)):
        if f.startswith(field):
            return y + HEAD + i * ROW + ROW / 2
    raise KeyError(field)


def table(name):
    x, y, w, h = box(name)
    title = erd.ENTITIES[name][0]
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#FFFFFF" stroke="{LINE}" stroke-width="2"/>',
         f'<rect x="{x}" y="{y}" width="{w}" height="{HEAD}" fill="{HEADER}" stroke="{LINE}" stroke-width="2"/>',
         f'<text x="{x + w / 2}" y="{y + HEAD * 0.7:.1f}" text-anchor="middle" font-family="{FONT}" '
         f'font-size="{TITLE_F}" font-weight="700" fill="#000">{escape(title)}</text>']
    for i, (key, field, _) in enumerate(rows(name)):
        ry = y + HEAD + i * ROW
        if i:
            s.append(f'<line x1="{x}" y1="{ry}" x2="{x + w}" y2="{ry}" stroke="#555" stroke-width="1"/>')
        label = f"{key} {field}" if key else field
        weight = "700" if key == "PK" else "400"
        s.append(f'<text x="{x + 10}" y="{ry + ROW * 0.72:.1f}" font-family="{FONT}" font-size="{FIELD_F}" '
                 f'font-weight="{weight}" fill="#000">{escape(label)}</text>')
    return "\n".join(s)


def path(points, arrow=False, hops=()):
    """Orthogonal polyline; hops = y levels where a vertical segment jumps a line."""
    d = f"M {points[0][0]} {points[0][1]}"
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        if x1 == x2:
            lo, hi = (y1, y2)
            step = 1 if y2 > y1 else -1
            for hy in sorted((h for h in hops if min(y1, y2) + 10 < h < max(y1, y2) - 10), reverse=step < 0):
                d += f" L {x1} {hy - 7 * step} A 7 7 0 0 {1 if step > 0 else 0} {x1} {hy + 7 * step}"
        d += f" L {x2} {y2}"
    marker = ' marker-end="url(#arrow)"' if arrow else ""
    return f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="2"{marker}/>'


def dot(x, y):
    return f'<circle cx="{x}" cy="{y}" r="4" fill="{LINE}"/>'


def main(out):
    width = POS["usage"][0] + W + 40 + 40
    height_px = max(POS[n][1] + height(n) for n in POS) + 40
    users_bus = MID - 46
    sites_bus = max(POS[n][1] + height(n) for n in ORDER) + 46
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height_px}" viewBox="0 0 {width} {height_px}">',
         '<defs><marker id="arrow" markerWidth="14" markerHeight="14" refX="12" refY="7" orient="auto" markerUnits="userSpaceOnUse">'
         f'<path d="M0,0 L14,7 L0,14 z" fill="{LINE}"/></marker></defs>',
         f'<rect width="{width}" height="{height_px}" fill="#FFFFFF"/>',
         f'<rect x="6" y="6" width="{width - 12}" height="{height_px - 12}" fill="none" stroke="#333" stroke-width="2"/>']

    right = lambda n: POS[n][0] + W
    left = lambda n: POS[n][0]

    # Foreign keys that reference users: out of the right side, up a lane to the users bus.
    to_users = [("notifications", "uid"), ("submissions", "contributorId"), ("bookmarks", "uid"),
                ("journal", "userId"), ("narratives", "userId"), ("usage", "userId")]
    up_x = []
    for n, f in to_users:
        y, lx = row_y(n, f), right(n) + LANES[0]
        up_x.append(lx)
        p.append(path([(right(n), y), (lx, y), (lx, users_bus)]))
        p.append(dot(lx, users_bus))
    ux, uy, uw, uh = box("users")
    tx = ux + uw / 2
    p.append(path([(min(up_x), users_bus), (max(up_x), users_bus)]))
    p.append(path([(tx, users_bus), (tx, uy + uh)], arrow=True))
    p.append(dot(tx, users_bus))

    # Foreign keys that reference heritage_sites: out of the left side, down to the sites bus.
    to_sites = [("submissions", "heritagePlaceId"), ("bookmarks", "siteId"), ("journal", "placeId"),
                ("narratives", "siteId"), ("usage", "siteId")]
    down_x = []
    for n, f in to_sites:
        y, lx = row_y(n, f), left(n) - (GAP - LANES[2])
        down_x.append(lx)
        p.append(path([(left(n), y), (lx, y), (lx, sites_bus)]))
        p.append(dot(lx, sites_bus))
    sx, sy, sw, sh = box("sites")
    tx = sx + sw / 2
    lane_b = right("narratives") + LANES[1]          # narratives -> historical_contents
    p.append(path([(min(down_x), sites_bus), (lane_b - 10, sites_bus)]))
    p.append(path([(lane_b + 10, sites_bus), (max(down_x), sites_bus)]))
    p.append(f'<path d="M {lane_b - 10} {sites_bus} A 10 10 0 0 1 {lane_b + 10} {sites_bus}" fill="none" stroke="{LINE}" stroke-width="2"/>')
    p.append(path([(tx, sites_bus), (tx, sy)], arrow=True))
    p.append(dot(tx, sites_bus))

    # ai_narratives.retrievedContentIds -> historical_contents
    cx, cy, cw, ch = box("contents")
    y = row_y("narratives", "retrievedContentIds")
    p.append(path([(right("narratives"), y), (lane_b, y), (lane_b, cy)], arrow=True))

    # historical_contents.siteId -> heritage_sites
    y = row_y("contents", "siteId")
    p.append(path([(cx, y), (sx + sw, y)], arrow=True))

    # contributor_notifications.submissionId -> community_submissions.id
    y1, y2 = row_y("notifications", "submissionId"), row_y("submissions", "id")
    lx = right("notifications") + LANES[1]
    p.append(path([(right("notifications"), y1), (lx, y1), (lx, y2), (left("submissions"), y2)], arrow=True))

    p += [table(n) for n in POS]
    p.append("</svg>")
    open(out, "w", encoding="utf-8").write("\n".join(p))
    print(f"{out}: {width}x{height_px}")


if __name__ == "__main__":
    main(sys.argv[1])
