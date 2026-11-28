"""HeritageBot - put the Appendix D/E figures into the manuscript (.docx).

For every Test Case ID entry in Appendix D (Unit) and Appendix E (Integration):
  * "... Test Result" figure  -> replaced with <shots>/TestResults/<folder>/<ID>.png
  * "Insert application screenshot here" -> replaced with <shots>/<folder>/<ID>.png
Entries without a matching PNG are left exactly as they are.

The source .docx is never modified; the result is written to --output.

Usage:
    python tool/screenshots/insert_into_manuscript.py --output "D:\\preview.docx" CASE-001 INT-001
    python tool/screenshots/insert_into_manuscript.py --output "D:\\final.docx"          # all
"""

import argparse
import json
import pathlib
import random
import re
import shutil
import sys
import zipfile

from PIL import Image

EMU_PER_INCH = 914400
# One test case per page (like the WisEnergy reference), with the
# manuscript's own text formatting unchanged: 9.0 in usable height =
# details (1.5 spacing, ~2.5 in) + captions + code image + phone screenshot.
# Only the images are sized; the phone image is always the whole screen.
CODE_MAX_W = int(6.0 * EMU_PER_INCH)     # full text width (same as existing figures)
CODE_MAX_H = int(3.5 * EMU_PER_INCH)
APP_H = int(2.9 * EMU_PER_INCH)          # phone screenshot height (whole screen)
# Per-case space for both pictures (inches), measured in Word on each entry's
# page (--budgets). When the full-width code image plus the 2.9 in phone
# screenshot would not fit, both are scaled down in proportion.
DEFAULT_BUDGET_IN = 5.7


def picture_sizes(code_png: pathlib.Path, app_png: pathlib.Path,
                  budget: int) -> tuple[tuple[int, int], tuple[int, int]]:
    """(code cx, cy), (app cx, cy) in EMU fitting [budget] together."""
    code = fit(code_png, CODE_MAX_W, CODE_MAX_H) if code_png.exists() else (0, 0)
    app_h = APP_H if app_png.exists() else 0
    total = code[1] + app_h
    f = min(1.0, budget / total) if total else 1.0
    code = (int(code[0] * f), int(code[1] * f))
    app = fit(app_png, CODE_MAX_W, int(app_h * f)) if app_png.exists() else (0, 0)
    return code, app
PLACEHOLDER = "Insert application screenshot here"

PARA = re.compile(r"<w:p[ >].*?</w:p>", re.S)
TEXT = re.compile(r"<w:t[^>]*>([^<]*)</w:t>")


def para_text(p: str) -> str:
    return "".join(TEXT.findall(p))


def fit(png: pathlib.Path, max_w: int, max_h: int) -> tuple[int, int]:
    w, h = Image.open(png).size
    scale = min(max_w / w, max_h / h)
    return int(w * scale), int(h * scale)


def new_hex_id(used: set) -> str:
    while True:
        v = f"{random.randint(0x10000000, 0x7FFFFFFF):08X}"
        if v not in used:
            used.add(v)
            return v


