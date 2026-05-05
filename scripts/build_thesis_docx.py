from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt


ROOT = Path(r"c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent")
RTF_PATH = ROOT / "Adis_Huqi_Diploma_Thesis_Draft.rtf"
OUT_PATH = ROOT / "Adis_Huqi_Diploma_Thesis_Fixed.docx"
LOGO_PATH = ROOT / "assets" / "images" / "wbu.png"
SCREENSHOTS = ROOT / "screenshots"

TITLE_EN = (
    "Design and Implementation of a Cross-Platform Event Ticketing System "
    "with Mobile Application and Web Administration Panel"
)
TITLE_SQ = (
    "Projektimi dhe Implementimi i një Sistemi Cross-Platform të Menaxhimit "
    "të Biletave për Evente me Aplikacion Mobile dhe Panel Web Administrimi"
)

ABSTRACT_SQ = [
    (
        "Ky punim diplome paraqet projektimin dhe implementimin e një sistemi "
        "cross-platform për menaxhimin e eventeve dhe biletave, i cili kombinon "
        "një aplikacion mobile për përdoruesit fundorë me një panel web "
        "administrimi për organizatorët dhe administratorët. Studimi trajton "
        "problemet më të zakonshme të mjediseve tradicionale dhe të fragmentuara "
        "të shitjes së biletave, përfshirë menaxhimin manual të rezervimeve, "
        "përditësimet jo të qëndrueshme të informacionit, mungesën e kontrollit "
        "të centralizuar administrativ, përvojën jo të mirë të përdoruesit dhe "
        "kufizimet për zgjerimin e shërbimit."
    ),
    (
        "Punimi përdor një qasje praktike të projektimit dhe implementimit të një "
        "zgjidhjeje full-stack. Aplikacioni mobile është zhvilluar me Flutter dhe "
        "Dart për të mundësuar ripërdorimin e kodit dhe një ndërfaqe të "
        "qëndrueshme në platforma të ndryshme. Backend-i është ndërtuar me "
        "Node.js dhe Express, ndërsa MySQL është përdorur si sistemi relacional i "
        "menaxhimit të databazës. Arkitektura ndjek një organizim modular që ndan "
        "logjikën e prezantimit, komunikimin përmes shërbimeve, routet, "
        "controller-at dhe konfigurimin e databazës."
    ),
    (
        "Rezultatet tregojnë se sistemi i implementuar mund të integrojë në një "
        "platformë të vetme funksione të rëndësishme si regjistrimi dhe hyrja e "
        "përdoruesve, autentikimi me JWT, shfletimi i eventeve, rezervimi i "
        "vendeve, menaxhimi i profilit, shfletimi i produkteve dhe logjika e "
        "shpërblimeve. Zgjidhja ofron kontroll të centralizuar administrativ dhe "
        "një bazë të qartë për menaxhimin e eventeve dhe rezervimeve."
    ),
    (
        "Punimi arrin në përfundimin se një arkitekturë modulare cross-platform, "
        "e ndërtuar me Flutter, Node.js, Express dhe MySQL, përbën një zgjidhje "
        "të përshtatshme dhe të zgjerueshme për domenin e event ticketing. "
        "Zhvillimet e ardhshme mund të përfshijnë pagesat online, validimin e "
        "biletave me QR code, njoftimet, panelet analitike dhe përmirësime të "
        "deployment-it."
    ),
]

KEYWORDS_EN = (
    "cross-platform application, event management, event ticketing, Flutter, "
    "mobile application, REST API, web administration panel"
)
KEYWORDS_SQ = (
    "aplikacion cross-platform, event management, Flutter, menaxhim eventesh, "
    "panel administrimi web, REST API, sistem biletash"
)


def run_powershell(script: str) -> str:
    result = subprocess.run(
        ["powershell", "-NoProfile", "-Command", script],
        capture_output=True,
        text=True,
        encoding="utf-8",
        check=True,
    )
    return result.stdout


