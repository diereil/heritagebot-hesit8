"""HeritageBot - Gantt chart (Figure 19), same layout as the manuscript's
original chart, updated with the actual (completed) schedule.

Usage:  python tool/manuscript/diagrams/gantt.py OUT.html
        (render with render.py; the page is sized to the chart)
"""

import sys
from datetime import date
from html import escape

DONE, PROGRESS, TARGET = "#FFE699", "#E2EFDA", "#F4B183"
PHASE, HEAD, NAVY = "#C55A11", "#F4B183", "#0F3359"
MONTHS = ["April", "May", "June", "July", "August", "September", "October", "November", "December"]

D = lambda m, d: date(2026, m, d)

# (id, task, lead, start, end, status) ; phases: (id, title)
ROWS = [
    ("1", "Meeting Phase"),
    ("1.1", "Group Settlement", "All", D(4, 1), D(4, 1), "Done"),
    ("1.2", "Group Meeting", "All", D(4, 1), D(4, 6), "Done"),
    ("1.3", "Title / Proposal Hearing", "All", D(4, 7), D(4, 7), "Done"),
    ("2", "Planning / Conception-Initiation Phase"),
    ("2.1", "Prepare project timeline and milestones", "Project Manager", D(6, 8), D(6, 8), "Done"),
    ("2.2", "Analyze system requirements", "All", D(6, 8), D(6, 10), "Done"),
    ("2.3", "Select technologies and development", "Programmer", D(6, 15), D(6, 15), "Done"),
    ("2.4", "Gather historical content sources", "All", D(6, 16), D(6, 18), "Done"),
    ("2.5", "Identify heritage site locations", "All", D(6, 16), D(6, 18), "Done"),
    ("2.6", "Plan system operations and outputs", "All", D(6, 19), D(6, 20), "Done"),
    ("2.6.1", "Business Model Canvas", "Project Manager", D(6, 25), D(6, 25), "Done"),
    ("2.6.2", "Program Workflow", "Project Manager", D(6, 25), D(6, 25), "Done"),
    ("2.6.3", "Validation Board", "Programmer 2", D(6, 26), D(6, 26), "Done"),
    ("2.6.4", "Business Roadmap", "Programmer 2", D(6, 26), D(6, 26), "Done"),
    ("2.6.5", "Functional Decomposition Diagram", "Programmer 2", D(6, 26), D(6, 26), "Done"),
    ("2.7", "Review related studies and literature", "Project Manager", D(6, 20), D(6, 21), "Done"),
    ("2.8", "Update documentation", "Programmer 2", D(6, 29), D(6, 29), "Done"),
    ("3", "Analysis - Design Phase"),
    ("3.1", "Conceptualize proposed system deliverables", "All", D(6, 27), D(6, 28), "Done"),
    ("3.1.1", "Use Case Diagram", "Hipster", D(6, 27), D(6, 28), "Done"),
    ("3.1.2", "Program Workflow", "Hipster", D(6, 27), D(6, 28), "Done"),
    ("3.1.3", "Entity-Relationship Diagram", "Hipster", D(6, 27), D(6, 28), "Done"),
    ("3.1.4", "Data Dictionary", "Programmer 2", D(6, 27), D(6, 28), "Done"),
    ("3.1.5", "UI/UX Prototype", "Programmer", D(6, 27), D(6, 28), "Done"),
    ("3.1.6", "System Architecture", "Programmer 2", D(6, 27), D(6, 28), "Done"),
    ("3.2", "Update documentation", "Programmer 2", D(6, 29), D(6, 29), "Done"),
    ("4", "Development / Construction / Build"),
    ("4.1", "Mobile app interface development", "Programmer", D(6, 22), D(11, 5), "Done"),
    ("4.2", "Geolocation and map integration", "Programmer", D(6, 22), D(11, 5), "Done"),
    ("4.3", "RAG pipeline and vector embeddings", "Programmer", D(6, 22), D(11, 5), "Done"),
    ("4.4", "Administrator module development", "Programmer", D(6, 22), D(11, 5), "Done"),
    ("4.5", "Video and site content integration", "Programmer", D(6, 22), D(11, 5), "Done"),
    ("4.6", "Update documentation", "Project Manager", D(11, 5), D(11, 5), "Done"),
    ("5", "Testing Phase"),
    ("5.1", "Unit testing", "All", D(11, 6), D(11, 22), "Done"),
    ("5.2", "Integration testing", "All", D(11, 10), D(11, 22), "Done"),
    ("5.3", "Narrative accuracy testing", "All", D(11, 20), D(11, 22), "Done"),
    ("5.4", "Performance and usability testing", "All", D(11, 20), D(11, 22), "Done"),
    ("6", "Implementation / Deployment Phase"),
    ("6.1", "Deploy to selected heritage sites", "Programmer", D(11, 23), D(11, 24), "Done"),
    ("6.2", "Prepare user guide and installation guide", "Project Manager", D(11, 23), D(11, 25), "Done"),
    ("7", "Evaluation Phase"),
    ("7.1", "ISO/IEC 25010 system evaluation", "All", D(12, 2), D(12, 11), "Target"),
    ("7.2", "Data treatment and interpretation", "All", D(11, 23), D(11, 24), "Done"),
    ("7.3", "Final revisions and documentation", "All", D(11, 24), D(11, 25), "Done"),
]


