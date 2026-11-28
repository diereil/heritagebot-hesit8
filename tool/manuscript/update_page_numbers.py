"""HeritageBot manuscript - final pass: write the real page numbers into the
typed Table of Contents, List of Tables and List of Figures.

PAGES.tsv comes from Word (index, physical page, printed page, text) for
every non-empty paragraph in document order. TOC entries are matched to body
headings in order; tables/figures to their "Table N" / "Figure N:" captions.
Front-matter (roman) entries are matched to their headings and written in
lower-case roman numerals. Never edits SOURCE in place.

Usage:
  python tool/manuscript/update_page_numbers.py SOURCE.docx OUTPUT.docx PAGES.tsv
"""

import html
import pathlib
import re
import shutil
import sys
import zipfile

T = re.compile(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)")
ALIASES = {"Related Literatures": "Review of Related Literature",
           "Data Gathering": "Gathering of Data", "APPENDICES": "APPENDIX A"}
norm = lambda s: re.sub(r"[^a-z0-9]", "", s.lower())


def roman(n):
    out = ""
    for v, s in ((1000, "m"), (900, "cm"), (500, "d"), (400, "cd"), (100, "c"), (90, "xc"), (50, "l"),
                 (40, "xl"), (10, "x"), (9, "ix"), (5, "v"), (4, "iv"), (1, "i")):
        while n >= v:
            out, n = out + s, n - v
    return out


def texts(p):
    return [html.unescape(m.group(2)) for m in T.finditer(p)]


def set_last_text(p, value):
    ms = list(T.finditer(p))
    m = ms[-1]
    return p[:m.start(2)] + html.escape(value, quote=False) + p[m.end(2):]


