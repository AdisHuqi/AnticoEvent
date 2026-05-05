from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt
from docx.text.paragraph import Paragraph
from pathlib import Path
import re


SRC = Path("Adis_Huqi_Diploma_Thesis_Figures_Enhanced.docx")
OUT = Path("Adis_Huqi_Diploma_Thesis_Figures_Locked.docx")
UI_DIR = Path("assets/images/Word doc/UI")
CODE_DIR = Path("assets/images/Word doc/Code")


UI_FILES = {
    "4.1": "loginpage.png",
    "4.2": "singup.png",
    "4.3": "event page.png",
    "4.4": "profile with orders .png",
    "4.5": "coins page.png",
    "4.6": "product details.png",
    "4.7": "cinema seat seletion.png",
    "4.8": "admin dashboard.png",
    "4.13": "loginpage.png",
    "4.14": "singup.png",
    "4.15": "guest landing page.png",
    "4.16": "guest limitation.png",
    "4.17": "guest limitation bidding.png",
    "4.18": "guest limitation bookign seats.png",
    "4.19": "guestprofile.png",
    "4.20": "guesttryagain.png",
    "4.21": "event page.png",
    "4.22": "festival detail page.png",
    "4.23": "wheel page.png",
    "4.24": "loginlandingafterspin.png",
    "4.25": "loginuserlandingpagewheelreward.png",
    "4.26": "coins page.png",
    "4.27": "event checkout.png",
    "4.28": "cinema seat seletion.png",
    "4.29": "stadium seat picking.png",
    "4.30": "anticoshop.png",
    "4.31": "product details.png",
    "4.32": "product checkout page with discount.png",
    "4.33": "how my order works.png",
    "4.34": "open ticket for products if any issue.png",
    "4.35": "how reviews work.png",
    "4.36": "bidding products.png",
    "4.37": "user blank profile.png",
    "4.38": "user profile filled.png",
    "4.39": "profile with orders .png",
    "4.40": "msg notifiaction for user.png",
    "4.41": "admin dashboard.png",
    "4.42": "manageevents.png",
    "4.43": "createevent.png",
    "4.44": "manageproducts.png",
    "4.45": "create product.png",
    "4.46": "manage reservations.png",
    "4.47": "manage reviews.png",
    "4.48": "manage rewards.png",
    "4.49": "manage users.png",
    "4.50": "admin tickets opne cllosed reply.png",
}


CODE_FILES = {
    "4.1": "landingpage.png",
    "4.2": "singup.png",
    "4.3": "event page.png",
    "4.4": "profile with orders.png",
    "4.5": "coins page.png",
    "4.6": "product details.png",
    "4.7": "cinema seat selection.png",
    "4.8": "admin dashboard.png",
    "4.13": "landingpage.png",
    "4.14": "singup.png",
    "4.15": "guestlandingpage.png",
    "4.16": "guest limitation.png",
    "4.17": "guest limitation bidding.png",
    "4.18": "guest limiation booking seats.png",
    "4.19": "guestprofile.png",
    "4.20": "guesttryagain.png",
    "4.21": "event page.png",
    "4.22": "festival detail page.png",
    "4.23": "wheel page.png",
    "4.24": "loginlandingafterspin.png",
    "4.25": "loginuserlandingpagewheelreward.png",
    "4.26": "coins page.png",
    "4.27": "event checkout.png",
    "4.28": "cinema seat selection.png",
    "4.29": "stadium seat picking.png",
    "4.30": "anticoshop.png",
    "4.31": "product details.png",
    "4.32": "product checkout page with discount.png",
    "4.33": "how my order works.png",
    "4.34": "open ticket for products if any issue.png",
    "4.35": "how reviews work.png",
    "4.36": "bidding products.png",
    "4.37": "user blank profile.png",
    "4.38": "user profile filled .png",
    "4.39": "profile with orders.png",
    "4.40": "msg notification for user.png",
    "4.41": "admin dashboard.png",
    "4.42": "managevents.png",
    "4.43": "create event.png",
    "4.44": "manageproduct.png",
    "4.45": "create product.png",
    "4.46": "manage reservations.png",
    "4.47": "managereviews.png",
    "4.48": "manage rewards.png",
    "4.49": "manage users.png",
    "4.50": "admin ticket open cllosed reply.png",
}