def week_index(d):
    return (d.month - 4) * 4 + min(3, (d.day - 1) // 7)


def fmt(d):
    return f"{d.month:02d} {d.day:02d} {d.year}"


def main(out):
    color = {"Done": DONE, "In Progress": PROGRESS, "Target": TARGET}
    weeks = len(MONTHS) * 4
    head_weeks = "".join(f"<th class='wk'>{w}</th>" for _ in MONTHS for w in (1, 2, 3, 4))
    body = []
    for r in ROWS:
        if len(r) == 2:
            body.append(f"<tr class='phase'><td class='c'>{r[0]}</td><td colspan='5'>{escape(r[1])}</td>"
                        + "<td class='g'></td>" * weeks + "</tr>")
            continue
        rid, name, lead, s, e, st = r
        a, b = week_index(s), week_index(e)
        cells = "".join(f"<td class='g' style='background:{color[st]}'></td>" if a <= k <= b else "<td class='g'></td>"
                        for k in range(weeks))
        body.append(f"<tr><td class='c'>{rid}</td><td>{escape(name)}</td><td class='c'>{escape(lead)}</td>"
                    f"<td class='c'>{fmt(s)}</td><td class='c'>{fmt(e)}</td><td class='c'>{st}</td>{cells}</tr>")
    page = f"""<!doctype html><html><head><meta charset='utf-8'><style>
html,body{{margin:0;background:#fff;font-family:'Times New Roman',Times,serif;}}
#wrap{{width:1600px;padding:22px 26px;box-sizing:border-box;}}
.top{{display:flex;align-items:flex-start;gap:24px;margin-bottom:22px;}}
.info{{border:1.5px solid #000;padding:6px 10px;font-size:13px;font-weight:700;width:600px;white-space:nowrap;}}
.info td{{padding:2px 6px 2px 0;}}
.title{{background:{NAVY};color:#fff;font-weight:700;font-size:15px;width:500px;height:52px;display:flex;
  align-items:center;justify-content:center;margin-left:60px;margin-top:4px;}}
.blank{{width:40px;height:84px;border:1.5px solid #999;margin-top:4px;}}
.legend{{margin-left:auto;font-size:13px;}}
.legend b{{display:block;margin-bottom:6px;}}
.legend div{{display:flex;align-items:center;gap:8px;margin:3px 0;}}
.legend span{{display:inline-block;width:64px;height:15px;}}
table.g{{border-collapse:collapse;font-size:12.5px;width:100%;table-layout:fixed;}}
table.g td,table.g th{{border:1px solid #444;padding:1px 4px;height:19px;white-space:nowrap;overflow:hidden;}}
table.g th{{background:{HEAD};font-weight:700;}}
td.c{{text-align:center;}}
td.g{{padding:0;}}
th.wk{{background:#fff !important;font-size:11.5px;padding:0;}}
th.mon{{background:#fff !important;font-size:12.5px;}}
tr.phase td{{background:{PHASE};color:#fff;font-weight:700;}}
tr.phase td.g{{background:{PHASE};}}
</style></head><body><div id='wrap'>
<div class='top'>
 <table class='info'><tr><td>Project Title</td><td>HeritageBot: An AI-Based Historical Narrative Generator</td></tr>
 <tr><td>Team Name</td><td>Hesit8</td></tr><tr><td>Project Manager</td><td>James Stephen O. Ramos</td></tr>
 <tr><td>Date Started</td><td>04 01 2026</td></tr></table>
 <div class='title'>GANTT CHART OF HERITAGEBOT</div><div class='blank'></div>
 <div class='legend'><b>Legend:</b>
  <div><span style='background:{PROGRESS}'></span>In Progress</div>
  <div><span style='background:{TARGET}'></span>Target</div>
  <div><span style='background:{DONE}'></span>Done</div></div>
</div>
<table class='g'>
<colgroup><col style='width:62px'><col style='width:250px'><col style='width:112px'><col style='width:82px'>
<col style='width:82px'><col style='width:62px'>{"<col>" * weeks}</colgroup>
<tr><th colspan='6' style='background:#fff;border:none'></th><th colspan='{weeks}' class='mon'>2026</th></tr>
<tr><th colspan='6' style='background:#fff;border:none'></th>{"".join(f"<th colspan='4' class='mon'>{m}</th>" for m in MONTHS)}</tr>
<tr><th>TASK</th><th>TASK NAME</th><th>TASK LEAD</th><th>START DATE</th><th>END DATE</th><th>STATUS</th>{head_weeks}</tr>
{''.join(body)}
</table></div></body></html>"""
    open(out, "w", encoding="utf-8").write(page)
    print(out)


if __name__ == "__main__":
    main(sys.argv[1])