def main():
    src, out, tsv = map(pathlib.Path, sys.argv[1:4])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    rows = []
    for line in tsv.read_text(encoding="utf-8-sig").splitlines():
        i, phys, page, text = line.split("\t", 3)
        rows.append((int(i), int(page), text.strip()))
    body0 = next(k for k, r in enumerate(rows) if r[2] == "CHAPTER I")
    front, body = rows[:body0], rows[body0:]

    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    paras = list(re.finditer(r"<w:p[ >].*?</w:p>", xml, re.S))
    edits = {}   # paragraph start -> new paragraph xml
    report = []

    # ---------------- Table of Contents
    ptr = 0
    for m in paras:
        p = m.group(0)
        if not re.search(r'<w:pStyle w:val="TOC\d"', p):
            continue
        ts = texts(p)
        last = ts[-1].strip() if ts else ""
        has_num = bool(re.fullmatch(r"\d+|[ivxlcdm]+", last))
        title = "".join(ts[:-1] if has_num else ts).strip()
        if re.fullmatch(r"[ivxlcdm]+", last):            # front matter, roman page
            hit = [r for r in front if r[2] == title]
            if hit and title in ("TABLE OF CONTENTS", "LIST OF TABLES", "LIST OF FIGURES"):
                new = roman(hit[-1][1])
                if new != last:
                    edits[m.start()] = set_last_text(p, new)
                report.append(f"{title}: {last} -> {new}")
            continue
        chap = re.match(r"(CHAPTER [IVX]+):", title)
        key = chap.group(1) if chap else ALIASES.get(title, title)
        found = None
        for k in range(ptr, len(body)):
            t = body[k][2]
            if chap:
                ok = t == key
            else:
                ok = norm(t).startswith(norm(key)) and (len(t) <= len(key) + 3 or re.match(
                    r"^[^.:]{0,%d}[.:]" % (len(key) + 15), t) is not None)
            if ok:
                found = k
                break
        if found is None:
            report.append(f"TOC NOT FOUND: {title}")
            continue
        ptr = found + 1
        page = str(body[found][1])
        if has_num:
            new_p = set_last_text(p, page)
        else:   # entry without a page number yet: add one after the dot leader
            rpr = re.search(r"<w:rPr>.*?</w:rPr>", p, re.S)
            run = f"<w:r>{rpr.group(0) if rpr else ''}<w:t>{page}</w:t></w:r>"
            new_p = p[:-len("</w:p>")] + run + "</w:p>"
        if new_p != p:
            edits[m.start()] = new_p
        report.append(f"TOC {title}: {last if has_num else '-'} -> {page}")

    # ---------------- appendix lines of the TOC (list paragraphs with a dot leader, not TOC-styled)
    appendix = {}   # normalized appendix title -> page of its "APPENDIX X" heading
    for k, (_, page, t) in enumerate(body[:-1]):
        if re.fullmatch(r"APPENDIX [A-Z]", t):
            appendix[norm(body[k + 1][2].replace("[IMAGE]", ""))] = page
    toc_end = next(k for k, m in enumerate(paras) if "".join(texts(m.group(0))).strip() == "LIST OF TABLES"
                   and 'w:val="TOC' not in m.group(0))
    for m in paras[:toc_end]:
        p = m.group(0)
        if "<w:ptab" not in p or re.search(r'<w:pStyle w:val="TOC\d"', p):
            continue
        ts = texts(p)
        last = ts[-1].strip()
        has_num = last.isdigit()
        title = "".join(ts[:-1] if has_num else ts).strip()
        key = norm(title)
        page = next((pg for t, pg in appendix.items() if t == key or t.startswith(key) or key.startswith(t)), None)
        if page is None:
            report.append(f"APPENDIX TOC NOT FOUND: {title}")
            continue
        if has_num:
            new_p = set_last_text(p, str(page))
        else:
            rpr = re.search(r"<w:rPr>.*?</w:rPr>", p, re.S)
            new_p = p[:-len("</w:p>")] + f"<w:r>{rpr.group(0) if rpr else ''}<w:t>{page}</w:t></w:r></w:p>"
        if new_p != p:
            edits[m.start()] = new_p
        report.append(f"APPENDIX TOC {title}: {last if has_num else '-'} -> {page}")

    # ---------------- List of Tables / List of Figures
    def caption_pages(prefix):
        pages = {}
        for _, page, t in body:
            mm = re.match(prefix, t)
            if mm and int(mm.group(1)) not in pages:
                pages[int(mm.group(1))] = page
        return pages

    def do_list(header, stop_pred, pages, label):
        start = next(k for k, m in enumerate(paras) if "".join(texts(m.group(0))).replace(" ", "").startswith(header))
        cur, changed, missing = None, 0, set()
        for m in paras[start + 1:]:
            p = m.group(0)
            if stop_pred(p):
                break
            ts = texts(p)
            if not ts:
                continue
            first = re.fullmatch(r"\s*(\d+)\s*", ts[0])
            if first:
                cur = int(first.group(1))
            if cur is None or "<w:tab/>" not in p or len(ts) < 2:
                continue
            last = ts[-1].strip()
            open_slot = re.search(r"<w:r><w:tab/></w:r></w:p>$", p) is not None and first is not None
            if last and not last.isdigit() and not open_slot:
                continue          # first line of a wrapped entry: page is on the next line
            if cur not in pages:
                missing.add(cur)
                continue
            new = str(pages[cur])
            if open_slot and not last.isdigit():
                rpr = re.search(r"<w:rPr>.*?</w:rPr>", p, re.S)
                edits[m.start()] = p[:-len("</w:p>")] + f"<w:r>{rpr.group(0) if rpr else ''}<w:t>{new}</w:t></w:r></w:p>"
                changed += 1
            elif new != last:
                edits[m.start()] = set_last_text(edits.get(m.start(), p), new)
                changed += 1
        report.append(f"{label}: {changed} page numbers changed; no caption found for {sorted(missing)}")

    do_list("TableNo.", lambda p: "".join(texts(p)).replace(" ", "").startswith("FigureNo."),
            caption_pages(r"^Table (\d+)$"), "List of Tables")
    do_list("FigureNo.", lambda p: "<w:sectPr" in p, caption_pages(r"^Figure (\d+):"), "List of Figures")

    for start in sorted(edits, reverse=True):
        m = next(mm for mm in paras if mm.start() == start)
        xml = xml[:m.start()] + edits[start] + xml[m.end():]

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            zout.writestr(item, xml.encode("utf-8") if item.filename == "word/document.xml" else zin.read(item.filename))
    zin.close()
    shutil.move(tmp, out)
    print("\n".join(report))
    print(f"Wrote {out} ({len(edits)} paragraphs updated)")


if __name__ == "__main__":
    main()