CODE_NOTES = {
    "4.1": "Implementation note. The related code validates credentials and routes authenticated sessions according to the detected role.",
    "4.2": "Implementation note. The related code validates registration fields before submitting account data to the backend service.",
    "4.3": "Implementation note. The related code retrieves event records and prepares them for display in the discovery interface.",
    "4.4": "Implementation note. The related code aggregates bookings, orders, rewards, and profile data in one user workspace.",
    "4.5": "Implementation note. The related code coordinates coin balance, reward loading, and redemption behavior.",
    "4.6": "Implementation note. The related code connects product details with purchase options, stock state, and review eligibility.",
    "4.7": "Implementation note. The related code tracks selected cinema seats and reserved-seat availability before checkout.",
    "4.8": "Implementation note. The related code protects the administration workspace and routes administrators to management modules.",
    "4.13": "Implementation note. The related code handles credential submission, backend authentication, and role-aware navigation.",
    "4.14": "Implementation note. The related code validates the registration form before creating the user account.",
    "4.15": "Implementation note. The related code creates a limited guest session and redirects the visitor into the browsing interface.",
    "4.16": "Implementation note. The related code centralizes guest restriction feedback for protected user actions.",
    "4.17": "Implementation note. The related code blocks anonymous bid submission before the auction request reaches the backend.",
    "4.18": "Implementation note. The related code prevents anonymous reservation completion and requires authenticated booking.",
    "4.19": "Implementation note. The related code renders the limited profile state for a guest session.",
    "4.20": "Implementation note. The related code applies restricted wheel outcomes so persistent rewards remain account-based.",
    "4.21": "Implementation note. The related code loads event data and applies filters before rendering the list.",
    "4.22": "Implementation note. The related code prepares event-specific ticket options and checkout behavior.",
    "4.23": "Implementation note. The related code performs the wheel spin request and updates reward state from the backend response.",
    "4.24": "Implementation note. The related code connects the completed wheel result with the current landing-session state.",
    "4.25": "Implementation note. The related code combines authentication, rewards, cart, and notification state in the home view.",
    "4.26": "Implementation note. The related code manages coin balance, reward redemption, and user reward inventory.",
    "4.27": "Implementation note. The related code validates reward conditions before finalizing event checkout.",
    "4.28": "Implementation note. The related code coordinates selected, reserved, VIP, and available cinema seats.",
    "4.29": "Implementation note. The related code manages stadium section selection, seat drill-down, and checkout preparation.",
    "4.30": "Implementation note. The related code builds the product grid and connects catalog data with cart behavior.",
    "4.31": "Implementation note. The related code coordinates product details, purchase options, and review eligibility.",
    "4.32": "Implementation note. The related code recalculates merchandise checkout totals after reward application.",
    "4.33": "Implementation note. The related code loads user orders and supports order lifecycle actions.",
    "4.34": "Implementation note. The related code opens and submits a product issue ticket connected to an order.",
    "4.35": "Implementation note. The related code verifies review eligibility before accepting feedback.",
    "4.36": "Implementation note. The related code validates and submits auction bids through protected backend routes.",
    "4.37": "Implementation note. The related code renders empty profile sections for accounts with limited activity.",
    "4.38": "Implementation note. The related code refreshes user-linked records and presents accumulated profile activity.",
    "4.39": "Implementation note. The related code combines bookings, product orders, rewards, and review state in the profile.",
    "4.40": "Implementation note. The related code retrieves and lists notifications for the current user.",
    "4.41": "Implementation note. The related code builds protected navigation tiles for the administration workspace.",
    "4.42": "Implementation note. The related code loads events and provides edit or delete actions for administrators.",
    "4.43": "Implementation note. The related code submits validated event data to protected event-management endpoints.",
    "4.44": "Implementation note. The related code loads product records and provides catalog maintenance actions.",
    "4.45": "Implementation note. The related code submits validated product fields for creation or update.",
    "4.46": "Implementation note. The related code updates reservation status and supports administrative correction.",
    "4.47": "Implementation note. The related code moderates review visibility and supports review deletion.",
    "4.48": "Implementation note. The related code loads reward definitions and supports reward-management actions.",
    "4.49": "Implementation note. The related code opens user-edit controls for account maintenance.",
    "4.50": "Implementation note. The related code opens the admin ticket reply dialog and submits status updates.",
}


def is_image(paragraph):
    return bool(paragraph._p.xpath(".//w:drawing"))


def set_text(paragraph, text):
    for child in list(paragraph._p):
        if child.tag != qn("w:pPr"):
            paragraph._p.remove(child)
    paragraph.add_run(text)


def insert_before(paragraph, text=None):
    new_p = OxmlElement("w:p")
    paragraph._p.addprevious(new_p)
    new_para = Paragraph(new_p, paragraph._parent)
    new_para.style = paragraph.style
    if text:
        new_para.add_run(text)
    return new_para


def insert_after(paragraph, text=None):
    new_p = OxmlElement("w:p")
    paragraph._p.addnext(new_p)
    new_para = Paragraph(new_p, paragraph._parent)
    new_para.style = paragraph.style
    if text:
        new_para.add_run(text)
    return new_para


def format_text(paragraph, size=12, align=None, keep_next=False):
    paragraph.alignment = align if align is not None else WD_ALIGN_PARAGRAPH.LEFT
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(0)
    fmt.space_after = Pt(6)
    fmt.line_spacing = 1.0
    fmt.keep_together = True
    fmt.keep_with_next = keep_next
    fmt.widow_control = True
    for run in paragraph.runs:
        run.font.name = "Times New Roman"
        run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
        run.font.size = Pt(size)


