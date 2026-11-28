"""HeritageBot manuscript - v7 consistency fixes requested after the full
review: Chapter I scope/definitions (no AI images, embeddings in Cloud
Firestore, ISO/IEC 25010), Chapter III chunking/vector-database wording and
AI System Architecture figure, the iOS hardware row, "chunk"/"Vector
Database" wording in the testing tables and appendices, and the appendix
titles in the Table of Contents. Never edits SOURCE in place.

Usage:
  python tool/manuscript/fix_v7.py SOURCE.docx OUTPUT.docx
"""

import html
import pathlib
import re
import shutil
import sys
import zipfile

T = re.compile(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)")
ARCH_PNG = pathlib.Path(r"D:\UI-Screenshots\Diagrams\ai_system_architecture_v7.png")
ISO = ("functional suitability, performance efficiency, compatibility, usability, reliability, security, "
       "maintainability, and portability")

# Each "find" must occur exactly once (inside one run).
SINGLE = [
    # Chapter I - Scope and Limitations
    ("AI-generated location-based heritage images, ",
     "heritage area photos from open online sources, "),
    ("converted into vector embeddings and stored in a vector database",
     "converted into vector embeddings and stored in Cloud Firestore together with the historical records"),
    # Chapter I - Definition of Terms
    ("In this study, the vector database helps HeritageBot find the most relevant historical information for a "
     "specific heritage site before generating a narrative.",
     "In this study, HeritageBot does not use a separate vector database; the vector embeddings are stored in "
     "Cloud Firestore together with the verified historical records, and the system compares them to find the "
     "most relevant historical information for a specific heritage site before generating a narrative."),
    ("Refers to the degree to which users find the system useful, functional, reliable, usable, efficient, "
     "maintainable, and portable. In this study, system acceptability is measured using the ISO 9126 software "
     "quality model.",
     f"Refers to the degree to which users find the system acceptable in terms of software quality, namely its "
     f"{ISO}. In this study, system acceptability is based on the ISO/IEC 25010 software product quality model."),
    # Chapter III - Business Roadmap (same ISO decision)
    ("system testing and ISO 9126 evaluation. In this phase, the researchers test the functionality, usability, "
     "reliability, efficiency, maintainability, and portability of the system.",
     f"system testing and ISO/IEC 25010 evaluation. In this phase, the researchers test the {ISO} of the system."),
    # Chapter III - Research Design
    ("dividing the content into text chunks, converting the chunks into vector embeddings, and storing them in a "
     "searchable vector database.",
     "converting each verified historical record into a vector embedding, and storing the embeddings with the "
     "records in Cloud Firestore for similarity-based retrieval."),
    # Chapter III - Planning Phase
    ("vector embeddings and a vector database for storing historical data",
     "vector embeddings stored in Cloud Firestore for retrieving historical data"),
    # Chapter III - AI System Architecture
    ("After this, content chunking is applied to divide the historical information into smaller and retrievable "
     "sections. These chunks are then converted into vector embeddings, which allow the system",
     "After this, each verified historical record is converted into a 768-value vector embedding using the Gemini "
     "embedding model (gemini-embedding-001). These embeddings allow the system"),
    ("The generated vector embeddings are stored in the vector database or knowledge base, which serves as the "
     "main retrieval storage of HeritageBot.",
     "The generated vector embeddings are stored together with their historical records in the knowledge base in "
     "Cloud Firestore, which serves as the main retrieval storage of HeritageBot."),
    ("retrieves the most relevant historical content from the vector database and prepares it as context",
     "compares the embeddings using cosine similarity, retrieves the four most relevant historical records from "
     "the knowledge base, and prepares them as context"),
    # Chapter III - use cases with the same wording
    ("1.2. The system retrieves relevant historical data from the vector database.",
     "1.2. The system retrieves relevant historical data from the knowledge base in Cloud Firestore."),
    ("and vector database preparation used for", "and vector embedding preparation used for"),
    # Table of Contents - appendix titles as in the appendix headings
    ("2S – COMPLIANCE CHECKLIST FOR ORAL DEFENSE", "2S – COMPLIANCE CHECKLIST"),
    ("26S – PANEL MEMBERS’ ATTENDANCE SHEET (ORAL DEFENSE)", "26 – PANEL MEMBERS’ ATTENDANCE SHEET (ORAL DEFENSE)"),
]

