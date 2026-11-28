"""HeritageBot manuscript - part 4: write the Implementation/Deployment
Phase, the User Guide (real app screenshots, WISENERGY layout: picture,
"Figure N: Name" caption, bullet points) and the Installation Guide after
the Acceptance Testing table, then shift every later figure number (captions,
text references and the typed List of Figures). Never edits SOURCE in place.

Usage:
  python tool/manuscript/add_part4_guide.py SOURCE.docx OUTPUT.docx
"""

import html
import pathlib
import random
import re
import shutil
import sys
import zipfile

from PIL import Image

EMU = 914400
SHOTS = pathlib.Path(r"D:\UI-Screenshots")
IMG_H_IN = 4.0
FIRST_NEW_FIG = 77
T = re.compile(r"(<w:t(?: [^>]*)?>)([^<]*)(</w:t>)")

IMPLEMENTATION = (
    "The implementation and deployment phase of HeritageBot focuses on preparing, configuring, and "
    "releasing the application for real-world use by tourists, community contributors, and administrators "
    "in Cebu City. In this stage, the finalized Flutter application was built as a release Android Package "
    "(APK) and connected to the HeritageBot Firebase project, which provides Firebase Authentication and the "
    "Cloud Firestore database. The Gemini API key and the Cloudinary upload settings were configured for the "
    "release build, the registered heritage sites and verified historical contents were loaded into Cloud "
    "Firestore, and the vector embeddings of the historical contents were generated so that the AI narratives "
    "can retrieve verified sources. The administrator accounts were designated, and the application was "
    "installed and tested on an Android smartphone before being distributed to users as an APK file. The end "
    "result is a fully operational, location-aware mobile application that delivers AI-generated historical "
    "narratives, community heritage stories, and administrator tools in one system.")

USER_GUIDE = (
    "The HeritageBot User Guide provides clear, step-by-step instructions for using the application. It "
    "presents the screens of HeritageBot with short explanations that help tourists explore heritage sites and "
    "receive AI-generated historical narratives, help community contributors share and track their heritage "
    "stories, and help administrators manage the content, users, and settings of the system. By following the "
    "guide, users can make full use of the features of HeritageBot.")

