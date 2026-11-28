"""HeritageBot - Database Design diagram: where each kind of data is stored
(Firebase Authentication, Cloud Firestore collections, Cloudinary, Gemini
embeddings, device storage). Rendered to SVG (then PNG via render.py).

Usage:  python tool/manuscript/diagrams/db_design.py OUT.svg
"""

import sys
from html import escape

FONT = "Arial, Helvetica, sans-serif"
GREEN, GREEN_DARK, GREEN_LIGHT = "#8BC48A", "#2E6B2D", "#EEF7EE"
BLUE, BLUE_LIGHT = "#2F5F8F", "#EAF1F8"
ORANGE, ORANGE_LIGHT = "#9A5B13", "#FBF1E4"
GREY, GREY_LIGHT = "#555555", "#F2F2F2"
LINE = "#222222"
W, H = 1800, 1050
XR = 1480  # left edge of the right-hand stores


def text(x, y, s, size=16, weight="400", fill="#111", anchor="middle", italic=False):
    st = ' font-style="italic"' if italic else ""
    return (f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="{FONT}" '
            f'font-size="{size}" font-weight="{weight}" fill="{fill}"{st}>{escape(s)}</text>')


def store(x, y, w, h, title, lines, stroke, fill, icon=""):
    """An external data store (rounded box with title and bullet lines)."""
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="{fill}" stroke="{stroke}" stroke-width="2.5"/>',
         text(x + w / 2, y + 34, f"{icon}{title}", 21, "700", stroke)]
    for i, line in enumerate(lines):
        s.append(text(x + 22, y + 68 + i * 25, line, 15.5, anchor="start", fill="#222"))
    return "\n".join(s)


def collection(x, y, w, name, desc, sub=False):
    """One Firestore collection card (cylinder-like header)."""
    h = 62
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="#FFFFFF" stroke="{GREEN_DARK}" stroke-width="2"/>',
         f'<rect x="{x}" y="{y}" width="8" height="{h}" fill="{GREEN}" stroke="{GREEN_DARK}" stroke-width="2"/>',
         text(x + 20, y + 25, name, 17, "700", "#102010", "start"),
         text(x + 20, y + 48, desc, 14, "400", "#444", "start", italic=True)]
    if sub:
        s.append(text(x + w - 10, y + 25, "subcollection", 12, "400", GREEN_DARK, "end", italic=True))
    return "\n".join(s)


def group(x, y, w, h, title):
    return "\n".join([
        f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{GREEN_LIGHT}" stroke="{GREEN}" stroke-width="2" stroke-dasharray="7 5"/>',
        text(x + 16, y + 26, title, 17, "700", GREEN_DARK, "start")])


def arrow(x1, y1, x2, y2, label="", lx=None, ly=None, both=False, anchor="middle"):
    s = [f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{LINE}" stroke-width="2.2" '
         f'marker-end="url(#arrow)"{" marker-start=" + chr(34) + "url(#arrowStart)" + chr(34) if both else ""}/>']
    if label:
        lx = (x1 + x2) / 2 if lx is None else lx
        ly = (y1 + y2) / 2 - 8 if ly is None else ly
        for i, part in enumerate(label.split("\n")):
            s.append(text(lx, ly + i * 18, part, 14.5, "400", "#333", anchor, italic=True))
    return "\n".join(s)


