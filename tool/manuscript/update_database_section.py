"""HeritageBot manuscript - part 2: rebuild Database Design / ERD / Data
Dictionary to match the real Cloud Firestore model.

Reuses the manuscript's own paragraph, caption and table formatting as
templates; keeps the two landscape section breaks (in the Figure 71 / 72
caption paragraphs); renumbers every later table and the List of Tables.
Never edits SOURCE in place.

Usage:
  python tool/manuscript/update_database_section.py SOURCE.docx OUTPUT.docx
"""

import html
import pathlib
import random
import re
import shutil
import sys
import zipfile

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from data_dictionary import TABLES  # noqa: E402

EMU = 914400
DIAGRAMS = pathlib.Path(r"D:\UI-Screenshots\Diagrams")
OLD_DD_TABLES = 16          # Tables 4..19 in the old manuscript
FIRST_DD_TABLE = 4
SHIFT = len(TABLES) - OLD_DD_TABLES  # later tables move by this much

DB_TEXT = (" Database design refers to the process of organizing and structuring data so that the "
           "system can store, manage, retrieve, and maintain information efficiently. HeritageBot "
           "stores its data in Cloud Firestore, a NoSQL document database, organized into the ten "
           "collections shown in Figure 71. PK marks the document ID of each collection, FK marks a "
           "field that stores the ID of a document in another collection, and each arrow points to "
           "the collection being referenced. The system_settings collection has no arrow because it "
           "is a single document, named general, that records the email address of the administrator "
           "who last updated the settings or made a backup instead of storing a foreign key. "
           "Firebase Authentication manages the user accounts, and "
           "the photos and videos are stored in Cloudinary with only their links saved in Firestore.")
ERD_LEAD = "Entity Relationship Diagram."
ERD_TEXT = (" Figure 72 above shows the Entity Relationship Diagram (ERD) of HeritageBot. The rectangles "
            "represent the entities, which are the Cloud Firestore collections; the ellipses represent "
            "their attributes, with the primary key underlined; and the diamonds represent the "
            "relationships between entities, labeled with their cardinality (1, N, or M). The users "
            "and heritage_sites entities are the two central entities: a user receives notifications, "
            "submits stories, saves bookmarks, writes journal entries, generates usage events, and "
            "receives AI narratives, while each heritage site is linked to the same records and has "
            "historical data. A community submission triggers a notification to its contributor, an "
            "administrator configures the system settings, and many historical contents ground many "
            "AI narratives.")
DD_OLD = ("It describes each database table, its fields, data types, constraints, null values, and "
          "the purpose of each attribute.")
DD_NEW = ("It describes each Cloud Firestore collection of HeritageBot, its fields, data types, "
          "constraints, whether a field may be empty, and the purpose of each field. Data types "
          "follow Firestore (string, number, boolean, and array), and dates are stored as numbers "
          "of milliseconds.")

text_of = lambda s: "".join(re.findall(r"<w:t(?: [^>]*)?>([^<]*)</w:t>", s))
used_hex: set = set()


def new_hex() -> str:
    while True:
        v = f"{random.randint(0x10000000, 0x7FFFFFFF):08X}"
        if v not in used_hex:
            used_hex.add(v)
            return v


def fresh_ids(xml: str) -> str:
    return re.sub(r'(w14:(?:paraId|textId))="[0-9A-F]{8}"', lambda m: f'{m.group(1)}="{new_hex()}"', xml)


def set_texts(xml: str, texts: list) -> str:
    """Replace the w:t contents in order (extra w:t elements are emptied)."""
    it = iter(texts)

    def rep(m):
        try:
            t = next(it)
        except StopIteration:
            t = ""
        tag = m.group(1)
        if 'xml:space="preserve"' not in tag:
            tag = tag.replace("<w:t", '<w:t xml:space="preserve"', 1)
        return f"{tag}{html.escape(t, quote=False)}</w:t>"

    return re.sub(r"(<w:t(?: [^>]*)?>)[^<]*</w:t>", rep, xml)


def keep_next(p: str) -> str:
    """Keep a caption/title paragraph on the same page as what follows it."""
    if "<w:keepNext/>" in p:
        return p
    m = re.search(r"<w:pPr>(<w:pStyle [^>]*/>)?", p)
    return p[:m.end()] + "<w:keepNext/>" + p[m.end():]


def repeat_header(row: str) -> str:
    """Mark a table row as the header row repeated on every page."""
    if "<w:tblHeader/>" in row:
        return row
    if "<w:trPr>" in row:
        return row.replace("<w:trPr>", "<w:trPr><w:tblHeader/>", 1)
    m = re.match(r"<w:tr[^>]*>", row)
    return row[:m.end()] + "<w:trPr><w:tblHeader/></w:trPr>" + row[m.end():]