def extract_rtf_paragraphs() -> list[str]:
    ps = rf"""
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Open('{RTF_PATH}')
$paras = @()
foreach ($p in $doc.Paragraphs) {{
  $t = $p.Range.Text -replace "`r", "" -replace "`a", ""
  $paras += $t.TrimEnd()
}}
$doc.Close()
$word.Quit()
$paras | ConvertTo-Json -Depth 2
"""
    raw = run_powershell(ps)
    paras = json.loads(raw)
    return [p for p in paras]


def add_field(paragraph, instruction: str) -> None:
    run = paragraph.add_run()
    fld_begin = OxmlElement("w:fldChar")
    fld_begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = instruction
    fld_sep = OxmlElement("w:fldChar")
    fld_sep.set(qn("w:fldCharType"), "separate")
    text = OxmlElement("w:t")
    text.text = " "
    fld_end = OxmlElement("w:fldChar")
    fld_end.set(qn("w:fldCharType"), "end")
    r_element = run._r
    r_element.append(fld_begin)
    r_element.append(instr)
    r_element.append(fld_sep)
    r_element.append(text)
    r_element.append(fld_end)


def set_default_font(document: Document) -> None:
    normal = document.styles["Normal"]
    normal.font.name = "Times New Roman"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    normal.font.size = Pt(12)
    pf = normal.paragraph_format
    pf.line_spacing = 1.5
    pf.space_after = Pt(0)
    pf.space_before = Pt(0)
    pf.first_line_indent = Cm(1)
    pf.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY


def ensure_style(document: Document, name: str, style_type=WD_STYLE_TYPE.PARAGRAPH):
    try:
        return document.styles[name]
    except KeyError:
        return document.styles.add_style(name, style_type)


def configure_styles(document: Document) -> None:
    for i in range(1, 4):
        style = document.styles[f"Heading {i}"]
        style.font.name = "Times New Roman"
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
        style.font.bold = True
        style.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT
        style.paragraph_format.left_indent = Cm(1)
        style.paragraph_format.first_line_indent = Cm(0)
        style.paragraph_format.line_spacing = 1.5
        style.paragraph_format.space_before = Pt(0)
        style.paragraph_format.space_after = Pt(0)

    h1 = document.styles["Heading 1"]
    h1.font.size = Pt(14)
    h1.font.all_caps = True
    h2 = document.styles["Heading 2"]
    h2.font.size = Pt(12)
    h3 = document.styles["Heading 3"]
    h3.font.size = Pt(12)

    for style_name, size, bold, caps, align in [
        ("Centered Title", 14, True, False, WD_ALIGN_PARAGRAPH.CENTER),
        ("Cover Center", 14, False, False, WD_ALIGN_PARAGRAPH.CENTER),
        ("Cover Title", 16, True, True, WD_ALIGN_PARAGRAPH.CENTER),
        ("Figure Caption", 10, False, False, WD_ALIGN_PARAGRAPH.CENTER),
        ("Table Caption", 10, False, False, WD_ALIGN_PARAGRAPH.LEFT),
        ("Figure Placeholder", 11, False, False, WD_ALIGN_PARAGRAPH.CENTER),
        ("Abbrev Entry", 12, False, False, WD_ALIGN_PARAGRAPH.LEFT),
    ]:
        style = ensure_style(document, style_name)
        style.font.name = "Times New Roman"
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
        style.font.size = Pt(size)
        style.font.bold = bold
        style.font.all_caps = caps
        style.font.italic = style_name == "Figure Placeholder"
        style.paragraph_format.alignment = align
        style.paragraph_format.first_line_indent = Cm(0)
        style.paragraph_format.left_indent = Cm(0 if style_name != "Table Caption" else 1)
        style.paragraph_format.line_spacing = 1.5 if size >= 11 else 1.0
        style.paragraph_format.space_before = Pt(0)
        style.paragraph_format.space_after = Pt(0)


def apply_margins(document: Document) -> None:
    for section in document.sections:
        section.top_margin = Cm(2.5)
        section.bottom_margin = Cm(2.5)
        section.left_margin = Cm(2.5)
        section.right_margin = Cm(2.5)


def add_centered(document: Document, text: str, style: str = "Centered Title"):
    p = document.add_paragraph(style=style)
    p.add_run(text)
    return p


