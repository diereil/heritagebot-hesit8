"""HeritageBot - Entity Relationship Diagram (crow's foot) of the real Cloud
Firestore data model, rendered to SVG (then PNG via headless Chrome).

Fields come from lib/models/*.dart and the services that write them.
Usage:  python tool/manuscript/diagrams/erd.py OUT.svg
"""

import sys
from html import escape

ROW, HEAD, W = 27, 42, 370
# Text sizes (px); erd_landscape.py enlarges them for the printed page.
TITLE_F, SUB_F, SUB_H, KEY_F, FIELD_F, TYPE_F = 20, 13, 16, 15, 16, 13
KEY_COL = 38          # width of the PK/FK column
SHOW_TYPES = True     # data types are listed in full in the Data Dictionary
LABEL_F, LEGEND_F = 14, 15
FONT = "Arial, Helvetica, sans-serif"
GREEN, GREEN_DARK, LINE = "#8BC48A", "#2E6B2D", "#1F1F1F"

# name: (title, subtitle, [(key, field, type)])
ENTITIES = {
    "users": ("users", "Firebase Auth account profile", [
        ("PK", "uid", "string"), ("", "fullName", "string"), ("", "email", "string"),
        ("", "role", "string"), ("", "preferredLanguage", "string"),
        ("", "accountStatus", "string"), ("", "photoUrl", "string"),
        ("", "createdAtMillis", "number"), ("", "updatedAtMillis", "number")]),
    "notifications": ("contributor_notifications", "…/{uid}/items", [
        ("PK", "id", "string"), ("FK", "uid (parent)", "string"),
        ("FK", "submissionId", "string"), ("", "storyTitle", "string"),
        ("", "status", "string"), ("", "adminFeedback", "string"),
        ("", "isRead", "boolean"), ("", "readAtMillis", "number"),
        ("", "createdAtMillis", "number")]),
    "bookmarks": ("bookmarks", "users/{uid}/bookmarks", [
        ("PK", "siteId (doc id)", "string"), ("FK", "uid (parent)", "string"),
        ("", "siteName", "string"), ("", "location", "string"),
        ("", "isTesting", "boolean"), ("", "createdAtMillis", "number")]),
    "journal": ("journal_entries", "users/{uid}/journal_entries", [
        ("PK", "id", "string"), ("FK", "userId", "string"), ("FK", "placeId", "string"),
        ("", "placeName", "string"), ("", "letter", "string"),
        ("", "imagePaths", "array<string>"), ("", "videoPaths", "array<string>"),
        ("", "createdAt", "string"), ("", "createdAtMillis", "number")]),
    "submissions": ("community_submissions", "", [
        ("PK", "id", "string"), ("FK", "contributorId", "string"),
        ("", "contributorName", "string"), ("", "contributorEmail", "string"),
        ("FK", "heritagePlaceId", "string"), ("", "heritagePlaceName", "string"),
        ("", "title", "string"), ("", "story", "string"), ("", "status", "string"),
        ("", "adminFeedback", "string"), ("", "imageUrls", "array<string>"),
        ("", "videoUrls", "array<string>"), ("", "createdAtMillis", "number"),
        ("", "updatedAtMillis", "number")]),
    "narratives": ("ai_narratives", "", [
        ("PK", "id", "string"), ("FK", "userId", "string"), ("FK", "siteId", "string"),
        ("", "siteName", "string"), ("", "narrative", "string"),
        ("", "languageCode", "string"), ("", "modelName", "string"),
        ("", "retrievalMode", "string"), ("FK", "retrievedContentIds", "array<string>"),
        ("", "retrievedSourceTitles", "array<string>"), ("", "distanceMeters", "number"),
        ("", "reviewStatus", "string"), ("", "adminReviewNote", "string"),
        ("", "createdAtMillis", "number"), ("", "reviewedAtMillis", "number")]),
    "usage": ("usage_events", "", [
        ("PK", "id", "string"), ("FK", "userId", "string"), ("", "userEmail", "string"),
        ("", "eventType", "string"), ("FK", "siteId", "string"),
        ("", "siteName", "string"), ("", "siteLocation", "string"),
        ("", "isTesting", "boolean"), ("", "query", "string"),
        ("", "resolvedLocation", "string"), ("", "resultCount", "number"),
        ("", "createdAtMillis", "number")]),
    "sites": ("heritage_sites", "", [
        ("PK", "id", "string"), ("", "name", "string"), ("", "location", "string"),
        ("", "lat", "number"), ("", "lng", "number"), ("", "historicalFacts", "string"),
        ("", "videoTitle", "string"), ("", "videoAsset", "string"),
        ("", "wikipediaTitle", "string"), ("", "detectionRadiusMeters", "number"),
        ("", "imageUrls", "array<string>"), ("", "isTesting", "boolean"),
        ("", "isActive", "boolean"), ("", "createdAtMillis", "number"),
        ("", "updatedAtMillis", "number")]),
    "contents": ("historical_contents", "", [
        ("PK", "id", "string"), ("FK", "siteId", "string"), ("", "siteName", "string"),
        ("", "title", "string"), ("", "content", "string"), ("", "sourceTitle", "string"),
        ("", "sourceUrl", "string"), ("", "category", "string"),
        ("", "languageCode", "string"), ("", "sourceType", "string"),
        ("", "sourceRefId", "string"), ("", "isApproved", "boolean"),
        ("", "embedding", "array<number> (768)"), ("", "embeddingModel", "string"),
        ("", "createdAtMillis", "number"), ("", "updatedAtMillis", "number")]),
    "settings": ("system_settings", "single document: general", [
        ("PK", "general (doc id)", "string"), ("", "enabledLanguageCodes", "array<string>"),
        ("", "notificationsEnabled", "boolean"), ("", "updatedAtMillis", "number"),
        ("", "updatedByEmail", "string"), ("", "lastBackupAtMillis", "number"),
        ("", "lastBackupFileName", "string"), ("", "lastBackupRecordCount", "number"),
        ("", "lastBackupByEmail", "string")]),
}

