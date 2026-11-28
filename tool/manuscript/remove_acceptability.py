"""HeritageBot manuscript - remove "Level of Acceptability of the Proposed
System" (Tables 27-28) and "Findings of the Study" from Chapter IV, with
their Table of Contents and List of Tables entries. Page numbers are
refreshed afterwards with update_page_numbers.py. Never edits SOURCE in place.

Usage:
  python tool/manuscript/remove_acceptability.py SOURCE.docx OUTPUT.docx
"""

import html
import pathlib
import re
import shutil
import sys
import zipfile

T = re.compile(r"<w:t(?: [^>]*)?>([^<]*)</w:t>")
txt = lambda s: html.unescape("".join(T.findall(s))).strip()


def top_level(xml, b):
    els, end = [], -1
    for m in re.finditer(r"<w:(p|tbl)[ >].*?</w:\1>", xml[b:], re.S):
        if m.start() < end:
            continue
        els.append((b + m.start(), b + m.end(), m.group(1), m.group(0)))
        end = m.end()
    return els


def main():
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    b = xml.find("<w:body>")
    els = top_level(xml, b)

    # Body: from the section heading up to (not including) CONCLUSION.
    i0 = next(i for i, e in enumerate(els) if e[2] == "p" and txt(e[3]) == "Level of Acceptability of the Proposed System"
              and 'w:val="TOC' not in e[3])
    i1 = next(i for i, e in enumerate(els) if i > i0 and e[2] == "p" and txt(e[3]) == "CONCLUSION")
    assert any(txt(e[3]) == "Findings of the Study" for e in els[i0:i1])
    assert "pageBreakBefore" in els[i1][3], "CONCLUSION must start its own page"
    removed = [txt(e[3])[:60] for e in els[i0:i1] if txt(e[3])]
    cut = [(els[i0][0], els[i1 - 1][1])]

    # Table of Contents entry.
    paras = list(re.finditer(r"<w:p[ >].*?</w:p>", xml, re.S))
    toc = [m for m in paras if 'w:val="TOC' in m.group(0) and txt(m.group(0)).startswith("Level of Acceptability")]
    assert len(toc) == 1
    cut.append((toc[0].start(), toc[0].end()))

    # List of Tables entries 27 and 28 (including wrapped second lines).
    head = next(k for k, m in enumerate(paras) if txt(m.group(0)).replace(" ", "").startswith("TableNo."))
    cutting = False
    for m in paras[head + 1:]:
        t = txt(m.group(0))
        if not t or t.replace(" ", "").startswith("FigureNo.") or t == "LIST OF FIGURES":
            break                       # end of the list
        runs = T.findall(m.group(0))
        first = re.match(r"(\d+)\b", runs[0].strip()) if runs else None
        if first:
            cutting = int(first.group(1)) in (27, 28)
        if cutting:                     # entry line, or its wrapped second line
            cut.append((m.start(), m.end()))

    for s, e in sorted(cut, reverse=True):
        xml = xml[:s] + xml[e:]
    print("removed from Chapter IV:", *removed, sep="\n  ")
    print(f"removed TOC entry and {len(cut) - 2} List of Tables paragraph(s)")

    left = [m.group(0) for m in re.finditer(r"Tables? 2[78]\b|Level of Acceptability|Findings of the Study", txt(xml))]
    print("remaining mentions:", left)

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            zout.writestr(item, xml.encode("utf-8") if item.filename == "word/document.xml" else zin.read(item.filename))
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
