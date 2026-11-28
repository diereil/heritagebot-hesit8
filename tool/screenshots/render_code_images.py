"""HeritageBot - render the Appendix D/E "Test Result" figures.

Each image is drawn in a VS Code (Dark Modern) style from REAL data only:
  * top:    the actual test file, with its real line numbers
  * bottom: the actual terminal output of `flutter test --reporter expanded`
            for that file, recorded by run_tests_individually.py
Nothing is typed by hand; if a run is missing or failed, no image is made.

Usage (from the project root):
    python tool/screenshots/render_code_images.py               # all recorded runs
    python tool/screenshots/render_code_images.py CASE-001 INT-001
Output: <out>/TestResults/<Unit|Integration>/<CASE-xxx|INT-xxx>.png
"""

import argparse
import json
import pathlib
import re
import sys

from PIL import Image, ImageDraw, ImageFont
from pygments.lexers import DartLexer
from pygments.token import Comment, Keyword, Name, Number, String, Token

PROJECT = pathlib.Path(__file__).resolve().parents[2]
FONTS = pathlib.Path(r"C:\Windows\Fonts")

# --- VS Code "Dark Modern" palette -------------------------------------------
BG_EDITOR = "#1F1F1F"
BG_CHROME = "#181818"
BORDER = "#2B2B2B"
ACCENT = "#0078D4"
FG = "#CCCCCC"
FG_DIM = "#9D9D9D"
LINE_NO = "#6E7681"
C_KEYWORD = "#569CD6"
C_CONTROL = "#C586C0"
C_STRING = "#CE9178"
C_COMMENT = "#6A9955"
C_TYPE = "#4EC9B0"
C_FUNC = "#DCDCAA"
C_NUMBER = "#B5CEA8"
C_VAR = "#9CDCFE"
C_CODE = "#D4D4D4"

CONTROL = {"await", "async", "return", "if", "else", "for", "while", "try",
           "catch", "throw", "break", "continue", "switch", "case", "import",
           "export", "in"}

MIN_WIDTH = 1100
MAX_WIDTH = 1250
CODE_LINES = 20
TERM_LINES = 8
PAD = 14


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


MONO = font("consola.ttf", 14)
UI = font("segoeui.ttf", 13)
UI_BOLD = font("segoeuib.ttf", 13)
LINE_H = 18


def color_tokens(line: str) -> list[tuple[str, str]]:
    """Syntax-colour one Dart source line."""
    toks = list(DartLexer().get_tokens(line))
    out = []
    for i, (ttype, text) in enumerate(toks):
        text = text.rstrip("\n")
        if not text:
            continue
        nxt = next((t for _, t in toks[i + 1:] if t.strip()), "")
        if ttype in Comment:
            c = C_COMMENT
        elif ttype in String:
            c = C_STRING
        elif ttype in Number:
            c = C_NUMBER
        elif ttype in Keyword:
            c = C_CONTROL if text in CONTROL else C_KEYWORD
        elif ttype in Name:
            if text in CONTROL:
                c = C_CONTROL
            elif nxt.startswith("("):
                c = C_FUNC
            elif text[:1].isupper():
                c = C_TYPE
            else:
                c = C_VAR
        else:
            c = C_CODE
        out.append((text, c))
    return out


def code_window(lines: list[str], case_id: str) -> int:
    """Index of the first line to show (file may be longer than the window)."""
    if len(lines) <= CODE_LINES:
        return 0
    # Inside the test body, pick the 40-line stretch with the most real test
    # actions (typing, tapping, waiting for screens, assertions).
    action = re.compile(
        r"\b(expect|enterText|tap\w*|pumpUntil\w*|launch\w*|signIn\w*|seed\w*|"
        r"find\.|submit\w*|open\w*|scroll\w*|await)\b"
    )
    body_start = next((i for i, l in enumerate(lines)
                       if re.search(r"\b(testWidgets|test)\(", l)), 0)
    scores = [1 if action.search(l) and not l.strip().startswith("//") else 0
              for l in lines]
    best, best_score = body_start, -1
    for s in range(body_start, len(lines) - CODE_LINES + 1):
        score = sum(scores[s:s + CODE_LINES])
        if score > best_score:
            best, best_score = s, score
    return best