# Column x positions and box tops.
XL, XC, XR = 40, 600, 1210
POS = {
    "users": (XL, 40), "notifications": (XL, 760),
    "bookmarks": (XC, 40), "journal": (XC, 300), "submissions": (XC, 640),
    "narratives": (XC, 1120), "usage": (XC, 1620),
    "sites": (XR, 40), "contents": (XR, 940), "settings": (XR, 1540),
}


def height(name):
    title, sub, rows = ENTITIES[name]
    return HEAD + (SUB_H if sub else 0) + len(rows) * ROW


def box(name):
    x, y = POS[name]
    return x, y, W, height(name)


def row_y(name, field):
    """Vertical centre of a field's row (for attaching a line)."""
    x, y, w, h = box(name)
    title, sub, rows = ENTITIES[name]
    top = y + HEAD + (SUB_H if sub else 0)
    for i, (_, f, _) in enumerate(rows):
        if f.startswith(field):
            return top + i * ROW + ROW / 2
    return y + h / 2


def draw_entity(name):
    x, y, w, h = box(name)
    title, sub, rows = ENTITIES[name]
    head = HEAD + (SUB_H if sub else 0)
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#FFFFFF" stroke="{GREEN_DARK}" stroke-width="2"/>',
         f'<rect x="{x}" y="{y}" width="{w}" height="{head}" fill="{GREEN}" stroke="{GREEN_DARK}" stroke-width="2"/>',
         f'<text x="{x + w / 2}" y="{y + HEAD * 0.66:.1f}" text-anchor="middle" font-family="{FONT}" font-size="{TITLE_F}" font-weight="700" fill="#102010">{escape(title)}</text>']
    if sub:
        s.append(f'<text x="{x + w / 2}" y="{y + HEAD + SUB_H * 0.35:.1f}" text-anchor="middle" font-family="{FONT}" font-size="{SUB_F}" font-style="italic" fill="#203520">{escape(sub)}</text>')
    top = y + head
    base = ROW * 0.70
    for i, (key, field, typ) in enumerate(rows):
        ry = top + i * ROW
        if i:
            s.append(f'<line x1="{x}" y1="{ry}" x2="{x + w}" y2="{ry}" stroke="#D3D3D3" stroke-width="1"/>')
        weight = "700" if key == "PK" else "400"
        s.append(f'<text x="{x + 10}" y="{ry + base:.1f}" font-family="{FONT}" font-size="{KEY_F}" font-weight="700" fill="{GREEN_DARK}">{key}</text>')
        s.append(f'<text x="{x + KEY_COL + 8}" y="{ry + base:.1f}" font-family="{FONT}" font-size="{FIELD_F}" font-weight="{weight}" fill="#111">{escape(field)}</text>')
        if SHOW_TYPES:
            s.append(f'<text x="{x + w - 10}" y="{ry + base:.1f}" text-anchor="end" font-family="{FONT}" font-size="{TYPE_F}" fill="#666">{escape(typ)}</text>')
    s.append(f'<line x1="{x + KEY_COL}" y1="{top}" x2="{x + KEY_COL}" y2="{y + h}" stroke="#D3D3D3" stroke-width="1"/>')
    return "\n".join(s)