# (screenshot, caption, bullets)
GUIDE = [
    ("Unit/CASE-020", "User Login", [
        "The user enters the registered email address and password, then taps Login to open HeritageBot. "
        "Tourists, community contributors, and administrators all sign in on this screen.",
        "The user can also tap Continue with Gmail to sign in with a Google account without typing a password.",
        "If the user forgets the password, tapping Forgot Password? sends a password reset link to the "
        "registered email address.",
        "New users tap No account yet? Sign up to open the registration form."]),
    ("Guide/GUIDE-001", "User Registration", [
        "The registration form asks for the user\u2019s full name, email address, password, and password "
        "confirmation.",
        "The user chooses the account type, either Tourist or Community Contributor, and the preferred language "
        "of the application.",
        "After the user taps Create Account, HeritageBot sends a verification link to the email address. "
        "Administrator accounts cannot be created here because they are assigned by the system."]),
    ("Unit/CASE-007", "Email Verification", [
        "After registering, the user must verify the email address before using the application.",
        "The user opens the Gmail inbox, taps the verification link, returns to HeritageBot, and taps "
        "I Already Verified.",
        "If the email did not arrive, Resend Verification Link sends a new one, while Use another account "
        "returns to the login screen."]),
    ("Unit/CASE-011", "Choose Account Type", [
        "When a user signs in with Gmail for the first time, HeritageBot asks the user to complete the profile "
        "by entering the full name and choosing the account type.",
        "The user selects Tourist or Community Contributor and taps Save Account Type to continue.",
        "Administrator accounts are not available through public registration; they are assigned only by the "
        "authorized system manager."]),
    ("Integration/INT-001", "Tourist Home Page", [
        "The Home page welcomes the user and introduces HeritageBot as a location-aware heritage companion "
        "for Cebu.",
        "Explore Heritage by Location opens the search screen for registered heritage sites and nearby places.",
        "The bottom navigation bar opens Home, Geolocation, Stories, My Journal (Contribute for community "
        "contributors), and Profile."]),
    ("Unit/CASE-021", "Search Heritage Site", [
        "The user types the name of a heritage site, barangay, municipality, or place to see the matching "
        "registered heritage sites.",
        "Search Any Location with AI discovers heritage places beyond the registered sites near the searched "
        "location using open map data.",
        "Selecting a result opens the information page of the heritage site."]),
    ("Unit/CASE-022", "Heritage Site Information", [
        "The heritage site page shows the photo, name, and address of the site together with its location, "
        "detection radius, historical information, what visitors can learn, and why the site is worth visiting.",
        "Tapping Navigate opens in-app directions to the site, and tapping Save adds the site to the user\u2019s "
        "bookmarks.",
        "Heritage photos and the site video, when available, are shown further down the page."]),
    ("Unit/CASE-025", "Live Geolocation Map", [
        "After the user allows location access, the Geolocation tab shows an interactive map with the user\u2019s "
        "current position and the registered heritage sites.",
        "The map follows the user\u2019s movement while walking or riding and shows the nearest heritage site "
        "and its distance.",
        "When the user enters the detection radius of a heritage site, HeritageBot automatically opens the AI "
        "historical narrative for that site."]),
    ("Integration/INT-011", "AI-Generated Historical Narrative", [
        "When the user arrives at a heritage site, a pop-up announces the site and shows a context-aware "
        "heritage story generated by Gemini from verified historical records.",
        "The References Used by HeritageBot RAG section lists the verified sources of the narrative; tapping "
        "a source opens its original website.",
        "The user can listen to the narrative through audio narration, read it in the preferred language, and "
        "swipe through photos of the heritage area."]),
    ("Guide/GUIDE-009", "In-App Navigation", [
        "The navigation screen shows the route from the user\u2019s current location to the selected heritage "
        "site on the map.",
        "The user chooses the travel mode, either Walking, Motorcycle, or Car, and taps Start Navigation.",
        "The screen shows the route length, the estimated travel time, the remaining distance, and the current "
        "direction, which update as the user moves.",
        "When the user arrives, HeritageBot shows that the heritage site has been reached."]),
    ("Unit/CASE-035", "Heritage Video", [
        "The Heritage Video section plays the video that the administrator attached to the heritage site.",
        "The user can play or pause the video while reading the information about the site."]),
    ("Unit/CASE-069", "Saved Heritage Sites", [
        "Saved Heritage Sites lists the heritage sites that the user bookmarked, with their photos and "
        "addresses. It is opened from View Bookmarked Sites on the Profile page.",
        "Tapping a saved site opens its information page, where the bookmark can also be removed."]),
    ("Unit/CASE-043", "Approved Local Stories", [
        "The Stories tab shows the community heritage stories that have been reviewed and approved by an "
        "administrator.",
        "The user can search the stories by title, heritage place, contributor name, or keyword.",
        "Tapping a story opens the full story."]),
    ("Unit/CASE-044", "Community Story", [
        "The story page shows the title, heritage place, contributor, submission and approval dates, and the "
        "full story.",
        "Photos, videos, and sources shared by the contributor are shown below the story, which is labeled as "
        "community-contributed content."]),
    ("Guide/GUIDE-003", "My Journal", [
        "My Journal keeps the tourist\u2019s personal memories of visited heritage sites, listed from the newest.",
        "Each entry shows the heritage site, the date, the letter, and any attached photos or videos, and it "
        "can be edited or deleted.",
        "The + button at the top of the screen creates a new journal entry for a heritage site."]),
    ("Guide/GUIDE-004", "Add Journal Entry", [
        "On the Add Memory screen, the tourist writes a memory letter about the visit to the heritage site.",
        "Add Picture and Add Video attach photos and videos from the phone.",
        "Save Memory stores the entry in My Journal together with the heritage site and the date of the visit."]),
    ("Unit/CASE-064", "User Profile", [
        "The Profile page shows the user\u2019s name, email address, and role.",
        "From this page the user can change the password, log out, view the bookmarked sites, and choose the "
        "preferred language of the application."]),
    ("Guide/GUIDE-002", "Change Password", [
        "The user enters the current password and the new password twice, then taps Save New Password.",
        "HeritageBot asks for confirmation before saving, and the new password is used on the next login."]),
    ("Unit/CASE-056", "Community Contributions", [
        "Community contributors open the Contribute tab to see My Submissions and the status of each story: "
        "Pending, Approved, or Rejected.",
        "Pending stories can still be edited or deleted, and reviewed stories show the administrator\u2019s "
        "feedback.",
        "Submit Story opens the story form, and the bell icon opens the review notifications."]),
    ("Guide/GUIDE-005", "Submit Heritage Story", [
        "The contributor enters the story title, selects the heritage place, and writes the heritage story.",
        "An optional HTTPS source link can be added under Story References, and up to five photos and two "
        "videos can be attached as supporting media.",
        "Submit for Review saves the story with a Pending status until an administrator reviews it."]),
    ("Guide/GUIDE-006", "Review Notifications", [
        "The Notifications screen lists the review results of the contributor\u2019s stories, showing whether "
        "each story was approved or rejected together with the administrator\u2019s feedback.",
        "Unread notifications are highlighted and are marked as read once opened."]),
    ("Unit/CASE-071", "Administrator System Summary", [
        "An administrator who logs in is taken to the administrator module with the Summary, Review, Sites, "
        "AI Base, and Settings tabs.",
        "The System Summary shows the total users, heritage sites, community submissions, approval rate, "
        "generated AI narratives, site views, searches, and navigation starts.",
        "Generate PDF Report creates a PDF report of the system summary."]),
    ("Unit/CASE-094", "Review Contributions", [
        "The Review tab lists all community submissions with the number of total, pending, approved, and "
        "rejected stories, and it can be filtered by status.",
        "Tapping a submission opens its details for review."]),
    ("Unit/CASE-095", "Review Contribution Details", [
        "The administrator reads the story, the contributor-cited source, and the attached photos and videos.",
        "Run AI Fact Checker compares the story with the approved historical references. The result is advisory, "
        "and the administrator makes the final decision.",
        "The administrator writes feedback and taps Approve or Reject. Incorrect or test submissions can be "
        "deleted."]),
    ("Unit/CASE-084", "Heritage Site Management", [
        "The Sites tab lists the heritage sites stored in Cloud Firestore with their coordinates, detection "
        "radius, and status.",
        "The administrator can add a site with Add Site, edit or delete a site, and show or hide a site with "
        "the Active in HeritageBot switch."]),
    ("Unit/CASE-091", "Edit Heritage Site", [
        "The site editor holds the site name, address, latitude, longitude, detection radius, historical "
        "information, reference title, and video.",
        "Heritage photos and a video can be uploaded. Testing Site marks development locations, and Active "
        "shows the site to users.",
        "Save Heritage Site stores the changes in Cloud Firestore."]),
    ("Unit/CASE-102", "Historical Knowledge Base", [
        "The AI Base tab shows the verified historical records used by the AI narratives, with the number of "
        "records, approved records, vector-ready records, and community records.",
        "Initialize Current Site Facts and Register Cited Historical References load the starting historical "
        "data, and Update Knowledge Base regenerates the vector embeddings.",
        "Vector Data Status shows how many records have their embeddings ready."]),
    ("Guide/GUIDE-008", "Add Historical Data", [
        "The administrator selects the heritage site and enters the title, the verified historical content, the "
        "source or reference, and the source URL.",
        "The content category and language are chosen, and Approved for RAG Retrieval allows the record to be "
        "used by the AI narratives.",
        "Save & Generate Embedding stores the record and generates its Gemini embedding for vector-based retrieval."]),
    ("Unit/CASE-078", "Admin User Management", [
        "Admin User Management lists all registered accounts with the number of users per role, and it can be "
        "filtered by role and account status.",
        "The administrator can search for a user and open the user\u2019s details, where the account can be "
        "suspended or reactivated."]),
    ("Guide/GUIDE-007", "AI Narrative Verification", [
        "AI Narrative Verification lists the AI narratives generated for users, filtered by Pending Review, "
        "Verified, and Needs Review.",
        "Opening a narrative shows the generated text and its retrieved sources, and the administrator can mark "
        "it as Verified or Needs Review with a review note."]),
    ("Unit/CASE-118", "Backup and System Settings", [
        "Backup and System Settings links to Manage Users and Monitor AI Narratives.",
        "Language Settings choose the languages available to tourists and community contributors, with English "
        "kept as the fallback, and Notification Settings turn notifications on or off. Save Settings applies "
        "the changes.",
        "Backup Database saves a JSON backup of the Cloud Firestore records on the device and shows the time of "
        "the latest backup."]),
]