# Replaced everywhere (testing tables, appendix test cases, captions, List of Figures).
GLOBAL = [
    ("Generate Embedding for Valid Chunk", "Generate Embedding for Valid Historical Record"),
    ("Process Empty Text Chunk", "Process Empty Historical Record Text"),
    ("Prepare and Index Historical Chunks", "Prepare and Index Historical Records"),
    ("Retrieve Relevant Historical Chunks", "Retrieve Relevant Historical Records"),
    ("Prepare and index historical chunks", "Prepare and index historical records"),
    ("Retrieve relevant historical chunks", "Retrieve relevant historical records"),
    ("Relevant historical chunks are retrieved", "Relevant historical records are retrieved"),
    ("An embedding is generated for a valid text chunk.", "An embedding is generated for a valid historical record text."),
    ("The embedding is created and linked to the correct chunk.",
     "The embedding is created and linked to the correct historical record."),
    ("An empty text chunk is processed.", "An empty historical record text is processed."),
    ("No embedding is created and the empty chunk is rejected.",
     "No embedding is created and the empty record text is rejected."),
    ("Chunks are retrieved only from the correct site’s sources.",
     "Historical records are retrieved only from the correct site’s sources."),
    ("Historical Data + Vector Database", "Historical Data + Knowledge Base (embeddings in Firestore)"),
    ("Vector Database + RAG Pipeline", "Knowledge Base (embeddings in Firestore) + RAG Pipeline"),
]


def edit_runs(xml, fn, start=0):
    return xml[:start] + T.sub(lambda m: m.group(1) + html.escape(fn(html.unescape(m.group(2))), quote=False)
                              + m.group(3), xml[start:])


def main():
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    rels = zin.read("word/_rels/document.xml.rels").decode("utf-8")
    runs = lambda: [html.unescape(m.group(2)) for m in T.finditer(xml)]

    for find, repl in SINGLE:
        n = sum(r.count(find) for r in runs())
        if n != 1:
            sys.exit(f"'{find[:60]}' found {n} times (must be 1)")
        xml = edit_runs(xml, lambda s, f=find, r=repl: s.replace(f, r))
    print(f"single edits: {len(SINGLE)}")

    for find, repl in GLOBAL:
        n = sum(r.count(find) for r in runs())
        xml = edit_runs(xml, lambda s, f=find, r=repl: s.replace(f, r))
        print(f"  {n}x  {find}")

    # "Vector Database" table cells of the integration-testing table (after the Testing Phase heading).
    start = [m.start() for m in re.finditer(r">Testing Phase<", xml)][-1]
    n = sum(1 for m in T.finditer(xml[start:]) if html.unescape(m.group(2)).strip() == "Vector Database")
    xml = edit_runs(xml, lambda s: "Knowledge Base (embeddings in Firestore)" if s.strip() == "Vector Database" else s,
                    start)
    print(f"  {n}x  Vector Database (table cells)")

    # Hardware Specification: drop the iOS row.
    k = xml.find(">Optional iOS Testing Requirement<")
    rs, re_ = xml.rfind("<w:tr ", 0, k), xml.find("</w:tr>", k) + len("</w:tr>")
    xml = xml[:rs] + xml[re_:]
    print("removed hardware row: Optional iOS Testing Requirement")

    # AI System Architecture picture (same size, edited box texts).
    i = xml.find("through its geolocation-triggered AI historical narrative module")
    rid = re.match(r'r:embed="([^"]+)"', xml[xml.find("r:embed=", i):]).group(1)
    target = "word/" + re.search(rf'Id="{rid}"[^>]*Target="([^"]+)"', rels).group(1)
    assert xml.count(f'r:embed="{rid}"') == 1
    print(f"AI System Architecture image: {target}")

    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == "word/document.xml":
                data = xml.encode("utf-8")
            elif item.filename == target:
                data = ARCH_PNG.read_bytes()
            else:
                data = zin.read(item.filename)
            zout.writestr(item, data)
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
