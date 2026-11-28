"""HeritageBot - Technology Stack Diagram (Fig. 76) in the manuscript's
two-panel Backend / Frontend style, listing what the app really uses.

Usage:  python tool/manuscript/diagrams/tech_stack.py OUT.svg
"""

import sys
from html import escape

import network_diagrams as nd

FONT = "Arial, Helvetica, sans-serif"
W, H = 1600, 1200
BLUE, BLUE_BG, BLUE_SOFT = "#1F5FC7", "#F3F7FE", "#E3ECFB"
GREEN, GREEN_BG, GREEN_SOFT = "#2E8B3E", "#F4FAF4", "#E2F2E4"


def t(x, y, s, size, weight="400", fill="#1A1A1A", anchor="start"):
    return (f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" font-family="{FONT}" font-size="{size}" '
            f'font-weight="{weight}" fill="{fill}">{escape(s)}</text>')


# ---- small glyphs (drawn in a box centred on cx, cy) ---------------------
def g_letter(ch, color):
    return lambda cx, cy, s: t(cx, cy + s * 0.2, ch, s * 0.62, "700", color, "middle")


def g_scaled(icon, k=0.78):
    """Reuse a network icon, scaled down and drawn in the panel colour."""
    def draw(cx, cy, s):
        return icon(cx, cy, s * k)
    return draw


def g_dots(color):
    def draw(cx, cy, s):
        out = []
        for i in range(3):
            for j in range(3):
                out.append(f'<circle cx="{cx + (i - 1) * s * 0.22:.1f}" cy="{cy + (j - 1) * s * 0.22:.1f}" r="{s * 0.06:.1f}" fill="{color}"/>')
        return "\n".join(out)
    return draw


def g_search(color):
    def draw(cx, cy, s):
        return "\n".join([
            f'<rect x="{cx - s * 0.3:.1f}" y="{cy - s * 0.34:.1f}" width="{s * 0.42:.1f}" height="{s * 0.56:.1f}" rx="4" fill="#FFF" stroke="{color}" stroke-width="4"/>',
            *[f'<line x1="{cx - s * 0.22:.1f}" y1="{cy - s * (0.2 - k * 0.12):.1f}" x2="{cx + s * 0.04:.1f}" y2="{cy - s * (0.2 - k * 0.12):.1f}" stroke="{color}" stroke-width="3"/>' for k in range(3)],
            f'<circle cx="{cx + s * 0.12:.1f}" cy="{cy + s * 0.1:.1f}" r="{s * 0.15:.1f}" fill="#FFF" stroke="{color}" stroke-width="5"/>',
            f'<line x1="{cx + s * 0.23:.1f}" y1="{cy + s * 0.21:.1f}" x2="{cx + s * 0.36:.1f}" y2="{cy + s * 0.34:.1f}" stroke="{color}" stroke-width="6" stroke-linecap="round"/>'])
    return draw


def g_layers(color):
    def draw(cx, cy, s):
        return "\n".join(
            f'<path d="M {cx - s * 0.32:.1f} {cy + o:.1f} L {cx:.1f} {cy - s * 0.16 + o:.1f} L {cx + s * 0.32:.1f} {cy + o:.1f} '
            f'L {cx:.1f} {cy + s * 0.16 + o:.1f} Z" fill="{fill}" stroke="{color}" stroke-width="3.5" stroke-linejoin="round"/>'
            for o, fill in ((s * 0.16, "#FFF"), (0, "#FFF"), (-s * 0.16, color)))
    return draw


def g_code(color):
    return lambda cx, cy, s: t(cx, cy + s * 0.14, "</>", s * 0.42, "700", color, "middle")


def g_grid(color):
    def draw(cx, cy, s):
        a = s * 0.3
        return "\n".join([
            f'<rect x="{cx - a:.1f}" y="{cy - a:.1f}" width="{2 * a:.1f}" height="{2 * a:.1f}" rx="6" fill="#FFF" stroke="{color}" stroke-width="4"/>',
            f'<rect x="{cx - a:.1f}" y="{cy - a:.1f}" width="{2 * a:.1f}" height="{a * 0.5:.1f}" rx="6" fill="{color}"/>',
            f'<rect x="{cx - a * 0.75:.1f}" y="{cy - a * 0.2:.1f}" width="{a * 0.6:.1f}" height="{a * 0.9:.1f}" fill="{color}" opacity="0.55"/>',
            *[f'<line x1="{cx:.1f}" y1="{cy - a * 0.1 + k * a * 0.35:.1f}" x2="{cx + a * 0.75:.1f}" y2="{cy - a * 0.1 + k * a * 0.35:.1f}" stroke="{color}" stroke-width="3"/>' for k in range(3)]])
    return draw