INSTALL = (
    "The HeritageBot Installation Guide provides a step-by-step process for installing and setting up the "
    "application on an Android smartphone. HeritageBot is distributed as an Android Package (APK) file, so it "
    "is installed directly on the device instead of through an app store.")
STEPS = [
    ("Check the Requirements:", "The smartphone must run Android 7.0 (Nougat) or later and have GPS, a stable "
     "Wi-Fi or mobile data connection, and enough free storage for the application and its media."),
    ("Download the APK:", "Download the HeritageBot APK file shared by the developers to the smartphone."),
    ("Allow Installation:", "When Android asks, allow the browser or file manager to install unknown apps "
     "(Settings > Apps > Special app access > Install unknown apps)."),
    ("Install the Application:", "Open the downloaded APK file and tap Install. When the installation is "
     "finished, tap Open."),
    ("Grant Permissions:", "Allow location access so that HeritageBot can detect nearby heritage sites, and "
     "allow access to photos and videos when adding journal entries or story media."),
    ("Sign In:", "Create an account or continue with Gmail, verify the email address, and choose the account "
     "type to start using HeritageBot."),
]

text_of = lambda s: "".join(m.group(2) for m in T.finditer(s))
used = set()


def hexid():
    while True:
        v = f"{random.randint(0x10000000, 0x7FFFFFFF):08X}"
        if v not in used:
            used.add(v)
            return v


