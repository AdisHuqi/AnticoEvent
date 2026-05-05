from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt
from docx.text.paragraph import Paragraph
from pathlib import Path
import re


SRC = Path("Adis_Huqi_Diploma_Thesis_Figures_Enhanced.docx")
OUT = Path("Adis_Huqi_Diploma_Thesis_Figures_Compact.docx")
CODE_DIR = Path("assets/images/Word doc/Code")


UI_COMPACT = {
    "4.13": ("Login screen for role-aware platform access", "Figure 4.13 illustrates the authentication entry point for users and administrators. It validates submitted credentials and directs the session to the correct workspace, making it the first protection layer for booking, checkout, bidding, profile, and admin functions."),
    "4.14": ("Registration screen for account creation and validation", "Figure 4.14 presents the account creation form. It gathers required identity data and validates the submission before registration, ensuring that later reservations, orders, rewards, reviews, and support records can be linked to a reliable user account."),
    "4.15": ("Guest landing page for limited platform exploration", "Figure 4.15 demonstrates the browsing state available to guest visitors. The page supports exploration without permitting protected actions, balancing easy access for new visitors with transactional control for booking, checkout, bidding, and reviews."),
    "4.16": ("General guest restriction message for protected actions", "Figure 4.16 displays the shared restriction message for guest-only limitations. It explains why an action cannot continue and guides the visitor toward sign-in, keeping protected workflows clear and consistent across modules."),
    "4.17": ("Guest restriction message for auction bidding", "Figure 4.17 presents the restriction applied to anonymous bidding. Since bids affect competitive pricing and accountability, the system requires authentication before allowing a bid to be submitted."),
    "4.18": ("Guest restriction message for event checkout and booking", "Figure 4.18 demonstrates the restriction applied to guest checkout. Reservations must be linked to verified accounts so that seat ownership, attendance, and later review eligibility remain traceable."),
    "4.19": ("Guest profile state with sign-in guidance", "Figure 4.19 displays the limited guest profile state. It previews the personal workspace while withholding account-specific records such as bookings, orders, rewards, and verified reviews until the visitor signs in."),
    "4.20": ("Guest wheel outcome and retry limitation", "Figure 4.20 illustrates the restricted wheel result for guest sessions. This prevents anonymous reward farming and keeps persistent benefits connected to registered accounts."),
    "4.21": ("Event discovery screen with filtering controls", "Figure 4.21 presents the event discovery page with filtering options. It helps users browse available events efficiently and forms the main path from platform entry to event details and booking."),
    "4.22": ("Festival detail screen with ticket-type selection", "Figure 4.22 demonstrates the event detail page for festival booking. It presents event information and ticket choices so users can understand pricing and eligibility before checkout."),
    "4.23": ("Daily wheel reward screen for gamified engagement", "Figure 4.23 displays the daily wheel reward module. It encourages repeated visits by giving eligible users a controlled reward interaction connected to their authenticated account."),
    "4.24": ("Landing page after a successful daily wheel spin", "Figure 4.24 presents the post-spin landing state. It shows that the reward result is integrated into the current session, allowing the user to continue using the platform with updated reward context."),
    "4.25": ("Authenticated landing page with reward-aware session state", "Figure 4.25 illustrates the signed-in landing experience. It combines event discovery, account context, rewards, and navigation into a single active session view."),
    "4.26": ("Coin and reward inventory screen", "Figure 4.26 displays the coin and reward inventory. It makes the gamification system actionable by showing balances, available rewards, and benefits that may later affect checkout or booking."),
    "4.27": ("Event checkout screen with reward-based ticket rules", "Figure 4.27 presents the event checkout stage where rewards can affect ticket rules or price. The screen validates selections before completing the reservation, protecting both pricing accuracy and booking integrity."),
    "4.28": ("Cinema seat-selection screen with row-based booking", "Figure 4.28 illustrates row-based cinema booking. Users select exact seats, review the chosen positions, and continue to checkout while the system tracks availability and reserved-seat state."),
    "4.29": ("Stadium section and seat-selection screen", "Figure 4.29 demonstrates large-venue booking. The interface first shows stadium sections and then supports detailed seat selection, making complex seating layouts easier to navigate."),
    "4.30": ("AnticoShop merchandise catalog interface", "Figure 4.30 presents the merchandise catalog. It extends the platform beyond ticketing by allowing users to browse products inside the same environment used for events and rewards."),
    "4.31": ("Product detail screen with purchase options and reviews", "Figure 4.31 displays the product detail page. It combines product information, options, stock state, and reviews so users can evaluate an item before adding it to cart or ordering."),
    "4.32": ("Product checkout screen with an applied discount reward", "Figure 4.32 demonstrates checkout with a reward discount. The total is recalculated after reward application, showing how earned benefits become operational during merchandise purchasing."),
    "4.33": ("Order-history screen for product lifecycle tracking", "Figure 4.33 presents the order-history area. It allows users to inspect product order status and continue with lifecycle actions such as receipt confirmation or issue reporting."),
    "4.34": ("Product issue-ticket creation screen", "Figure 4.34 illustrates the issue-ticket workflow for product orders. It connects a support request to a specific order, allowing administrators to respond through the internal ticket system."),
    "4.35": ("Verified review workflow for products and events", "Figure 4.35 displays the verified review workflow. Reviews are tied to purchases or attended events, improving feedback reliability and reducing unsupported public comments."),
    "4.36": ("Auction browsing and bidding screen", "Figure 4.36 presents the auction module. Authenticated users can inspect auction details and submit bids, adding a competitive commerce model that requires validation and user accountability."),
    "4.37": ("New-user profile with minimal activity history", "Figure 4.37 illustrates the profile state for a new account. The screen remains structured even when bookings, orders, rewards, or reviews have not yet been created."),
    "4.38": ("Filled user profile with accumulated activity", "Figure 4.38 presents a populated profile workspace. It shows how the same screen becomes a personal dashboard as bookings, rewards, attendance, and account activity accumulate."),
    "4.39": ("Unified profile view with bookings and product orders", "Figure 4.39 demonstrates the unified profile history. Event bookings and product orders are presented together so the user can review platform activity from one workspace."),
    "4.40": ("User notification and message inbox", "Figure 4.40 displays the internal notification inbox. It keeps support replies and system messages traceable inside the user account rather than relying on external communication."),
    "4.41": ("Admin dashboard overview", "Figure 4.41 presents the administrative dashboard. It gives authorized users a central entry point for managing events, products, users, reservations, reviews, rewards, and tickets."),
    "4.42": ("Admin event-management screen", "Figure 4.42 illustrates event maintenance for administrators. The screen supports inspection, editing, and deletion of event records used by discovery and booking workflows."),
    "4.43": ("Admin create-event form", "Figure 4.43 presents the event creation form. It captures event attributes such as title, date, venue, capacity, ticket type, and pricing so booking data remains accurate."),
    "4.44": ("Admin product-management screen", "Figure 4.44 demonstrates product catalog maintenance. Administrators can update merchandise records that directly affect shop browsing, stock state, and checkout behavior."),
    "4.45": ("Admin create-product form", "Figure 4.45 displays the product creation form. It validates product details required for catalog presentation, product detail pages, ordering, and stock control."),
    "4.46": ("Admin reservation-management screen", "Figure 4.46 presents reservation oversight. Administrators can inspect and update reservation records that affect seat availability, attendance, and later review eligibility."),
    "4.47": ("Admin review-moderation screen", "Figure 4.47 illustrates review moderation. Administrators can manage visibility and remove inappropriate content, preserving the quality of verified feedback."),
    "4.48": ("Admin reward-management screen", "Figure 4.48 displays reward catalog management. This module lets administrators maintain reward definitions that influence coins, redemption, discounts, and user engagement."),
    "4.49": ("Admin user-management screen", "Figure 4.49 presents account maintenance. Since many records are user-linked, administrators need controlled tools for inspecting and updating user information."),
    "4.50": ("Admin ticket response and closure screen", "Figure 4.50 demonstrates the support-ticket response workflow. Administrators can answer issue reports and close tickets, completing the internal post-sale support process."),
}


