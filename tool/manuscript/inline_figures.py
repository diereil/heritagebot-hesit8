"""HeritageBot manuscript - turn floating (anchored) figure images into
in-line pictures centred above their captions, like Figure 75, and drop
the empty spacer paragraphs that used to reserve room for them.
Never edits SOURCE in place.

Usage:
  python tool/manuscript/inline_figures.py SOURCE.docx OUTPUT.docx "Figure 73:" "Figure 74:" ...
"""

import pathlib
import re
import shutil
import sys
import zipfile

TEXT = re.compile(r"<w:t(?: [^>]*)?>([^<]*)</w:t>")


def main() -> None:
    src, out = map(pathlib.Path, sys.argv[1:3])
    captions = sys.argv[3:]
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")

    # Paragraph properties of Figure 75's (in-line) picture paragraph.
    i75 = xml.find("Figure 75:")
    d75 = xml.rfind("<wp:inline", 0, i75)
    p75 = xml[xml.rfind("<w:p ", 0, d75):d75]
    ppr = re.search(r"<w:pPr>.*?</w:pPr>", p75, re.S).group(0)

    for cap in captions:
        c = xml.find(cap)
        a = xml.rfind("<wp:anchor", 0, c)
        e = xml.find("</wp:anchor>", a) + len("</wp:anchor>")
        anchor = xml[a:e]
        ids = re.search(r'wp14:anchorId="[0-9A-F]+" wp14:editId="[0-9A-F]+"', anchor).group(0)
        parts = [re.search(p, anchor, re.S).group(0) for p in (
            r"<wp:extent [^>]*/>", r"<wp:effectExtent [^>]*/>", r"<wp:docPr .*?(?:/>|</wp:docPr>)",
            r"<wp:cNvGraphicFramePr(?:/>|>.*?</wp:cNvGraphicFramePr>)", r"<a:graphic .*?</a:graphic>")]
        inline = f'<wp:inline distT="0" distB="0" distL="0" distR="0" {ids}>' + "".join(parts) + "</wp:inline>"
        ps = xml.rfind("<w:p ", 0, a)
        pe = xml.find("</w:p>", e) + len("</w:p>")
        para = xml[ps:pe].replace(anchor, inline)
        para = re.sub(r"<w:pPr>.*?</w:pPr>", lambda _: ppr, para, count=1, flags=re.S)
        # caption paragraph start
        cs = xml.rfind("<w:p ", 0, c)
        between = xml[pe:cs]
        kept = [p for p in re.findall(r"<w:p[ >].*?</w:p>", between, re.S)
                if TEXT.search(p) and "".join(TEXT.findall(p)).strip() or "<w:drawing" in p or "<w:sectPr" in p]
        removed = len(re.findall(r"<w:p[ >]", between)) - len(kept)
        xml = xml[:ps] + para + "".join(kept) + xml[cs:]
        print(f"{cap} in-line; removed {removed} empty spacer paragraph(s)")

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = xml.encode("utf-8") if item.filename == "word/document.xml" else zin.read(item.filename)
            zout.writestr(item, data)
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