def add_cover_page(document: Document, with_logo: bool) -> None:
    if with_logo and LOGO_PATH.exists():
        p = document.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.first_line_indent = Cm(0)
        p.add_run().add_picture(str(LOGO_PATH), width=Cm(3.5))

    for text in [
        "WESTERN BALKANS UNIVERSITY",
        "FACULTY OF ECONOMICS, TECHNOLOGY AND INNOVATION",
        "PROGRAM OF SOFTWARE ENGINEERING",
        "",
        "BACHELOR DIPLOMA THESIS",
        "",
    ]:
        if text:
            add_centered(document, text, "Cover Center")
        else:
            document.add_paragraph("")

    add_centered(document, TITLE_EN.upper(), "Cover Title")
    document.add_paragraph("")
    p = add_centered(document, "Adis Huqi", "Cover Center")
    p.runs[0].bold = True
    add_centered(document, "SOFTWARE ENGINEERING", "Cover Center")
    document.add_paragraph("")
    add_centered(document, "Tirane, 2026", "Cover Center")


def add_inner_cover(document: Document) -> None:
    for text in [
        "WESTERN BALKANS UNIVERSITY",
        "FACULTY OF ECONOMICS, TECHNOLOGY AND INNOVATION",
        "PROGRAM OF SOFTWARE ENGINEERING",
        "",
    ]:
        if text:
            add_centered(document, text, "Cover Center")
        else:
            document.add_paragraph("")
    add_centered(document, TITLE_EN.upper(), "Cover Title")
    document.add_paragraph("")
    p = add_centered(document, "Adis Huqi", "Cover Center")
    p.runs[0].bold = True
    add_centered(document, "SOFTWARE ENGINEERING", "Cover Center")
    document.add_paragraph("")
    add_centered(document, "Thesis Advisor", "Cover Center")
    p = add_centered(document, "Dr. Carlo Ciulla", "Cover Center")
    p.runs[0].bold = True
    document.add_paragraph("")
    add_centered(document, "Tirane, 2026", "Cover Center")


def add_approval_page(document: Document) -> None:
    add_centered(document, "APPROVAL PAGE")
    document.add_paragraph("")
    for line in [
        "Student Name & Surname: Adis Huqi",
        "Faculty: Faculty of Economics, Technology and Innovation",
        "Department / Program: Software Engineering",
        f"Thesis Title: {TITLE_EN}",
        "Date of Defense: ____________________",
        "",
        "I certify that this final work satisfies all the requirements for the relevant diploma thesis degree.",
        "",
        "____________________________",
        "Head of Department",
        "",
        "This is to certify that I have read this final work and that in my opinion it is fully adequate in scope and quality as a diploma thesis.",
        "",
        "____________________________",
        "Supervisor",
        "",
        "Examination Committee Members",
        "1. ____________________________",
        "2. ____________________________",
        "3. ____________________________",
    ]:
        p = document.add_paragraph()
        p.paragraph_format.first_line_indent = Cm(0)
        p.add_run(line)


def add_declaration_page(document: Document) -> None:
    add_centered(document, "DECLARATION")
    document.add_paragraph(
        "I declare that this thesis is my own work, that I have not had any unethical "
        "behavior infringing patent rights and copyright at any stage from the planning "
        "to the writing of the thesis, that I have obtained all the information in this "
        "thesis within academic and ethical rules, and that I have cited all the "
        "information and comments used in this thesis."
    )
    document.add_paragraph("Date: 25 March 2026")
    document.add_paragraph("")
    document.add_paragraph("Signature")
    document.add_paragraph("Adis Huqi")


def add_acknowledgement_page(document: Document) -> None:
    add_centered(document, "ACKNOWLEDGEMENT")
    for text in [
        "I would like to express my sincere gratitude to my supervisor, Dr. Carlo Ciulla, for his guidance, constructive feedback, and support throughout the development of this thesis.",
        "I also thank the academic staff of Western Balkans University and the Software Engineering program for the knowledge and support provided during my studies.",
        "Finally, I am grateful to my family and friends for their encouragement, patience, and continued support during the preparation of this work.",
    ]:
        document.add_paragraph(text)