def set_extent(drawing_para: str, cx: int, cy: int) -> str:
    p = re.sub(r'<wp:extent cx="\d+" cy="\d+"/>', f'<wp:extent cx="{cx}" cy="{cy}"/>', drawing_para)
    return re.sub(r'<a:ext cx="\d+" cy="\d+"/>', f'<a:ext cx="{cx}" cy="{cy}"/>', p)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*", help="limit to these Test Case IDs")
    ap.add_argument("--source", default=r"D:\HeritageBot Manuscript - updated cases.docx")
    ap.add_argument("--output", required=True)
    ap.add_argument("--shots", default=r"D:\UI-Screenshots")
    ap.add_argument("--budgets", default=r"D:\UI-Screenshots\logs\page_budgets.json")
    args = ap.parse_args()

    src, out, shots = pathlib.Path(args.source), pathlib.Path(args.output), pathlib.Path(args.shots)
    budgets_path = pathlib.Path(args.budgets)
    budgets = json.loads(budgets_path.read_text(encoding="utf-8")) if budgets_path.exists() else {}
    if out.resolve() == src.resolve():
        sys.exit("--output must be a different file from --source.")

    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    rels = zin.read("word/_rels/document.xml.rels").decode("utf-8")
    rel_targets = dict(re.findall(r'Id="([^"]+)"[^>]*Target="([^"]+)"', rels))
    used_rids = set(rel_targets)
    used_hex = set(re.findall(r'(?:paraId|textId|anchorId|editId)="([0-9A-F]{8})"', xml))
    next_docpr = max(map(int, re.findall(r'<wp:docPr id="(\d+)"', xml)), default=1000) + 1

    appendix_start = xml.find(">APPENDIX D<")
    if appendix_start < 0:
        sys.exit("APPENDIX D not found in the manuscript.")

    paras = [(m.start(), m.end(), m.group(0)) for m in PARA.finditer(xml)]
    replacements: dict[int, str] = {}       # paragraph start -> new xml
    span_replacements: dict[int, tuple[int, str]] = {}  # start -> (end, new xml)
    new_media: dict[str, bytes] = {}         # zip path -> bytes
    new_rels: list[str] = []
    done, missing = [], []

    for i, (start, _, p) in enumerate(paras):
        if start < appendix_start:
            continue
        m = re.match(r"Test Case ID:\s*((?:CASE|INT)-\d{3})", para_text(p).strip())
        if not m:
            continue
        case_id = m.group(1)
        if args.ids and case_id not in args.ids:
            continue
        folder = "Integration" if case_id.startswith("INT-") else "Unit"
        code_png = shots / "TestResults" / folder / f"{case_id}.png"
        app_png = shots / folder / f"{case_id}.png"

        # Locate this entry's figures (before the next Test Case ID).
        img_i = place_i = None
        for j in range(i + 1, min(i + 20, len(paras))):
            t = para_text(paras[j][2]).strip()
            if t.startswith("Test Case ID:"):
                break
            if img_i is None and "<w:drawing" in paras[j][2]:
                img_i = j
            if place_i is None and t == PLACEHOLDER:
                place_i = j

        template = paras[img_i][2] if img_i is not None else None
        changed = []

        budget = int(budgets.get(case_id, DEFAULT_BUDGET_IN) * EMU_PER_INCH)
        code_size, app_size = picture_sizes(code_png, app_png, budget)

        if template and code_png.exists():
            rid = re.search(r'r:embed="([^"]+)"', template).group(1)
            new_media["word/" + rel_targets[rid]] = code_png.read_bytes()
            cx, cy = code_size
            replacements[paras[img_i][0]] = set_extent(template, cx, cy)
            changed.append("code")

        if template and place_i is not None and app_png.exists():
            n = len(used_rids) + 1
            while f"rIdHB{n}" in used_rids:
                n += 1
            rid = f"rIdHB{n}"
            used_rids.add(rid)
            target = f"media/hb_app_{case_id}.png"
            new_media["word/" + target] = app_png.read_bytes()
            new_rels.append(
                f'<Relationship Id="{rid}" '
                f'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
                f'Target="{target}"/>'
            )
            cx, cy = app_size
            p = set_extent(template, cx, cy)
            p = re.sub(r'r:embed="[^"]+"', f'r:embed="{rid}"', p)
            p = re.sub(r'<wp:docPr id="\d+" name="[^"]*"',
                       f'<wp:docPr id="{next_docpr}" name="Picture {next_docpr}"', p)
            p = re.sub(r'<pic:cNvPr id="\d+" name="[^"]*"',
                       f'<pic:cNvPr id="{next_docpr}" name="{case_id}.png"', p)
            next_docpr += 1
            for attr in ("w14:paraId", "w14:textId", "wp14:anchorId", "wp14:editId"):
                p = re.sub(f'{attr}="[0-9A-F]{{8}}"', f'{attr}="{new_hex_id(used_hex)}"', p)
            # The placeholder sits in a bordered one-cell "frame" table whose
            # row height is fixed (2.6 in), which would cut the screenshot.
            # Replace that whole table with the picture paragraph, so the
            # screenshot is placed directly on the page.
            p_start, p_end = paras[place_i][0], paras[place_i][1]
            tbl_start = max(xml.rfind("<w:tbl>", 0, p_start), xml.rfind("<w:tbl ", 0, p_start))
            if tbl_start > xml.rfind("</w:tbl>", 0, p_start):
                tbl_end = xml.find("</w:tbl>", p_end) + len("</w:tbl>")
                span_replacements[tbl_start] = (tbl_end, p)
            else:
                replacements[p_start] = p
            changed.append("app")

        (done if changed else missing).append(f"{case_id}({'+'.join(changed)})" if changed else case_id)

    # Rebuild document.xml: paragraph replacements plus whole-table spans.
    edits = [(s, e, replacements[s]) for s, e, _ in paras if s in replacements]
    edits += [(s, e, x) for s, (e, x) in span_replacements.items()]
    edits.sort()
    pieces, pos = [], 0
    for start, end, new in edits:
        if start < pos:
            continue  # inside a span already replaced
        pieces.append(xml[pos:start])
        pieces.append(new)
        pos = end
    pieces.append(xml[pos:])
    new_xml = "".join(pieces)
    new_rels_xml = rels.replace("</Relationships>", "".join(new_rels) + "</Relationships>")

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == "word/document.xml":
                zout.writestr(item, new_xml.encode("utf-8"))
            elif item.filename == "word/_rels/document.xml.rels":
                zout.writestr(item, new_rels_xml.encode("utf-8"))
            elif item.filename in new_media:
                zout.writestr(item, new_media.pop(item.filename))
            else:
                zout.writestr(item, zin.read(item.filename))
        for name, data in new_media.items():
            zout.writestr(name, data)
    zin.close()
    shutil.move(tmp, out)

    print(f"Wrote {out}")
    print(f"Updated {len(done)} entries: {', '.join(done)}")
    if missing:
        print(f"No images yet for {len(missing)} entries (left unchanged).")


if __name__ == "__main__":
    main()