def scale_inline_images(paragraph, max_width_in, max_height_in):
    max_w = Inches(max_width_in)
    max_h = Inches(max_height_in)
    for inline in paragraph._p.xpath(".//wp:inline"):
        extent = inline.find(qn("wp:extent"))
        if extent is None:
            continue
        cx = int(extent.get("cx"))
        cy = int(extent.get("cy"))
        if cx <= 0 or cy <= 0:
            continue
        ratio = min(max_w / cx, max_h / cy, 1.0)
        new_cx = int(cx * ratio)
        new_cy = int(cy * ratio)
        extent.set("cx", str(new_cx))
        extent.set("cy", str(new_cy))
        for pic_ext in inline.xpath(".//pic:spPr/a:xfrm/a:ext"):
            pic_ext.set("cx", str(new_cx))
            pic_ext.set("cy", str(new_cy))


def format_image(paragraph, max_width=4.1, max_height=2.0, keep_next=True):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(0)
    fmt.space_after = Pt(4)
    fmt.line_spacing = 1.0
    fmt.keep_together = True
    fmt.keep_with_next = keep_next
    scale_inline_images(paragraph, max_width, max_height)


def add_picture(paragraph, image_path, max_width=4.1, max_height=2.0):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    paragraph.add_run().add_picture(str(image_path), width=Inches(max_width))
    format_image(paragraph, max_width=max_width, max_height=max_height)


def caption_number(paragraph):
    if "\t" in paragraph.text:
        return None
    match = re.match(r"^Figure\s+(4\.(?:[1-8]|1[3-9]|[2-4][0-9]|50))\.", paragraph.text.strip())
    return match.group(1) if match else None


def previous_nonempty(doc, index):
    j = index - 1
    while j >= 0:
        if doc.paragraphs[j].text.strip() or is_image(doc.paragraphs[j]):
            return doc.paragraphs[j]
        j -= 1
    return None


def find_next_implementation(doc, caption_index):
    j = caption_index + 1
    while j < len(doc.paragraphs):
        text = doc.paragraphs[j].text.strip()
        if re.match(r"^Figure\s+\d+\.\d+\.", text) or is_image(doc.paragraphs[j]):
            return None
        if text.startswith("Implementation note."):
            return doc.paragraphs[j]
        j += 1
    return None


def main():
    doc = Document(SRC)

    i = 0
    while i < len(doc.paragraphs):
        paragraph = doc.paragraphs[i]
        number = caption_number(paragraph)
        if not number:
            i += 1
            continue

        # Ensure a UI screenshot exists immediately before the caption block.
        prev = previous_nonempty(doc, i)
        if not (prev is not None and is_image(prev)):
            ui_path = UI_DIR / UI_FILES[number]
            if ui_path.exists():
                img_para = insert_before(paragraph)
                add_picture(img_para, ui_path, max_width=4.0, max_height=1.9)
                i += 1
                paragraph = doc.paragraphs[i]
        else:
            format_image(prev, max_width=4.0, max_height=1.9)

        format_text(paragraph, size=11, align=WD_ALIGN_PARAGRAPH.CENTER, keep_next=True)

        explanation = doc.paragraphs[i + 1] if i + 1 < len(doc.paragraphs) else None
        if explanation is not None and explanation.text.strip().startswith(f"Figure {number}"):
            format_text(explanation, size=12, align=WD_ALIGN_PARAGRAPH.LEFT, keep_next=True)

        impl = find_next_implementation(doc, i)
        if impl is None:
            anchor = explanation if explanation is not None else paragraph
            impl = insert_after(anchor, "")

        # Replace the implementation note paragraph with the code screenshot, then
        # add a compact code caption and a normal-sized implementation note.
        code_path = CODE_DIR / CODE_FILES[number]
        if code_path.exists():
            caption_title = paragraph.text.strip().split(". ", 1)[1]
            set_text(impl, "")
            add_picture(impl, code_path, max_width=4.1, max_height=1.95)
            code_caption = insert_after(
                impl,
                f"Related source code for Figure {number}. Implementation excerpt for {caption_title.lower()}.",
            )
            format_text(code_caption, size=11, align=WD_ALIGN_PARAGRAPH.CENTER, keep_next=True)
            code_note = insert_after(code_caption, CODE_NOTES[number])
            format_text(code_note, size=12, align=WD_ALIGN_PARAGRAPH.LEFT, keep_next=False)

        i += 1

    # Format all remaining figure-section images and text without changing content.
    for idx, paragraph in enumerate(doc.paragraphs):
        if idx >= 218 and is_image(paragraph):
            format_image(paragraph, max_width=4.0, max_height=1.9)
        text = paragraph.text.strip()
        if idx >= 218 and re.match(r"^Figure\s+\d+\.\d+\.", text):
            format_text(paragraph, size=11, align=WD_ALIGN_PARAGRAPH.CENTER, keep_next=True)
        elif idx >= 218 and (text.startswith("Implementation note.") or text.startswith("The related code")):
            format_text(paragraph, size=12, align=WD_ALIGN_PARAGRAPH.LEFT, keep_next=False)

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
