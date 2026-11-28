"""HeritageBot manuscript - give the unnumbered "Figure : <title>" caption
(Appendix B, Local Map of Cebu City) its number, shift every later figure
number by one (captions, references, List of Figures) and add its List of
Figures entry. Page numbers are refreshed afterwards with
update_page_numbers.py. Never edits SOURCE in place.

Usage:
  python tool/manuscript/number_unnumbered_figure.py SOURCE.docx OUTPUT.docx
"""

import html
import pathlib
import re
import shutil
import sys
import zipfile

T = re.compile(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)")
txt = lambda p: html.unescape("".join(m.group(2) for m in T.finditer(p))).strip()


def main():
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    paras = list(re.finditer(r"<w:p[ >].*?</w:p>", xml, re.S))

    # The unnumbered caption and the number it should get.
    cap = [m for m in paras if re.fullmatch(r"Figure\s*:\s*.+", txt(m.group(0)))]
    assert len(cap) == 1, f"expected one unnumbered caption, found {len(cap)}"
    cap = cap[0]
    title = re.sub(r"^Figure\s*:\s*", "", txt(cap.group(0)))
    before = [int(n) for n in re.findall(r"(?:^|\n)Figure (\d+):", "\n".join(txt(m.group(0)) for m in paras
                                                                       if m.start() < cap.start()))]
    new = max(before) + 1
    print(f"'{title}' becomes Figure {new}; later figures shift by +1")

    # Shift later figure numbers (from the caption on) in every run.
    def shift(s):
        return re.sub(r"\bFigures?\s+\d+(?:\s*(?:,|and|to|&|–|-)\s*\d+)*",
                      lambda m: re.sub(r"\d+", lambda n: str(int(n.group(0)) + 1) if int(n.group(0)) >= new
                                       else n.group(0), m.group(0)), s)
    head, tail = xml[:cap.start()], xml[cap.start():]
    tail = T.sub(lambda m: m.group(1) + html.escape(shift(html.unescape(m.group(2))), quote=False) + m.group(3), tail)
    # Number the caption: its "Figure " run becomes "Figure N".
    c_end = tail.find("</w:p>") + len("</w:p>")
    c = re.sub(r"(<w:t(?: [^>]*)?>)Figure\s*(</w:t>)", lambda m: f"{m.group(1)}Figure {new}{m.group(2)}", tail[:c_end], 1)
    assert txt(c).startswith(f"Figure {new}"), txt(c)
    xml = head + c + tail[c_end:]

    # List of Figures: renumber entries >= new, add the new entry after new-1.
    paras = list(re.finditer(r"<w:p[ >].*?</w:p>", xml, re.S))
    h = next(k for k, m in enumerate(paras) if txt(m.group(0)).replace(" ", "").startswith("FigureNo."))
    edits, tpl, prev = [], None, None
    for m in paras[h + 1:]:
        p = m.group(0)
        if "<w:sectPr" in p:
            break
        first = T.search(p)
        n = re.fullmatch(r"\s*(\d+)\s*", html.unescape(first.group(2))) if first else None
        if not n:
            continue
        n = int(n.group(1))
        if n == new - 1:
            prev = m
        if n >= new:
            if n == new:
                tpl = p
            p2 = p[:first.start(2)] + first.group(2).replace(str(n), str(n + 1), 1) + p[first.end(2):]
            edits.append((m.start(), m.end(), p2))
    assert prev is not None and tpl is not None
    it = iter([str(new), title])
    entry = T.sub(lambda m: m.group(1) + html.escape(next(it, ""), quote=False) + m.group(3), tpl)
    entry = re.sub(r'(w14:(?:paraId|textId))="[0-9A-F]{8}"', r'\1="1A2B3C4D"', entry, count=0)
    entry = entry.replace('w14:paraId="1A2B3C4D"', 'w14:paraId="1A2B3C4E"')
    for s, e, p2 in sorted(edits, reverse=True):
        xml = xml[:s] + p2 + xml[e:]
    xml = xml[:prev.end()] + entry + xml[prev.end():]
    print(f"List of Figures: renumbered {len(edits)} entries, added entry {new}")

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            zout.writestr(item, xml.encode("utf-8") if item.filename == "word/document.xml" else zin.read(item.filename))
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
