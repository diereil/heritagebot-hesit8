"""HeritageBot manuscript - part 3: swap in the redrawn Network Design /
Network Model / Network Topology / Technology Stack images (Figures 73-76)
and add the travel-journal functional requirement. Each new image keeps the
aspect ratio of the one it replaces, so the page layout does not move.
Never edits SOURCE in place.

Usage:
  python tool/manuscript/update_part3_figures.py SOURCE.docx OUTPUT.docx
"""

import pathlib
import random
import re
import shutil
import sys
import zipfile

DIAGRAMS = pathlib.Path(r"D:\UI-Screenshots\Diagrams")
FIGURES = {"Figure 73:": "network_design.png", "Figure 74:": "network_model.png",
           "Figure 75:": "network_topology.png", "Figure 76:": "tech_stack.png"}
AFTER_FR = "The system shall allow users to view their bookmarked heritage sites through the profile page."
NEW_FR = ("The system shall allow tourists to keep a travel journal of their heritage visits with letters, "
          "photos, and videos, and to edit or delete their journal entries.")


def main() -> None:
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    rels = zin.read("word/_rels/document.xml.rels").decode("utf-8")
    rid = {m.group(1): m.group(2) for m in re.finditer(r'Id="([^"]+)"[^>]*Target="([^"]+)"', rels)}

    replace = {}
    for cap, png in FIGURES.items():
        i = xml.find(cap)
        j = xml.rfind("r:embed=", 0, i)
        r = re.match(r'r:embed="([^"]+)"', xml[j:]).group(1)
        assert xml.count(f'r:embed="{r}"') == 1, f"{r} used more than once"
        replace["word/" + rid[r]] = (DIAGRAMS / png).read_bytes()
        print(f"{cap} -> {rid[r]} <- {png}")

    # New functional requirement: clone the bookmark requirement paragraph.
    k = xml.find(AFTER_FR)
    assert k > 0 and xml.count(AFTER_FR) == 1
    ps, pe = xml.rfind("<w:p ", 0, k), xml.find("</w:p>", k) + len("</w:p>")
    para = xml[ps:pe]
    clone = para.replace(AFTER_FR, NEW_FR)
    clone = re.sub(r'(w14:(?:paraId|textId))="[0-9A-F]{8}"',
                   lambda m: f'{m.group(1)}="{random.randint(0x10000000, 0x7FFFFFFF):08X}"', clone)
    xml = xml[:pe] + clone + xml[pe:]

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == "word/document.xml":
                data = xml.encode("utf-8")
            else:
                data = replace.get(item.filename) or zin.read(item.filename)
            zout.writestr(item, data)
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