def fresh(xml):
    return re.sub(r'(w14:(?:paraId|textId))="[0-9A-F]{8}"', lambda m: f'{m.group(1)}="{hexid()}"', xml)


def set_texts(xml, texts):
    it = iter(texts)

    def rep(m):
        t = next(it, "")
        tag = m.group(1)
        if 'xml:space="preserve"' not in tag:
            tag = tag.replace("<w:t", '<w:t xml:space="preserve"', 1)
        return f"{tag}{html.escape(t, quote=False)}</w:t>"
    return T.sub(rep, xml)


def paras(xml):
    return [m for m in re.finditer(r"<w:p[ >].*?</w:p>", xml, re.S)]


def find_para(xml, pred, last=False):
    hits = [m for m in paras(xml) if pred(text_of(m.group(0)).strip())]
    return hits[-1] if last else hits[0]


def shift_figures(s, k):
    """Shift every 'Figure(s) N [, and, to N]' with N >= FIRST_NEW_FIG by k."""
    def nums(m):
        return re.sub(r"\d+", lambda n: str(int(n.group(0)) + k) if int(n.group(0)) >= FIRST_NEW_FIG
                      else n.group(0), m.group(0))
    return re.sub(r"\bFigures?\s+\d+(?:\s*(?:,|and|to|&|\u2013|-)\s*\d+)*", nums, s)


