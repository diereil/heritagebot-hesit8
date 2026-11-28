"""HeritageBot manuscript - replace text inside existing paragraphs of a .docx,
keeping each run's formatting. Never edits the source file in place.

Edits are given as a JSON list of {"find": "...", "replace": "..."} pairs;
each "find" must occur exactly once in the document text of ONE run (w:t).

Usage:
    python tool/manuscript/docx_text_edit.py SOURCE.docx OUTPUT.docx edits.json
"""

import html
import json
import pathlib
import re
import shutil
import sys
import zipfile

T = re.compile(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)")


def main() -> None:
    src, out, edits_file = map(pathlib.Path, sys.argv[1:4])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    edits = json.loads(edits_file.read_text(encoding="utf-8"))

    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")

    for e in edits:
        find, repl = e["find"], e["replace"]
        hits = [m for m in T.finditer(xml) if find in html.unescape(m.group(2))]
        total = sum(html.unescape(m.group(2)).count(find) for m in hits)
        if total != 1:
            sys.exit(f"'{find[:60]}' found {total} times (must be exactly 1).")
        m = hits[0]
        new_text = html.unescape(m.group(2)).replace(find, repl)
        open_tag = m.group(1)
        if new_text != new_text.strip() and 'xml:space="preserve"' not in open_tag:
            open_tag = open_tag.replace("<w:t", '<w:t xml:space="preserve"', 1)
        xml = xml[:m.start()] + open_tag + html.escape(new_text, quote=False) + m.group(3) + xml[m.end():]
        print(f"edited: {find[:60]!r}")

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