def terminal_lines(record: dict) -> list[str]:
    ansi = re.compile(r"\x1b\[[0-9;]*m")
    prompt = f"PS {record['cwd']}>"
    body = [ansi.sub("", l).rstrip() for l in record["output"].splitlines()]
    body = [l for l in body if l.strip()]
    # Long lines wrap onto the next row, as in a real terminal.
    cols = int((MAX_WIDTH - 40) // MONO.getlength("M"))
    wrap = lambda l: [l[i:i + cols] for i in range(0, len(l), cols)] or [""]
    lines = [w for l in body for w in wrap(l)] + [f"{prompt} "]
    command = wrap(f"{prompt} {record['command']}")
    if len(lines) + len(command) <= TERM_LINES:
        return command + lines
    keep = TERM_LINES - len(command) - 1
    hidden = len(lines) - keep
    return command + [f"   ... ({hidden} more output lines in the saved run log)"] + lines[-keep:]


def render(record: dict, out_path: pathlib.Path) -> None:
    src_path = PROJECT / record["file"]
    src = src_path.read_text(encoding="utf-8").splitlines()
    start = code_window(src, record["case_id"])
    shown = src[start:start + CODE_LINES]
    term = terminal_lines(record)

    tab_h, crumb_h, panel_tabs_h = 35, 24, 34
    code_h = len(shown) * LINE_H + PAD
    term_h = len(term) * LINE_H + PAD * 2
    height = tab_h + crumb_h + code_h + 1 + panel_tabs_h + term_h

    # Only as wide as the longest line needs, so text prints larger.
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    need = max([probe.textlength(l.expandtabs(2), font=MONO) + 90 for l in shown]
               + [probe.textlength(l, font=MONO) + 40 for l in term])
    width = int(min(max(need, MIN_WIDTH), MAX_WIDTH))

    img = Image.new("RGB", (width, height), BG_EDITOR)
    d = ImageDraw.Draw(img)

    # Tab bar
    d.rectangle([0, 0, width, tab_h], fill=BG_CHROME)
    name = src_path.name
    tab_w = d.textlength(name, font=UI) + 60
    d.rectangle([0, 0, tab_w, tab_h], fill=BG_EDITOR)
    d.line([0, 0, tab_w, 0], fill=ACCENT, width=2)
    d.ellipse([12, 12, 24, 24], fill="#40C4FF")          # Dart file icon
    d.text((32, 9), name, font=UI, fill="#FFFFFF")
    d.text((tab_w - 20, 8), "×", font=UI, fill=FG_DIM)
    d.line([0, tab_h, width, tab_h], fill=BORDER)

    # Breadcrumbs
    parts = pathlib.PurePosixPath(record["file"]).parts
    d.text((12, tab_h + 4), "  ›  ".join(parts), font=UI, fill=FG_DIM)

    # Code
    y = tab_h + crumb_h + 4
    gutter = 62
    for n, line in enumerate(shown, start=start + 1):
        no = str(n)
        d.text((gutter - 14 - d.textlength(no, font=MONO), y), no, font=MONO, fill=LINE_NO)
        x = gutter + 10
        for text, c in color_tokens(line.expandtabs(2)):
            d.text((x, y), text, font=MONO, fill=c)
            x += d.textlength(text, font=MONO)
        y += LINE_H

    # Panel
    y = tab_h + crumb_h + code_h
    d.line([0, y, width, y], fill=BORDER)
    d.rectangle([0, y + 1, width, height], fill=BG_CHROME)
    x = 14
    for label in ["PROBLEMS", "OUTPUT", "DEBUG CONSOLE", "TERMINAL", "PORTS"]:
        active = label == "TERMINAL"
        f = UI_BOLD if active else UI
        d.text((x, y + 9), label, font=f, fill="#FFFFFF" if active else FG_DIM)
        w = d.textlength(label, font=f)
        if active:
            d.line([x, y + panel_tabs_h - 4, x + w, y + panel_tabs_h - 4], fill=ACCENT, width=1)
        x += w + 26
    d.text((width - 120, y + 9), "powershell", font=UI, fill=FG_DIM)

    ty = y + panel_tabs_h + PAD
    for line in term:
        d.text((16, ty), line, font=MONO, fill=FG)
        ty += LINE_H

    out_path.parent.mkdir(parents=True, exist_ok=True)
    img.save(out_path, optimize=True)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--out", default=r"D:\UI-Screenshots")
    args = ap.parse_args()
    out = pathlib.Path(args.out)
    runs = sorted((out / "logs" / "test-runs").glob("*-*.json"))
    made, skipped = 0, []
    for p in runs:
        rec = json.loads(p.read_text(encoding="utf-8"))
        if args.ids and rec["case_id"] not in args.ids:
            continue
        if not rec["passed"]:
            skipped.append(rec["case_id"])
            continue
        folder = "Integration" if rec["case_id"].startswith("INT-") else "Unit"
        render(rec, out / "TestResults" / folder / f"{rec['case_id']}.png")
        made += 1
    print(f"Rendered {made} image(s)." + (f" Not rendered (run failed): {', '.join(skipped)}" if skipped else ""))
    sys.exit(0 if not skipped else 1)


if __name__ == "__main__":
    main()