def main():
    src, out = map(pathlib.Path, sys.argv[1:3])
    if out.resolve() == src.resolve():
        sys.exit("OUTPUT must differ from SOURCE.")
    zin = zipfile.ZipFile(src)
    xml = zin.read("word/document.xml").decode("utf-8")
    rels = zin.read("word/_rels/document.xml.rels").decode("utf-8")
    used.update(re.findall(r'(?:paraId|textId|anchorId|editId)="([0-9A-F]{8})"', xml))
    docpr = max(map(int, re.findall(r'<wp:docPr id="(\d+)"', xml))) + 1
    K = len(GUIDE)

    # ---- templates from the manuscript itself
    heading = find_para(xml, lambda s: s == "Development/Construction/Build Phase", last=True).group(0)
    lead = find_para(xml, lambda s: s.startswith("Technology Stack Diagram. The")).group(0)
    caption = find_para(xml, lambda s: s.startswith("Figure 76:")).group(0)
    bullet = find_para(xml, lambda s: s.startswith("The system shall allow tourists to keep")).group(0)
    app_d = xml.find(">APPENDIX D<")
    img_tpl = next(m.group(0) for m in re.finditer(r"<w:p[ >](?:(?!</w:p>).)*?<wp:inline.*?</w:p>", xml[app_d:], re.S))

    heading = heading.replace("<w:lastRenderedPageBreak/>", "")
    plain = re.sub(r"<w:r>(?:(?!</w:r>).)*?<w:b/>(?:(?!</w:r>).)*?</w:r>", "", lead, count=1, flags=re.S)
    step_ppr = ('<w:pPr><w:spacing w:after="0" w:line="360" w:lineRule="auto"/><w:ind w:left="720" w:hanging="360"/>'
                '<w:jc w:val="both"/><w:rPr><w:rFonts w:ascii="Times New Roman" w:eastAsia="Times New Roman" '
                'w:hAnsi="Times New Roman" w:cs="Times New Roman"/></w:rPr></w:pPr>')

    new_rels, media = [], {}

    def image(path, name):
        nonlocal docpr
        w, h = Image.open(path).size
        cy = int(IMG_H_IN * EMU)
        cx = int(cy * w / h)
        rid = f"rIdHBGuide{len(new_rels) + 1}"
        target = f"media/hb_guide_{name}.png"
        media["word/" + target] = path.read_bytes()
        new_rels.append(f'<Relationship Id="{rid}" Type="http://schemas.openxmlformats.org/officeDocument/'
                        f'2006/relationships/image" Target="{target}"/>')
        p = re.sub(r'<wp:extent cx="\d+" cy="\d+"/>', f'<wp:extent cx="{cx}" cy="{cy}"/>', img_tpl)
        p = re.sub(r'<a:ext cx="\d+" cy="\d+"/>', f'<a:ext cx="{cx}" cy="{cy}"/>', p)
        p = re.sub(r'r:embed="[^"]+"', f'r:embed="{rid}"', p)
        p = re.sub(r'<wp:docPr id="\d+" name="[^"]*"', f'<wp:docPr id="{docpr}" name="Picture {docpr}"', p)
        p = re.sub(r'<pic:cNvPr id="\d+" name="[^"]*"', f'<pic:cNvPr id="{docpr}" name="{name}.png"', p)
        p = re.sub(r'(wp14:(?:anchorId|editId))="[0-9A-F]{8}"', lambda m: f'{m.group(1)}="{hexid()}"', p)
        p = p.replace("<w:pPr>", "<w:pPr><w:keepNext/>", 1) if "<w:keepNext/>" not in p else p
        docpr += 1
        return fresh(p)

    def step(n, bold, rest):
        run = '<w:r><w:rPr><w:rFonts w:ascii="Times New Roman" w:eastAsia="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman"/>{b}</w:rPr><w:t xml:space="preserve">{t}</w:t></w:r>'
        return (f'<w:p>{step_ppr}' + run.format(b="<w:b/><w:bCs/>", t=html.escape(f"{n}.\t{bold} ", quote=False))
                + run.format(b="", t=html.escape(rest, quote=False)) + "</w:p>")

    block = [set_texts(fresh(heading), ["Implementation/Deployment Phase"]),
             set_texts(fresh(plain), [IMPLEMENTATION]),
             set_texts(fresh(lead), ["User Guide. ", USER_GUIDE])]
    lof_entries = []
    for i, (shot, title, bullets) in enumerate(GUIDE):
        n = FIRST_NEW_FIG + i
        path = SHOTS / f"{shot}.png"
        if not path.exists():
            sys.exit(f"missing screenshot {path}")
        block.append(image(path, f"guide_{n}_{shot.split('/')[-1]}"))
        block.append(set_texts(fresh(caption), [f"Figure {n}: ", title]))
        block += [set_texts(fresh(bullet), [b]) for b in bullets]
        lof_entries.append((n, title))
    block.append(set_texts(fresh(lead), ["Installation Guide. ", INSTALL]))
    block += [step(k + 1, b, r) for k, (b, r) in enumerate(STEPS)]
    new_block = "".join(block)

    # ---- insert after the Acceptance Testing table (before CHAPTER IV)
    ch4 = [m for m in paras(xml) if text_of(m.group(0)).strip() == "CHAPTER IV"][-1]
    at = ch4.start()
    before, after = xml[:at], xml[at:]

    # ---- shift later figure numbers (captions, references) in the body after the block
    after = T.sub(lambda m: m.group(1) + html.escape(shift_figures(html.unescape(m.group(2)), K), quote=False)
                  + m.group(3), after)
    # "Figure" and its number in separate runs
    runs = list(T.finditer(after))
    edits = []
    for a, b in zip(runs, runs[1:]):
        if re.search(r"\bFigures?\s*$", html.unescape(a.group(2))):
            mm = re.match(r"(\s*)(\d+)", b.group(2))
            if mm and int(mm.group(2)) >= FIRST_NEW_FIG:
                edits.append((b.start(2) + mm.start(2), b.start(2) + mm.end(2), str(int(mm.group(2)) + K)))
    for s, e, v in reversed(edits):
        after = after[:s] + v + after[e:]
    xml = before + new_block + after
    print(f"inserted {K} User Guide figures; split-run references shifted: {len(edits)}")

    # ---- List of Figures: renumber entries >= 77 and add the new ones after 76
    head = find_para(xml, lambda s: s.replace(" ", "").startswith("FigureNo."))
    end = xml.find("<w:sectPr", head.end())
    region = xml[head.end():end]
    first_num = lambda p: (re.match(r"\s*(\d+)\s*$", html.unescape(T.search(p).group(2))) if T.search(p) else None)
    out_parts, pos, renum, entry76 = [], 0, 0, None
    for m in paras(region):
        p = m.group(0)
        fm = first_num(p)
        if fm:
            n = int(fm.group(1))
            if n == 76:
                entry76 = p
            if n >= FIRST_NEW_FIG:
                t0 = T.search(p)
                p = p[:t0.start(2)] + t0.group(2).replace(fm.group(1), str(n + K), 1) + p[t0.end(2):]
                renum += 1
        out_parts.append(region[pos:m.start()] + p)
        pos = m.end()
        if fm and int(fm.group(1)) == 76:
            out_parts.append("".join(set_texts(fresh(entry76), [str(n), t, ""]) for n, t in lof_entries))
    out_parts.append(region[pos:])
    xml = xml[:head.end()] + "".join(out_parts) + xml[end:]
    print(f"List of Figures: renumbered {renum} entries, added {len(lof_entries)}")

    rels = rels.replace("</Relationships>", "".join(new_rels) + "</Relationships>")
    tmp = out.with_suffix(".tmp.docx")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename == "word/document.xml":
                data = xml.encode("utf-8")
            elif item.filename == "word/_rels/document.xml.rels":
                data = rels.encode("utf-8")
            else:
                data = zin.read(item.filename)
            zout.writestr(item, data)
        for name, data in media.items():
            zout.writestr(name, data)
    zin.close()
    shutil.move(tmp, out)
    print(f"Wrote {out}")


if __name__ == "__main__":
    main()