def add_heading(document: Document, text: str, level: int = 1):
    p = document.add_paragraph(style=f"Heading {level}")
    p.add_run(text)
    return p


def add_front_heading(document: Document, text: str):
    p = document.add_paragraph(style="Heading 1")
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.left_indent = Cm(0)
    p.paragraph_format.first_line_indent = Cm(0)
    p.add_run(text)
    return p


def add_abstract_page(document: Document, heading: str, title: str, paragraphs: list[str], keywords_label: str, keywords: str):
    add_front_heading(document, heading)
    title_p = document.add_paragraph()
    title_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title_p.paragraph_format.first_line_indent = Cm(0)
    run = title_p.add_run(title)
    run.bold = True
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(12)
    for text in paragraphs:
        document.add_paragraph(text)
    kp = document.add_paragraph()
    kp.paragraph_format.first_line_indent = Cm(0)
    r1 = kp.add_run(f"{keywords_label}: ")
    r1.bold = True
    kp.add_run(keywords)


def add_toc_page(document: Document, title: str, instruction: str):
    add_front_heading(document, title)
    p = document.add_paragraph()
    p.paragraph_format.first_line_indent = Cm(0)
    add_field(p, instruction)


def normalize_text(text: str) -> str:
    text = text.replace("Academic Year: 2025???2026", "Academic Year: 2025-2026")
    text = text.replace("organizer???s", "organizer's")
    text = text.replace("t???iu", "t'iu")
    return re.sub(r"\s+", " ", text).strip()


def find_index_by_prefix(paragraphs: list[str], prefix: str) -> int:
    for idx, paragraph in enumerate(paragraphs):
        if normalize_text(paragraph).startswith(prefix):
            return idx
    raise ValueError(f"Prefix not found: {prefix}")


def collect_nonempty(paragraphs: list[str], start_text: str, end_text: str | None) -> list[str]:
    start = find_index_by_prefix(paragraphs, start_text)
    end = find_index_by_prefix(paragraphs, end_text) if end_text else len(paragraphs)
    return [normalize_text(p) for p in paragraphs[start:end] if p.strip()]


def parse_table(lines: list[str]) -> list[list[str]]:
    rows = []
    for line in lines:
        if set(line.replace("|", "").replace("-", "").replace(" ", "")) == set():
            continue
        parts = [c.strip() for c in line.strip().strip("|").split("|")]
        if parts:
            rows.append(parts)
    return rows


def add_table(document: Document, caption: str, rows: list[list[str]]) -> None:
    cap = document.add_paragraph(style="Table Caption")
    cap.add_run(caption)
    table = document.add_table(rows=len(rows), cols=len(rows[0]))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.style = "Table Grid"
    for r_idx, row in enumerate(rows):
        for c_idx, value in enumerate(row):
            cell = table.cell(r_idx, c_idx)
            cell.text = value
            for p in cell.paragraphs:
                p.paragraph_format.first_line_indent = Cm(0)
                p.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.CENTER if r_idx == 0 else WD_ALIGN_PARAGRAPH.LEFT
                for run in p.runs:
                    run.font.name = "Times New Roman"
                    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
                    run.font.size = Pt(10)
                    if r_idx == 0:
                        run.bold = True
    document.add_paragraph("")


def add_figure(document: Document, caption: str, image_name: str | None, placeholder: str | None = None) -> None:
    if image_name:
        image_path = SCREENSHOTS / image_name
        if image_path.exists():
            p = document.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.first_line_indent = Cm(0)
            p.add_run().add_picture(str(image_path), width=Cm(13.5))
    if placeholder:
        p = document.add_paragraph(style="Figure Placeholder")
        p.add_run(placeholder)
    cp = document.add_paragraph(style="Figure Caption")
    cp.add_run(caption)
    document.add_paragraph("")


def add_reference(document: Document, text: str) -> None:
    p = document.add_paragraph()
    pf = p.paragraph_format
    pf.left_indent = Cm(1)
    pf.first_line_indent = Cm(-1)
    pf.line_spacing = 1.5
    p.add_run(text)