def g_android(color):
    def draw(cx, cy, s):
        r = s * 0.26
        return "\n".join([
            f'<path d="M {cx - r:.1f} {cy - s * 0.02:.1f} A {r:.1f} {r:.1f} 0 0 1 {cx + r:.1f} {cy - s * 0.02:.1f} Z" fill="{color}"/>',
            f'<rect x="{cx - r:.1f}" y="{cy + s * 0.02:.1f}" width="{2 * r:.1f}" height="{s * 0.28:.1f}" rx="5" fill="{color}"/>',
            f'<circle cx="{cx - r * 0.45:.1f}" cy="{cy - s * 0.1:.1f}" r="{s * 0.03:.1f}" fill="#FFF"/>',
            f'<circle cx="{cx + r * 0.45:.1f}" cy="{cy - s * 0.1:.1f}" r="{s * 0.03:.1f}" fill="#FFF"/>',
            f'<line x1="{cx - r * 0.55:.1f}" y1="{cy - r * 0.95:.1f}" x2="{cx - r * 0.8:.1f}" y2="{cy - r * 1.3:.1f}" stroke="{color}" stroke-width="3.5" stroke-linecap="round"/>',
            f'<line x1="{cx + r * 0.55:.1f}" y1="{cy - r * 0.95:.1f}" x2="{cx + r * 0.8:.1f}" y2="{cy - r * 1.3:.1f}" stroke="{color}" stroke-width="3.5" stroke-linecap="round"/>',
            f'<rect x="{cx - r * 1.45:.1f}" y="{cy + s * 0.02:.1f}" width="{s * 0.08:.1f}" height="{s * 0.22:.1f}" rx="4" fill="{color}"/>',
            f'<rect x="{cx + r * 1.45 - s * 0.08:.1f}" y="{cy + s * 0.02:.1f}" width="{s * 0.08:.1f}" height="{s * 0.22:.1f}" rx="4" fill="{color}"/>'])
    return draw


def g_pin(color):
    def draw(cx, cy, s):
        r = s * 0.2
        return "\n".join([
            f'<path d="M {cx:.1f} {cy + s * 0.34:.1f} L {cx - r * 0.92:.1f} {cy - s * 0.02:.1f} A {r:.1f} {r:.1f} 0 1 1 {cx + r * 0.92:.1f} {cy - s * 0.02:.1f} Z" fill="{color}"/>',
            f'<circle cx="{cx:.1f}" cy="{cy - s * 0.1:.1f}" r="{r * 0.42:.1f}" fill="#FFF"/>'])
    return draw


def g_speaker(color):
    def draw(cx, cy, s):
        x = cx - s * 0.28
        return "\n".join([
            f'<path d="M {x:.1f} {cy - s * 0.1:.1f} L {x + s * 0.12:.1f} {cy - s * 0.1:.1f} L {x + s * 0.3:.1f} {cy - s * 0.26:.1f} '
            f'L {x + s * 0.3:.1f} {cy + s * 0.26:.1f} L {x + s * 0.12:.1f} {cy + s * 0.1:.1f} L {x:.1f} {cy + s * 0.1:.1f} Z" fill="{color}"/>',
            *[f'<path d="M {cx + s * (0.1 + k * 0.1):.1f} {cy - s * (0.12 + k * 0.08):.1f} Q {cx + s * (0.2 + k * 0.12):.1f} {cy:.1f} '
              f'{cx + s * (0.1 + k * 0.1):.1f} {cy + s * (0.12 + k * 0.08):.1f}" fill="none" stroke="{color}" stroke-width="4" stroke-linecap="round"/>'
              for k in range(2)]])
    return draw


def g_play(color):
    def draw(cx, cy, s):
        return "\n".join([
            f'<rect x="{cx - s * 0.32:.1f}" y="{cy - s * 0.24:.1f}" width="{s * 0.64:.1f}" height="{s * 0.48:.1f}" rx="8" fill="{color}"/>',
            f'<path d="M {cx - s * 0.08:.1f} {cy - s * 0.12:.1f} L {cx + s * 0.13:.1f} {cy:.1f} L {cx - s * 0.08:.1f} {cy + s * 0.12:.1f} Z" fill="#FFF"/>'])
    return draw


def g_pdf(color):
    def draw(cx, cy, s):
        x, y, w, h = cx - s * 0.24, cy - s * 0.32, s * 0.48, s * 0.64
        return "\n".join([
            f'<path d="M {x:.1f} {y:.1f} L {x + w * 0.7:.1f} {y:.1f} L {x + w:.1f} {y + w * 0.3:.1f} L {x + w:.1f} {y + h:.1f} L {x:.1f} {y + h:.1f} Z" '
            f'fill="#FFF" stroke="{color}" stroke-width="4" stroke-linejoin="round"/>',
            f'<rect x="{x - s * 0.06:.1f}" y="{cy - s * 0.02:.1f}" width="{w * 0.85:.1f}" height="{s * 0.2:.1f}" rx="3" fill="{color}"/>',
            t(x - s * 0.06 + w * 0.425, cy + s * 0.135, "PDF", s * 0.15, "700", "#FFF", "middle")])
    return draw