def _ln(x1, y1, x2, y2):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{LINE}" stroke-width="2"/>'


def one(x, y, ux, uy):
    """'Exactly one' marker (two bars) at end (x, y); (ux, uy) points away
    from the box along the line."""
    px, py = -uy, ux  # perpendicular
    return "".join(_ln(x + ux * d - px * 9, y + uy * d - py * 9,
                       x + ux * d + px * 9, y + uy * d + py * 9) for d in (10, 16))


def many(x, y, ux, uy):
    """'Zero or many' marker (crow's foot + circle) at end (x, y)."""
    px, py = -uy, ux
    fx, fy = x + ux * 16, y + uy * 16
    s = "".join(_ln(fx, fy, x + px * o, y + py * o) for o in (-10, 0, 10))
    s += (f'<circle cx="{x + ux * 26}" cy="{y + uy * 26}" r="6" fill="#FFFFFF" '
          f'stroke="{LINE}" stroke-width="2"/>')
    return s


def label(x, y, text, anchor="middle"):
    w = len(text) * LABEL_F * 0.586 + 8
    left = {"middle": x - w / 2, "start": x - 4, "end": x - w + 4}[anchor]
    return (f'<rect x="{left}" y="{y - LABEL_F - 1}" width="{w}" height="{LABEL_F + 5}" fill="#FFFFFF"/>'
            f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="{FONT}" font-size="{LABEL_F}" '
            f'font-style="italic" fill="#333">{escape(text)}</text>')


def hline(x1, x2, y, hops=()):
    """Horizontal line from x1 to x2 with a small hop over each vertical x."""
    lo, hi = sorted((x1, x2))
    d = f"M {lo} {y}"
    for hx in sorted(h for h in hops if lo + 10 < h < hi - 10):
        d += f" L {hx - 7} {y} A 7 7 0 0 1 {hx + 7} {y}"
    d += f" L {hi} {y}"
    return f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="2"/>'


def bus(src, src_field, side, bus_x, targets):
    """One trunk from [src] (the 'one' side) with a branch to each target
    (the 'many' side): targets = [(entity, field, label)]."""
    x, y, w, h = box(src)
    sy = row_y(src, src_field)
    sx = x + w if side == "right" else x
    ys = [row_y(t, f) for t, f, _ in targets]
    s = [_ln(sx, sy, bus_x, sy), _ln(bus_x, min(ys + [sy]), bus_x, max(ys + [sy])),
         one(sx, sy, 1 if side == "right" else -1, 0)]
    for (t, f, text), ty in zip(targets, ys):
        tx, _, tw, _ = box(t)
        ex = tx if bus_x < tx else tx + tw
        u = -1 if bus_x < tx else 1
        s += [_ln(bus_x, ty, ex, ty), many(ex, ty, u, 0),
              label((bus_x + ex) / 2, ty - 8, text)]
        s.append(f'<circle cx="{bus_x}" cy="{ty}" r="3.5" fill="{LINE}"/>')
    return "\n".join(s)


def vlink(a, b, text, many_both=False):
    """Vertical link from the bottom of [a] (one) to the top of [b] (many)."""
    ax, ay, aw, ah = box(a)
    bx, by, bw, bh = box(b)
    x = ax + aw / 2
    s = [_ln(x, ay + ah, x, by), one(x, ay + ah, 0, 1), many(x, by, 0, -1),
         label(x + 14, (ay + ah + by) / 2 + 5, text, "start")]
    return "\n".join(s)