def process_body_lines(document: Document, lines: list[str]) -> None:
    i = 0
    while i < len(lines):
        line = normalize_text(lines[i])
        if not line:
            i += 1
            continue

        if line.startswith("###"):
            add_heading(document, line.replace("###", "").strip(), 2)
            i += 1
            continue

        if re.match(r"^\d+\.\d+(\.\d+)?\.\s", line):
            level = 3 if line.count(".") >= 3 else 2
            add_heading(document, line, level)
            i += 1
            continue

        if line.startswith("Figure "):
            next_line = normalize_text(lines[i + 1]) if i + 1 < len(lines) else ""
            image_name = None
            placeholder = None
            if next_line.startswith("*Insert"):
                m = re.search(r"screenshots/([^`]+)`?", next_line)
                if m:
                    image_name = m.group(1)
                else:
                    placeholder = next_line.replace("*", "")
                i += 1
            if not image_name and not placeholder:
                placeholder = "Figure source not available in the project folder."
            add_figure(document, line, image_name, placeholder)
            i += 1
            continue

        if line.startswith("Table "):
            table_lines = []
            j = i + 1
            while j < len(lines):
                candidate = lines[j].rstrip()
                if candidate.strip().startswith("|"):
                    table_lines.append(candidate)
                    j += 1
                    continue
                break
            if table_lines:
                add_table(document, line, parse_table(table_lines))
                i = j
                continue

        if line.startswith("- "):
            p = document.add_paragraph(style="List Bullet")
            p.paragraph_format.first_line_indent = Cm(0)
            p.add_run(line[2:].rstrip(","))
            i += 1
            continue

        if line.startswith("*Insert"):
            p = document.add_paragraph(style="Figure Placeholder")
            p.add_run(line.replace("*", ""))
            i += 1
            continue

        document.add_paragraph(line)
        i += 1


def update_word_fields_and_pagination(docx_path: Path) -> None:
    ps = rf"""
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Open('{docx_path}')
foreach ($section in $doc.Sections) {{
  $section.PageSetup.TopMargin = $word.CentimetersToPoints(2.5)
  $section.PageSetup.BottomMargin = $word.CentimetersToPoints(2.5)
  $section.PageSetup.LeftMargin = $word.CentimetersToPoints(2.5)
  $section.PageSetup.RightMargin = $word.CentimetersToPoints(2.5)
}}
if ($doc.Sections.Count -ge 2) {{
  $doc.Sections.Item(2).Headers.Item(1).LinkToPrevious = $false
  $doc.Sections.Item(2).Footers.Item(1).LinkToPrevious = $false
  $doc.Sections.Item(2).Footers.Item(1).PageNumbers.RestartNumberingAtSection = $true
  $doc.Sections.Item(2).Footers.Item(1).PageNumbers.StartingNumber = 1
  $doc.Sections.Item(2).Footers.Item(1).PageNumbers.NumberStyle = 2
  $doc.Sections.Item(2).Footers.Item(1).PageNumbers.Add(1) | Out-Null
}}
if ($doc.Sections.Count -ge 3) {{
  $doc.Sections.Item(3).Headers.Item(1).LinkToPrevious = $false
  $doc.Sections.Item(3).Footers.Item(1).LinkToPrevious = $false
  $doc.Sections.Item(3).Footers.Item(1).PageNumbers.RestartNumberingAtSection = $true
  $doc.Sections.Item(3).Footers.Item(1).PageNumbers.StartingNumber = 1
  $doc.Sections.Item(3).Footers.Item(1).PageNumbers.NumberStyle = 0
  $doc.Sections.Item(3).Footers.Item(1).PageNumbers.Add(1) | Out-Null
}}
foreach ($field in $doc.Fields) {{ $field.Update() | Out-Null }}
foreach ($toc in $doc.TablesOfContents) {{ $toc.Update() | Out-Null }}
$doc.Save()
$doc.Close()
$word.Quit()
"""
    run_powershell(ps)