BACKEND = [
    (g_scaled(nd.shield), "Firebase Authentication", "email/password sign-in and email verification"),
    (g_letter("G", "#4285F4"), "Google Sign-In", "sign in with a Google (Gmail) account"),
    (g_scaled(nd.database, 0.72), "Cloud Firestore", "NoSQL database; also stores vector embeddings"),
    (g_scaled(nd.media_cloud, 0.8), "Cloudinary", "storage for photos and videos"),
    (g_scaled(nd.chip, 0.72), "Gemini API", "gemini-3.1-flash-lite: narratives, translation, fact check"),
    (g_dots(BLUE), "Gemini Embeddings", "gemini-embedding-001: 768-value vectors"),
    (g_search(BLUE), "Retrieval-Augmented Generation (RAG)", "retrieves verified sources for each narrative"),
    (g_scaled(nd.map_icon, 0.78), "Map and Reference Services", "OpenStreetMap, Valhalla, Overpass, Nominatim, Wikipedia"),
]
FRONTEND = [
    (g_layers(GREEN), "Flutter", "cross-platform UI framework"),
    (g_code(GREEN), "Dart", "programming language"),
    (g_grid(GREEN), "Material Design", "UI components and layout"),
    (g_android(GREEN), "Android Mobile Application", "Android 7.0 (API 24) or later"),
    (g_pin(GREEN), "flutter_map and Geolocator", "interactive map and live GPS location"),
    (g_speaker(GREEN), "flutter_tts", "audio narration (text-to-speech)"),
    (g_play(GREEN), "video_player and image_picker", "heritage videos, photos and uploads"),
    (g_pdf(GREEN), "pdf and printing", "administrator PDF reports"),
]


def panel(x, title, items, color, bg, soft, icon_glyph):
    pw, top, bottom = 730, 120, 1165
    p = [f'<rect x="{x}" y="{top}" width="{pw}" height="{bottom - top}" rx="26" fill="{bg}" stroke="{color}" stroke-width="3" opacity="1"/>',
         f'<rect x="{x + pw / 2 - 190}" y="{top - 62}" width="380" height="96" rx="12" fill="{color}"/>',
         icon_glyph(x + pw / 2 - 118, top - 14),
         t(x + pw / 2 + 25, top + 2, title, 40, "700", "#FFFFFF", "middle"),
         f'<circle cx="{x + pw / 2 - 214}" cy="{top}" r="7" fill="{color}"/>',
         f'<circle cx="{x + pw / 2 + 214}" cy="{top}" r="7" fill="{color}"/>']
    y0, step = top + 72, 120
    p.append(f'<line x1="{x + 46}" y1="{y0 + 48}" x2="{x + 46}" y2="{y0 + 48 + step * (len(items) - 1)}" stroke="{color}" stroke-width="3" stroke-dasharray="6 6"/>')
    for i, (glyph, name, detail) in enumerate(items):
        y = y0 + i * step
        p += [f'<rect x="{x + 90}" y="{y}" width="{pw - 120}" height="96" rx="14" fill="#FFFFFF" stroke="{soft}" stroke-width="3"/>',
              f'<rect x="{x + 104}" y="{y + 10}" width="76" height="76" rx="12" fill="{soft}"/>',
              glyph(x + 142, y + 48, 76),
              f'<circle cx="{x + 46}" cy="{y + 48}" r="22" fill="{color}"/>',
              t(x + 46, y + 56, str(i + 1), 22, "700", "#FFFFFF", "middle"),
              t(x + 200, y + 44, name, 25, "700"),
              t(x + 200, y + 74, detail, 18, "400", "#555555")]
    return p


def gear(cx, cy):
    return (f'<circle cx="{cx}" cy="{cy}" r="17" fill="none" stroke="#FFF" stroke-width="7" stroke-dasharray="7 4.4"/>'
            f'<circle cx="{cx}" cy="{cy}" r="7" fill="#FFF"/>')


def device(cx, cy):
    return (f'<rect x="{cx - 20}" y="{cy - 20}" width="26" height="40" rx="4" fill="none" stroke="#FFF" stroke-width="4"/>'
            f'<rect x="{cx + 2}" y="{cy - 8}" width="20" height="28" rx="4" fill="{GREEN}" stroke="#FFF" stroke-width="4"/>')


def main(out):
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         nd.defs(), f'<rect width="{W}" height="{H}" fill="#FFFFFF"/>']
    p += panel(40, "Backend", BACKEND, BLUE, BLUE_BG, BLUE_SOFT, gear)
    p += panel(830, "Frontend", FRONTEND, GREEN, GREEN_BG, GREEN_SOFT, device)
    p.append("</svg>")
    # network icons are black; recolour them for the panels
    svg = "\n".join(p)
    open(out, "w", encoding="utf-8").write(svg)
    print(f"{out}: {W}x{H}")


if __name__ == "__main__":
    main(sys.argv[1])