def top_level(body: str):
    out, end = [], -1
    for m in re.finditer(r"<w:(p|tbl)[ >].*?</w:\1>", body, re.S):
        if m.start() < end:
            continue
        out.append((m.start(), m.end(), m.group(1), m.group(0)))
        end = m.end()
    return out


def main() -> None:
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    rels = zin.read("word/_rels/document.xml.rels").decode("utf-8")
    used_hex.update(re.findall(r'(?:paraId|textId|anchorId|editId)="([0-9A-F]{8})"', xml))
    next_docpr = max(map(int, re.findall(r'<wp:docPr id="(\d+)"', xml))) + 1

    b0 = xml.find("<w:body>")
    els = top_level(xml[b0:])
    find = lambda pred, start=0: next(i for i, e in enumerate(els) if i >= start and e[2] == "p" and pred(text_of(e[3]).strip()))
    i_db = find(lambda t: t.startswith("Database Design. Database design"))
    i_c71 = find(lambda t: t.startswith("Figure 71:"), i_db)
    i_c72 = find(lambda t: t.startswith("Figure 72:"), i_c71)
    i_dd = find(lambda t: t.startswith("Data Dictionary. A data dictionary"), i_c72)
    i_last = find(lambda t: t.startswith("The ADMINREPORTS table"), i_dd)
    assert "<w:sectPr" in els[i_c71][3] and "<w:sectPr" in els[i_c72][3], "landscape breaks expected"

    # Templates from the manuscript itself.
    lead_tpl = els[i_db][3]
    t_cap = els[i_dd + 1][3]           # "Table 4"
    t_title = els[i_dd + 2][3]         # "DATA DICTIONARY OF USERS"
    t_table = els[i_dd + 3][3]
    t_empty = els[i_dd + 4][3]
    t_desc = els[i_dd + 5][3]
    assert text_of(t_cap).strip() == "Table 4" and els[i_dd + 3][2] == "tbl", "unexpected template layout"
    app = xml.find(">APPENDIX D<")
    img_tpl = next(m.group(0) for m in re.finditer(r"<w:p[ >](?:(?!</w:p>).)*?<wp:inline.*?</w:p>", xml[app:], re.S))

    # Images.
    new_rels, media = [], {}

    def image_para(png: pathlib.Path, max_w_in: float, max_h_in: float, name: str) -> str:
        nonlocal next_docpr
        w, h = Image.open(png).size
        scale = min(max_w_in * EMU / w, max_h_in * EMU / h)
        cx, cy = int(w * scale), int(h * scale)
        rid = f"rIdHBFig{len(new_rels) + 1}"
        target = f"media/hb_fig_{name}.png"
        media["word/" + target] = png.read_bytes()
        new_rels.append(f'<Relationship Id="{rid}" Type="http://schemas.openxmlformats.org/'
                        f'officeDocument/2006/relationships/image" Target="{target}"/>')
        p = re.sub(r'<wp:extent cx="\d+" cy="\d+"/>', f'<wp:extent cx="{cx}" cy="{cy}"/>', img_tpl)
        p = re.sub(r'<a:ext cx="\d+" cy="\d+"/>', f'<a:ext cx="{cx}" cy="{cy}"/>', p)
        p = re.sub(r'r:embed="[^"]+"', f'r:embed="{rid}"', p)
        p = re.sub(r'<wp:docPr id="\d+" name="[^"]*"', f'<wp:docPr id="{next_docpr}" name="Picture {next_docpr}"', p)
        p = re.sub(r'<pic:cNvPr id="\d+" name="[^"]*"', f'<pic:cNvPr id="{next_docpr}" name="{name}.png"', p)
        p = re.sub(r'(wp14:(?:anchorId|editId))="[0-9A-F]{8}"', lambda m: f'{m.group(1)}="{new_hex()}"', p)
        next_docpr += 1
        return fresh_ids(p)

    def lead_para(lead: str, body: str) -> str:
        p = fresh_ids(lead_tpl).replace("<w:lastRenderedPageBreak/>", "")
        return set_texts(p, [lead, body])

    # Data dictionary tables.
    header_row, *rows = re.findall(r"<w:tr[ >].*?</w:tr>", t_table, re.S)
    row_tpl = rows[0]
    tbl_head = t_table[: t_table.find(header_row)]
    dd_parts = []
    for k, (title, path, fields, desc) in enumerate(TABLES):
        n = FIRST_DD_TABLE + k
        body_rows = "".join(fresh_ids(set_texts(row_tpl, list(f))) for f in fields)
        dd_parts += [keep_next(set_texts(fresh_ids(t_cap), [f"Table {n}"])),
                     keep_next(set_texts(fresh_ids(t_title), [f"DATA DICTIONARY OF {title}"])),
                     tbl_head + repeat_header(fresh_ids(header_row)) + body_rows + "</w:tbl>",
                     fresh_ids(t_empty),
                     set_texts(fresh_ids(t_desc), [desc])]

    dd_para = els[i_dd][3]
    assert DD_OLD in html.unescape(text_of(dd_para)), "Data Dictionary sentence not found"
    dd_para = dd_para.replace(html.escape(DD_OLD, quote=False), html.escape(DD_NEW, quote=False))

    new_block = "".join([
        set_texts(els[i_db][3], ["Database Design.", DB_TEXT]),
        image_para(DIAGRAMS / "db_schema.png", 9.0, 4.0, "database_design"),
        els[i_c71][3],
        image_para(DIAGRAMS / "erd_chen.png", 9.0, 5.5, "entity_relationship_diagram"),
        els[i_c72][3],
        lead_para(ERD_LEAD, ERD_TEXT),
        dd_para,
        *dd_parts,
    ])
    a, z = b0 + els[i_db][0], b0 + els[i_last][1]
    xml = xml[:a] + new_block + xml[z:]

    # Renumber later tables: captions and references "Table N" (N >= 20).
    after = a + len(new_block)

    def renum(m):
        n = int(m.group(2))
        return f"{m.group(1)}{n + SHIFT}" if n >= FIRST_DD_TABLE + OLD_DD_TABLES else m.group(0)

    def renum_wt(m):
        return m.group(1) + re.sub(r"(\bTables? )(\d+)", renum, m.group(2)) + m.group(3)

    xml = xml[:after] + re.sub(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)", renum_wt, xml[after:])

    # List of Tables: tab-separated paragraphs "No. <tab> NAME <tab> Page" after
    # the "Table No. / Name / Page No." header paragraph.
    b0 = xml.find("<w:body>")
    els2 = top_level(xml[b0:])
    i_hdr = next(i for i, e in enumerate(els2)
                 if e[2] == "p" and text_of(e[3]).replace(" ", "").startswith("TableNo.") and "Page" in text_of(e[3]))
    first_wt = lambda p: (re.search(r"<w:t(?: [^>]*)?>([^<]*)</w:t>", p) or [None, ""])[1].strip()
    i_end = i_hdr + 1
    while i_end < len(els2) and els2[i_end][2] == "p":
        t = text_of(els2[i_end][3]).strip()
        if "LIST OF FIGURES" in t or t.replace(" ", "").startswith("FigureNo.") or "<w:sectPr" in els2[i_end][3]:
            break
        i_end += 1
    rows = [els2[i][3] for i in range(i_hdr + 1, i_end)]
    tpl_row = next(r for r in rows if first_wt(r) == str(FIRST_DD_TABLE))
    new_rows, inserted, dropping = [], False, False
    for r in rows:
        c = first_wt(r)
        if c.isdigit() and FIRST_DD_TABLE <= int(c) < FIRST_DD_TABLE + OLD_DD_TABLES:
            if not inserted:
                for k, (title, *_rest) in enumerate(TABLES):
                    old = rows[[first_wt(x) for x in rows].index(str(FIRST_DD_TABLE + k))] if k < OLD_DD_TABLES else tpl_row
                    page = text_of(old).strip().split()[-1] if text_of(old).strip().split()[-1].isdigit() else ""
                    new_rows.append(fresh_ids(set_texts(tpl_row, [str(FIRST_DD_TABLE + k), f"DATA DICTIONARY OF {title}", page])))
                inserted = True
            dropping = True
            continue
        if not c.isdigit() and dropping and text_of(r).strip():
            continue  # wrapped second line of a removed row
        dropping = False
        if c.isdigit() and int(c) >= FIRST_DD_TABLE + OLD_DD_TABLES:
            r = re.sub(r"(<w:t(?: [^>]*)?>)\s*\d+\s*(</w:t>)",
                       lambda m: f"{m.group(1)}{int(c) + SHIFT}{m.group(2)}", r, count=1)
        new_rows.append(r)
    ls, le = b0 + els2[i_hdr + 1][0], b0 + els2[i_end - 1][1]
    xml = xml[:ls] + "".join(new_rows) + xml[le:]
    print("List of Tables:", len(rows), "rows ->", len(new_rows))

    rels = rels.replace("</Relationships>", "".join(new_rels) + "</Relationships>")
    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == "word/document.xml":
                zout.writestr(item, xml.encode("utf-8"))
            elif item.filename == "word/_rels/document.xml.rels":
                zout.writestr(item, rels.encode("utf-8"))
            else:
                zout.writestr(item, zin.read(item.filename))
        for name, data in media.items():
            zout.writestr(name, data)
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}: {len(TABLES)} data dictionary tables, later tables shifted by {SHIFT}.")


if __name__ == "__main__":
    main()