def build_document() -> None:
    paragraphs = extract_rtf_paragraphs()

    intro_chunk = collect_nonempty(
        paragraphs,
        "The increasing digitalization of social, cultural, educational, and entertainment activities has significantly changed the way events are organized, promoted, and consumed.",
        "Event management is a multidisciplinary domain that involves the planning, promotion, administration, and execution of events such as concerts, conferences, sports activities, cultural festivals, educational sessions, and entertainment gatherings.",
    )
    general_info_chunk = collect_nonempty(
        paragraphs,
        "Event management is a multidisciplinary domain that involves the planning, promotion, administration, and execution of events such as concerts, conferences, sports activities, cultural festivals, educational sessions, and entertainment gatherings.",
        "The project was developed using an iterative and Agile-oriented process. Instead of attempting to build the whole system in one phase, the work was divided into modules that reflect the main practical needs of the platform. These modules included authentication, event browsing, event details, seat reservation, merchandise, rewards, profile management, and administration. Each module was implemented, refined, and functionally verified before moving to additional components.",
    )
    materials_chunk = collect_nonempty(
        paragraphs,
        "The project was developed using an iterative and Agile-oriented process. Instead of attempting to build the whole system in one phase, the work was divided into modules that reflect the main practical needs of the platform. These modules included authentication, event browsing, event details, seat reservation, merchandise, rewards, profile management, and administration. Each module was implemented, refined, and functionally verified before moving to additional components.",
        "The final result of this thesis is a working event ticketing platform that integrates a mobile client, backend services, and relational data storage in one coherent architecture. The platform demonstrates how user-oriented event interaction and administrator-oriented platform control can be connected through the same backend and data layer.",
    )
    results_chunk = collect_nonempty(
        paragraphs,
        "The final result of this thesis is a working event ticketing platform that integrates a mobile client, backend services, and relational data storage in one coherent architecture. The platform demonstrates how user-oriented event interaction and administrator-oriented platform control can be connected through the same backend and data layer.",
        "The implemented system demonstrates that a unified cross-platform architecture can successfully combine user-facing and administration-oriented responsibilities within the event ticketing domain. One of the strongest aspects of the project is the integration of multiple related business functions in a single platform. Instead of limiting the system to simple ticket reservation, the software includes event discovery, seating logic, profile management, rewards, products, and administration.",
    )
    discussion_chunk = collect_nonempty(
        paragraphs,
        "The implemented system demonstrates that a unified cross-platform architecture can successfully combine user-facing and administration-oriented responsibilities within the event ticketing domain. One of the strongest aspects of the project is the integration of multiple related business functions in a single platform. Instead of limiting the system to simple ticket reservation, the software includes event discovery, seating logic, profile management, rewards, products, and administration.",
        "This thesis presented the design and implementation of a cross-platform event ticketing system that integrates a mobile application, a backend API, a relational database, and a web-oriented administration environment. The resulting platform demonstrates that a modular architecture can successfully support event browsing, reservation workflows, profile management, merchandise-related browsing, reward interaction, and administrative control inside one coherent software system.",
    )
    conclusion_chunk = collect_nonempty(
        paragraphs,
        "This thesis presented the design and implementation of a cross-platform event ticketing system that integrates a mobile application, a backend API, a relational database, and a web-oriented administration environment. The resulting platform demonstrates that a modular architecture can successfully support event browsing, reservation workflows, profile management, merchandise-related browsing, reward interaction, and administrative control inside one coherent software system.",
        "Rafati Niya, S., Bachmann, S., Brasser, C., Bucher, M., Spielmann, N., and Stiller, B. (2022). *DeTi: A decentralized ticketing management platform*. Journal of Network and Systems Management, 30, 62.",
    )
    reference_chunk = collect_nonempty(
        paragraphs,
        "Rafati Niya, S., Bachmann, S., Brasser, C., Bucher, M., Spielmann, N., and Stiller, B. (2022). *DeTi: A decentralized ticketing management platform*. Journal of Network and Systems Management, 30, 62.",
        "Appendix-1. Outer cover formatted according to university template",
    )
    appendix_chunk = collect_nonempty(
        paragraphs,
        "Appendix-1. Outer cover formatted according to university template",
        None,
    )

    document = Document()
    set_default_font(document)
    configure_styles(document)
    apply_margins(document)

    add_cover_page(document, with_logo=True)
    document.add_page_break()
    add_inner_cover(document)
    document.add_page_break()
    add_approval_page(document)
    document.add_page_break()
    add_declaration_page(document)
    document.add_page_break()
    add_acknowledgement_page(document)

    document.add_section(WD_SECTION.NEW_PAGE)

    add_abstract_page(document, "ABSTRAKT", TITLE_SQ, ABSTRACT_SQ, "Fjalët kyçe", KEYWORDS_SQ)
    document.add_page_break()

    english_abstract = [
        "This thesis presents the design and implementation of a cross-platform event ticketing system that combines a mobile application for end users with a web administration panel for organizers and administrators. The study addresses common problems found in traditional and fragmented ticket-selling environments, including manual reservation handling, inconsistent information updates, the absence of centralized administrative control, poor user experience, and limited opportunities for service expansion.",
        "The work applies a practical full-stack design and implementation approach. The mobile application is developed using Flutter and Dart in order to support code reuse and interface consistency across platforms. The backend is built with Node.js and Express, while MySQL is used as the relational database management system. The solution follows a modular organization that separates presentation logic, service communication, routing, controller logic, and database configuration.",
        "The results show that the implemented system integrates user registration and login, JWT-based authentication, event discovery, event details, seat reservation, profile management, product browsing, reward interaction, and centralized administrative control into one coherent platform.",
        "The thesis concludes that a modular cross-platform architecture based on Flutter, Node.js, Express, and MySQL provides a practical and extensible foundation for the event ticketing domain. Future extensions may include online payments, QR-code ticket validation, notifications, analytics dashboards, and deployment improvements.",
    ]
    add_abstract_page(document, "ABSTRACT", TITLE_EN, english_abstract, "Keywords", KEYWORDS_EN)
    document.add_page_break()

    add_toc_page(document, "CONTENTS", 'TOC \\o "1-3" \\h \\z \\u')
    document.add_page_break()
    add_toc_page(document, "SYMBOLS AND ABBREVIATIONS INDEX", 'TOC \\h \\z \\t "Abbrev Entry,1"')
    for entry in [
        "API : Application Programming Interface",
        "CRUD : Create, Read, Update, Delete",
        "ER : Entity Relationship",
        "HTTP : Hypertext Transfer Protocol",
        "JWT : JSON Web Token",
        "MVC : Model View Controller",
        "REST : Representational State Transfer",
        "UI : User Interface",
        "UX : User Experience",
    ]:
        p = document.add_paragraph(style="Abbrev Entry")
        p.paragraph_format.first_line_indent = Cm(0)
        p.add_run(entry)
    document.add_page_break()
    add_toc_page(document, "INDEX OF FIGURES", 'TOC \\h \\z \\t "Figure Caption,1"')
    document.add_page_break()
    add_toc_page(document, "INDEX OF TABLES", 'TOC \\h \\z \\t "Table Caption,1"')

    document.add_section(WD_SECTION.NEW_PAGE)

    add_heading(document, "1. INTRODUCTION", 1)
    process_body_lines(document, intro_chunk)
    document.add_page_break()

    add_heading(document, "2. GENERAL INFORMATION", 1)
    process_body_lines(document, general_info_chunk)
    document.add_page_break()

    add_heading(document, "3. MATERIALS AND METHODS", 1)
    process_body_lines(document, materials_chunk)
    document.add_page_break()

    add_heading(document, "4. RESULTS", 1)
    process_body_lines(document, results_chunk)
    document.add_page_break()

    add_heading(document, "5. DISCUSSION", 1)
    process_body_lines(document, discussion_chunk)
    document.add_page_break()

    add_heading(document, "6. CONCLUSION AND FUTURE PERSPECTIVES", 1)
    process_body_lines(document, conclusion_chunk)
    document.add_page_break()

    add_heading(document, "7. REFERENCES", 1)
    for ref in sorted(reference_chunk, key=lambda x: x.lower()):
        add_reference(document, ref.replace("*", ""))
    document.add_page_break()

    add_heading(document, "8. APPENDIXES", 1)
    for app in appendix_chunk:
        document.add_paragraph(app.replace("*", ""))

    apply_margins(document)
    document.save(str(OUT_PATH))
    update_word_fields_and_pagination(OUT_PATH)


if __name__ == "__main__":
    build_document()