def main(out):
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         '<defs><marker id="arrow" markerWidth="12" markerHeight="12" refX="10" refY="6" orient="auto">'
         f'<path d="M0,0 L12,6 L0,12 z" fill="{LINE}"/></marker>'
         '<marker id="arrowStart" markerWidth="12" markerHeight="12" refX="2" refY="6" orient="auto">'
         f'<path d="M12,0 L0,6 L12,12 z" fill="{LINE}"/></marker></defs>',
         f'<rect width="{W}" height="{H}" fill="#FFFFFF"/>']

    # Mobile application (top)
    p.append(store(610, 30, 580, 92, "HeritageBot Mobile Application", [
        "Flutter app for tourists, community contributors and administrators"],
        GREY, GREY_LIGHT))

    # Cloud Firestore container
    fx, fy, fw, fh = 440, 200, 920, 760
    p.append(f'<rect x="{fx}" y="{fy}" width="{fw}" height="{fh}" rx="16" fill="#FFFFFF" stroke="{GREEN_DARK}" stroke-width="3"/>')
    p.append(text(fx + fw / 2, fy + 38, "Cloud Firestore (NoSQL document database)", 23, "700", GREEN_DARK))
    p.append(text(fx + fw / 2, fy + 62, "10 collections; document IDs act as primary keys", 15, "400", "#444", italic=True))

    gw = (fw - 60) / 2
    # User data group
    gx, gy = fx + 20, fy + 82
    p.append(group(gx, gy, gw, 340, "User Data"))
    p.append(collection(gx + 16, gy + 42, gw - 32, "users", "profile, role, preferred language, status"))
    p.append(collection(gx + 36, gy + 114, gw - 52, "bookmarks", "users/{uid}/bookmarks: saved sites", sub=True))
    p.append(collection(gx + 36, gy + 186, gw - 52, "journal_entries", "users/{uid}/journal_entries: memories", sub=True))
    p.append(collection(gx + 16, gy + 258, gw - 32, "contributor_notifications", "…/{uid}/items: review results"))

    # Heritage content group
    hx = fx + 40 + gw
    p.append(group(hx, gy, gw, 340, "Heritage Content (RAG Knowledge Base)"))
    p.append(collection(hx + 16, gy + 42, gw - 32, "heritage_sites", "name, coordinates, detection radius, media"))
    p.append(collection(hx + 16, gy + 114, gw - 32, "historical_contents", "verified sources + 768-value embedding"))
    p.append(text(hx + gw / 2, gy + 214, "Each historical record stores its own", 14.5, fill="#333", italic=True))
    p.append(text(hx + gw / 2, gy + 234, "vector embedding, used to retrieve", 14.5, fill="#333", italic=True))
    p.append(text(hx + gw / 2, gy + 254, "relevant sources for AI narratives.", 14.5, fill="#333", italic=True))

    # Community group
    cy = gy + 360
    p.append(group(gx, cy, gw, 160, "Community Contributions"))
    p.append(collection(gx + 16, cy + 42, gw - 32, "community_submissions", "stories, status, admin feedback, media URLs"))
    p.append(text(gx + gw / 2, cy + 132, "pending → approved / rejected by an administrator", 14, fill="#333", italic=True))

    # AI & administration group
    p.append(group(hx, cy, gw, 300, "AI Narratives and Administration"))
    p.append(collection(hx + 16, cy + 42, gw - 32, "ai_narratives", "generated narratives + cited sources"))
    p.append(collection(hx + 16, cy + 114, gw - 32, "usage_events", "site views, navigation, searches"))
    p.append(collection(hx + 16, cy + 186, gw - 32, "system_settings", "document 'general': languages, backup"))

    # External stores
    p.append(store(20, 250, 300, 230, "Firebase Authentication", [
        "user accounts (uid)", "email and password", "Google sign-in", "email verification"],
        ORANGE, ORANGE_LIGHT))
    p.append(store(XR, 250, 300, 230, "Cloudinary", [
        "photos and videos of", "community stories and", "heritage sites;", "Firestore keeps their URLs"],
        BLUE, BLUE_LIGHT))
    p.append(store(XR, 600, 300, 250, "Google Gemini API", [
        "gemini-embedding-001", "→ 768-value embeddings", "gemini-3.1-flash-lite", "→ grounded narratives",
        "results saved in Firestore"],
        BLUE, BLUE_LIGHT))
    p.append(store(20, 620, 300, 230, "Device Storage", [
        "journal photo / video files", "(paths kept in journal_entries)", "database backup JSON file", "(HeritageBotBackups folder)"],
        GREY, GREY_LIGHT))

    # Flows
    lx, rx = (320 + fx) / 2, (fx + fw + XR) / 2   # middle of the side gaps
    p.append(arrow(900, 122, 900, fy - 4, "read / write documents", 912, 170, both=True, anchor="start"))
    p.append(arrow(322, gy + 73, gx + 14, gy + 73, "uid =\ndocument ID", lx, gy + 32))
    p.append(arrow(XR - 2, 330, fx + fw + 2, 330, "media\nURLs", rx, 292))
    p.append(arrow(XR - 2, 700, fx + fw + 2, 700, "vectors,\nnarratives", rx, 662))
    p.append(arrow(322, 735, fx - 2, 735, "files,\nbackup", lx, 697, both=True))
    p.append(text(900, 1010, "Arrows show what the mobile application reads from and writes to each data store.",
                  15, "400", "#333", italic=True))
    p.append("</svg>")
    open(out, "w", encoding="utf-8").write("\n".join(p))
    print(f"{out}: {W}x{H}")


if __name__ == "__main__":
    main(sys.argv[1])