CODE_FILES = {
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


CODE_EXPLANATIONS = {
    "4.13": "The related code handles credential submission, backend authentication, and role-aware navigation after a successful login.",
    "4.14": "The related code validates registration fields before creating the account through the backend authentication service.",
    "4.15": "The related code starts the limited guest session and redirects the visitor into the browsing interface.",
    "4.16": "The related code centralizes the guest restriction dialog so protected actions use consistent feedback.",
    "4.17": "The related code blocks bid submission for guests before the auction request reaches the backend.",
    "4.18": "The related code prevents anonymous booking and requires authentication before reservation completion.",
    "4.19": "The related code renders the limited profile state when the current session belongs to a guest visitor.",
    "4.20": "The related code applies the restricted guest wheel outcome and prevents persistent anonymous rewards.",
    "4.21": "The related code loads event data from the backend and prepares it for filtered display.",
    "4.22": "The related code builds the event detail flow and prepares ticket-specific checkout behavior.",
    "4.23": "The related code performs the wheel spin request and updates reward state from the backend response.",
    "4.24": "The related code connects the completed spin result with the current landing-session state.",
    "4.25": "The related code combines authentication, reward, cart, and notification state in the signed-in home view.",
    "4.26": "The related code manages coin balance, reward loading, redemption, and inventory actions.",
    "4.27": "The related code validates reward conditions before finalizing ticket checkout.",
    "4.28": "The related code tracks selected cinema seats and reserved-seat availability.",
    "4.29": "The related code manages stadium section selection, seat drill-down, and checkout preparation.",
    "4.30": "The related code builds the product grid and connects catalog data with cart behavior.",
    "4.31": "The related code coordinates product details, purchase options, and review eligibility.",
    "4.32": "The related code recalculates checkout totals after an eligible reward is applied.",
    "4.33": "The related code loads user orders and supports order lifecycle actions.",
    "4.34": "The related code opens and submits a product issue ticket connected to a specific order.",
    "4.35": "The related code verifies review eligibility before accepting user feedback.",
    "4.36": "The related code validates and submits auction bids through protected backend routes.",
    "4.37": "The related code renders empty profile sections when the account has limited history.",
    "4.38": "The related code refreshes user-linked collections and presents accumulated activity.",
    "4.39": "The related code combines bookings, product orders, rewards, and review state in the profile.",
    "4.40": "The related code retrieves and lists notifications for the current user.",
    "4.41": "The related code builds role-protected navigation tiles for the admin workspace.",
    "4.42": "The related code loads events and provides edit or delete actions for administrators.",
    "4.43": "The related code submits validated event data to protected event-management endpoints.",
    "4.44": "The related code loads product records and provides catalog maintenance actions.",
    "4.45": "The related code submits validated product fields for creation or update.",
    "4.46": "The related code updates reservation status and supports administrative reservation correction.",
    "4.47": "The related code moderates review visibility and supports review deletion.",
    "4.48": "The related code loads reward definitions and supports reward-management actions.",
    "4.49": "The related code opens user-edit controls for account maintenance.",
    "4.50": "The related code opens the admin reply dialog and submits ticket status updates.",
}


def set_para_text(paragraph, text):
    for child in list(paragraph._p):
        if child.tag != qn("w:pPr"):
            paragraph._p.remove(child)
    paragraph.add_run(text)


def insert_after(paragraph, text=None):
    new_p = OxmlElement("w:p")
    paragraph._p.addnext(new_p)
    new_para = Paragraph(new_p, paragraph._parent)
    new_para.style = paragraph.style
    if text:
        new_para.add_run(text)
    return new_para


def compact_paragraph(paragraph, font_size=9, center=False, keep_next=False):
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(0)
    fmt.space_after = Pt(2)
    fmt.line_spacing = 1.0
    fmt.keep_together = True
    fmt.keep_with_next = keep_next
    if center:
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for run in paragraph.runs:
        run.font.size = Pt(font_size)


def is_image_paragraph(paragraph):
    return bool(paragraph._p.xpath(".//w:drawing"))


def scale_image_paragraph(paragraph, max_width_in, max_height_in):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    compact_paragraph(paragraph, font_size=9, center=True, keep_next=True)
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


def add_picture_to_paragraph(paragraph, image_path, max_width=4.25, max_height=2.35):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    run.add_picture(str(image_path), width=Inches(max_width))
    scale_image_paragraph(paragraph, max_width, max_height)


def first_empty_or_implementation_after(doc, start_index):
    if start_index < len(doc.paragraphs):
        paragraph = doc.paragraphs[start_index]
        if paragraph.text.strip().startswith("Implementation note."):
            set_para_text(paragraph, "")
            return paragraph
    return insert_after(doc.paragraphs[start_index - 1])


def main():
    doc = Document(SRC)

    # Compact all existing image paragraphs in the figure chapter area only.
    for i, paragraph in enumerate(doc.paragraphs):
        if i >= 218 and is_image_paragraph(paragraph):
            scale_image_paragraph(paragraph, 4.35, 2.55)

    i = 0
    while i < len(doc.paragraphs):
        paragraph = doc.paragraphs[i]
        match = re.match(r"^Figure\s+(4\.(?:1[3-9]|[2-4][0-9]|50))\.", paragraph.text.strip())
        if not match:
            i += 1
            continue

        number = match.group(1)
        if number not in UI_COMPACT:
            i += 1
            continue

        title, explanation = UI_COMPACT[number]
        set_para_text(paragraph, f"Figure {number}. {title}")
        compact_paragraph(paragraph, font_size=9, center=True, keep_next=True)

        if i + 1 < len(doc.paragraphs):
            set_para_text(doc.paragraphs[i + 1], explanation)
            compact_paragraph(doc.paragraphs[i + 1], font_size=9, keep_next=True)

        code_name = CODE_FILES.get(number)
        code_path = CODE_DIR / code_name if code_name else None
        if code_path and code_path.exists():
            code_image_para = first_empty_or_implementation_after(doc, i + 2)
            add_picture_to_paragraph(code_image_para, code_path, max_width=4.35, max_height=2.25)
            code_caption = insert_after(
                code_image_para,
                f"Related source code for Figure {number}. Implementation excerpt for {title.lower()}.",
            )
            compact_paragraph(code_caption, font_size=8.5, center=True, keep_next=True)
            code_explanation = insert_after(code_caption, CODE_EXPLANATIONS[number])
            compact_paragraph(code_explanation, font_size=8.5, keep_next=False)
            i += 4
        else:
            if i + 2 < len(doc.paragraphs) and doc.paragraphs[i + 2].text.strip().startswith("Implementation note."):
                compact_paragraph(doc.paragraphs[i + 2], font_size=8.5)
            i += 3

    # Compact earlier figure captions/explanations without adding code blocks.
    for i, paragraph in enumerate(doc.paragraphs):
        text = paragraph.text.strip()
        if i >= 218 and re.match(r"^Figure\s+(3\.\d|4\.(?:[1-9]|1[0-2]))\.", text):
            compact_paragraph(paragraph, font_size=9, center=True, keep_next=True)
            if i + 1 < len(doc.paragraphs) and doc.paragraphs[i + 1].text.strip().startswith("Figure"):
                compact_paragraph(doc.paragraphs[i + 1], font_size=9)

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