def elbow(a, a_field, b, b_field, lane_x, text, hops=(), many_a=False,
          label_at=None, label_anchor="middle"):
    """a -> b through a vertical lane at lane_x (both boxes on the same side
    of the lane), hopping over the given vertical trunks."""
    ax, ay, aw, ah = box(a)
    bx, by, bw, bh = box(b)
    y1, y2 = row_y(a, a_field), row_y(b, b_field)
    x1 = ax + aw if lane_x > ax + aw else ax
    x2 = bx + bw if lane_x > bx + bw else bx
    u1 = 1 if lane_x > x1 else -1
    u2 = 1 if lane_x > x2 else -1
    s = [hline(x1, lane_x, y1, hops), _ln(lane_x, y1, lane_x, y2), hline(lane_x, x2, y2, hops),
         (many if many_a else one)(x1, y1, u1, 0), many(x2, y2, u2, 0),
         label(*label_at, text, label_anchor) if label_at else
         label(lane_x + (8 if u2 < 0 else -8), (y1 + y2) / 2, text, "start" if u2 < 0 else "end")]
    return "\n".join(s)


def legend(x, y):
    s = [f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{LEGEND_F}" fill="#333">'
         f'<tspan font-weight="700">PK</tspan> primary key (document ID)'
         f'<tspan dx="{LEGEND_F * 2}" font-weight="700">FK</tspan> foreign key (ID of a document in another collection)</text>']
    k = LEGEND_F / 15
    lx = x + 700 * k
    s += [_ln(lx, y - 5, lx + 90, y - 5), one(lx, y - 5, 1, 0), many(lx + 90, y - 5, -1, 0),
          f'<text x="{lx + 104}" y="{y}" font-family="{FONT}" font-size="{LEGEND_F}" fill="#333">one to zero-or-many</text>']
    lx2 = lx + 104 + 186 * k
    s += [_ln(lx2, y - 5, lx2 + 90, y - 5), many(lx2, y - 5, 1, 0), many(lx2 + 90, y - 5, -1, 0),
          f'<text x="{lx2 + 104}" y="{y}" font-family="{FONT}" font-size="{LEGEND_F}" fill="#333">many to many</text>']
    return "\n".join(s)


def main(out):
    width = XR + W + 50
    height_px = max(POS[n][1] + height(n) for n in POS) + 80
    users_bus, sites_bus = XL + W + 70, XR - 40
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height_px}" viewBox="0 0 {width} {height_px}">',
             f'<rect width="{width}" height="{height_px}" fill="#FFFFFF"/>',
             bus("users", "uid", "right", users_bus, [
                 ("bookmarks", "uid (parent)", "saves"), ("journal", "userId", "writes"),
                 ("submissions", "contributorId", "submits"), ("narratives", "userId", "receives"),
                 ("usage", "userId", "generates")]),
             bus("sites", "id", "left", sites_bus, [
                 ("bookmarks", "siteId", "saved in"), ("journal", "placeId", "recalled in"),
                 ("submissions", "heritagePlaceId", "described in"),
                 ("narratives", "siteId", "narrated in"), ("usage", "siteId", "viewed in")]),
             vlink("users", "notifications", "is notified"),
             vlink("sites", "contents", "has sources"),
             elbow("submissions", "id", "notifications", "submissionId",
                   XL + W + 22, "triggers", hops=(users_bus,),
                   label_at=(XL + W + 14, row_y("notifications", "id") - 100), label_anchor="end"),
             elbow("contents", "id", "narratives", "retrievedContentIds",
                   XR - 18, "grounds", hops=(sites_bus,), many_a=True,
                   label_at=((XC + W + sites_bus) / 2 + 6, row_y("narratives", "retrievedContentIds") - 8))]
    parts += [draw_entity(n) for n in ENTITIES]
    parts.append(legend(XL, height_px - 30))
    parts.append("</svg>")
    open(out, "w", encoding="utf-8").write("\n".join(parts))
    print(f"{out}: {width}x{height_px}")


if __name__ == "__main__":
    main(sys.argv[1])
