from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt


DOC_PATH = Path(r"c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent\Adis_Huqi_Thesis_Introduction_Only.docx")
IMG_DIR = Path(r"c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent\assets\images\word doc")
SECTION_HEADING = "1.1. Application Screens and Explanations"
IMAGE_WIDTH = Inches(2.05)
IMAGE_HEIGHT = Inches(4.30)
INTRO_TEXT = (
    "The following figures present the final application screens. Each figure is placed with "
    "its caption below the image and an extended explanatory paragraph immediately after the "
    "caption, in accordance with the thesis formatting guideline."
)

FIGURES = [
    ("loginpage.png", "Figure 1.1. Login screen", "Figure 1.1 shows the login screen of AnticoEvent. This interface is the main authentication entry point, where the user submits credentials and the system verifies them before opening a protected session. The screen is important because it separates standard users, administrators, and guest access paths, which means the next screens depend on the role selected here. In practical terms, this page starts the full application workflow because event booking, rewards, orders, reviews, and administration all require the correct identity state."),
    ("singup.png", "Figure 1.2. Registration screen", "Figure 1.2 presents the registration screen. Through this page, a new user creates an account by entering the required personal data, confirming the password, and completing the first step needed to access the protected functions of the platform. The registration flow is significant because it transforms a visitor into a persistent user whose bookings, orders, coins, and review history can be stored and managed over time. It also supports data consistency because the platform depends on valid user records before ticket purchases and profile-based actions can occur."),
    ("guest landing page.png", "Figure 1.3. Guest landing page", "Figure 1.3 presents the landing page shown to a guest user. It allows visitors to explore the platform, browse available content, and understand the scope of the application without creating an account immediately. At the same time, the interface preserves business rules by keeping sensitive or transactional operations reserved for authenticated users. This screen is useful from a usability perspective because it gives the user a preview of the platform while still protecting reservations, rewards, and purchase-related data."),
    ("guest limitation.png", "Figure 1.4. General guest restriction message", "Figure 1.4 illustrates the restriction message shown to a guest when a protected action is attempted. Instead of failing silently, the application explains that the operation requires authentication and therefore guides the user toward the correct next step. This behavior is important because it keeps the interface understandable and reduces confusion when a guest reaches a feature that depends on stored identity data. It also reflects an intentional access-control design in which restrictions are communicated clearly rather than hidden."),
    ("guest limitation bidding.png", "Figure 1.5. Guest restriction on auction bidding", "Figure 1.5 shows how the system blocks a guest user from submitting a bid in the auction module. In this flow, the application must ensure that every offer comes from an identifiable account so that bidding history remains trustworthy and traceable. If anonymous bidding were allowed, price competition could be manipulated without accountability and the feature would lose practical value. For that reason, the screenshot documents both a visible interface state and an important business rule of the platform."),
    ("guest limitation bookign seats.png", "Figure 1.6. Guest restriction on event checkout", "Figure 1.6 presents the restriction applied when a guest tries to continue with ticket booking. The application requires authentication at this point so that the reservation, seat ownership, payment-related logic, and later attendance history remain tied to a real account. This is especially important in seat-based booking because the system needs a stable owner for every reserved place. The figure therefore demonstrates how the platform protects booking integrity before the checkout process is allowed to continue."),
    ("guestprofile.png", "Figure 1.7. Guest profile state", "Figure 1.7 documents the profile screen shown in guest mode. The structure of the personal workspace is visible, but the data-heavy areas remain limited because a guest session does not own stored bookings, rewards, or verified history. This design helps the user understand what the full profile will contain after registration while still respecting the fact that no persistent account data exists yet. The screenshot is important because it shows how the same application adapts its behavior according to the current authorization level."),
    ("guesttryagain.png", "Figure 1.8. Guest wheel result and retry limitation", "Figure 1.8 shows the wheel result returned to a guest user. The restricted outcome prevents the reward system from being abused through anonymous or disposable sessions and encourages proper account registration before real benefits are granted. From a system-design perspective, this rule protects the internal reward economy by avoiding repeated guest claims that cannot be meaningfully tracked. The figure therefore connects a simple visual result with a broader retention and anti-abuse strategy."),
    ("loginlandingafterspin.png", "Figure 1.9. Landing page after a successful daily spin", "Figure 1.9 presents the user landing page immediately after the daily reward wheel has been used. This state is important because it shows that the reward interaction is not isolated, but instead feeds back into the rest of the session and changes what the user can do next. In practical terms, the user returns to the main application flow with updated reward-related context, which strengthens the sense of continuity between gamification and functional features. The figure demonstrates how the final version links engagement mechanics with normal platform usage."),
    ("loginuserlandingpagewheelreward.png", "Figure 1.10. Authenticated landing page with reward-aware session state", "Figure 1.10 documents the main landing page for an authenticated user. At this stage, the interface combines identity, rewards, event discovery, and navigation in one coherent starting point for the rest of the application flow. This screen is important because it acts as the central hub from which the user can move to events, shopping, profile history, or administrative areas depending on role. It also reflects the final integrated architecture of the project, where multiple modules share the same active session state."),
    ("wheel page.png", "Figure 1.11. Daily wheel reward screen", "Figure 1.11 shows the daily wheel feature used to strengthen engagement in the final version of the project. The user can spin once per day and receive a reward that later becomes meaningful in other areas of the application, such as discounts or accumulated benefit tracking. This mechanism adds a retention layer to the platform because it gives users a reason to return even when they are not immediately buying a ticket or product. The screenshot is therefore relevant not only as a visual feature, but also as part of the wider user-engagement strategy."),
    ("coins page.png", "Figure 1.12. Coin and reward inventory screen", "Figure 1.12 presents the reward and coin management screen. Through this page, the user can inspect the current balance, review the available rewards, and understand how earned benefits can be redeemed or applied later. This is important because the reward system becomes operational only when the user can track and use the accumulated value in a transparent way. The figure demonstrates how the application turns abstract reward points into a concrete, manageable part of the platform."),
    ("event page.png", "Figure 1.13. Event discovery screen with filters", "Figure 1.13 shows the event discovery page of the application. Through this screen, users can browse the available event list, inspect the presented content, and navigate according to the categories and scopes supported by the final version. This stage is central to the ticketing journey because every later booking action begins with event selection and exploration. The screen also reflects the shift from a simple prototype to a more complete platform in which events are organized and presented through a structured browsing experience."),
    ("festival detail page.png", "Figure 1.14. Festival detail and ticket-type selection screen", "Figure 1.14 documents the detailed event page for a festival-type event. The screen combines descriptive event information with ticket selection logic and therefore acts as the transition point between browsing and actual booking. Here the user moves from general interest to a more precise decision by checking details, ticket options, and event-specific conditions. This figure is important because it shows how the application prepares the user for a more controlled reservation flow rather than treating all events as identical items."),
    ("event checkout.png", "Figure 1.15. Event checkout with reward-based ticket rules", "Figure 1.15 shows the event checkout stage. At this point, the selected ticket options, pricing rules, and any applicable reward benefits are assembled into one confirmation step before the reservation is completed. This screen is especially significant because it connects several business rules at once, including seat choice, ticket eligibility, and the possible application of user benefits. It therefore represents the moment where the interface must turn user choices into a consistent and valid booking record."),
    ("cinema seat seletion.png", "Figure 1.16. Cinema seat selection screen", "Figure 1.16 presents the cinema-specific seat selection screen. The user can choose concrete seats from the visual layout, which makes the booking process more realistic than a system based only on ticket quantity. This screen matters because reservation quality depends on showing which seats are available, occupied, or selected before the booking is finalized. The figure also demonstrates that the final version supports specialized booking flows instead of relying on one generic ticket screen for every venue type."),
    ("stadium seat picking.png", "Figure 1.17. Stadium section and seat selection screen", "Figure 1.17 documents the stadium booking flow. In large venues, the user first needs a broader understanding of sections and spatial organization before selecting the exact place, which makes this screen structurally different from smaller venue booking. The interface therefore supports navigation from a high-level venue map toward a more specific seating decision. This figure is important because it shows that the platform can adapt booking logic to different event environments rather than treating all seating layouts in the same way."),
    ("anticoshop.png", "Figure 1.18. AnticoShop merchandise catalog", "Figure 1.18 shows the merchandise area of the platform. This part of the system extends the project beyond ticket booking and demonstrates how a product catalog can operate inside the same application architecture and user account. The user can browse items, compare available products, and continue toward detailed product pages without leaving the broader AnticoEvent environment. As a result, the figure highlights one of the major expansions of the final version, namely the integration of commerce features alongside event management."),
    ("product details.png", "Figure 1.19. Product detail screen with purchase options and reviews", "Figure 1.19 presents the detailed view for a product listed in AnticoShop. The user can inspect item information, available options, and related feedback before deciding whether to continue with the purchase. This is important because a realistic shopping flow depends on more than a catalog image; it requires deeper product context and decision-support information. The screenshot therefore documents the point where merchandise browsing turns into an informed purchase choice."),
    ("product checkout page with discount.png", "Figure 1.20. Product checkout page with an applied discount reward", "Figure 1.20 documents the product checkout page when a reward-based discount is active. In this stage, the application recalculates the order using reward logic so that the final total reflects the benefit earned elsewhere in the system. This is significant because it proves that rewards affect real transactional behavior rather than serving only as a visual add-on. The figure also shows how the commerce module is connected to the user-engagement mechanics introduced in the final version."),
    ("how my order works.png", "Figure 1.21. Order-history and order-lifecycle screen", "Figure 1.21 shows the order-history area available to the user after purchasing merchandise. The platform keeps the order visible after checkout so that the user can inspect status, follow the lifecycle of the purchase, and understand what happens after the payment-related step. This is important because a complete commerce flow includes post-purchase management rather than ending the process immediately after an order is created. The figure therefore documents continuity between checkout, delivery-related status, and later profile activity."),
    ("open ticket for products if any issue.png", "Figure 1.22. Issue-ticket creation for a product order", "Figure 1.22 presents the ticketing path used when a user reports a problem with a product order. This screen is valuable because it creates a structured after-sales support process and gives the user a clear method for raising an issue without leaving the application. Instead of relying on informal communication, the platform records the case as part of the managed system workflow. The figure therefore shows how commerce, support, and administrative follow-up are connected in the final solution."),
    ("how reviews work.png", "Figure 1.23. Verified review workflow for products and events", "Figure 1.23 shows the review logic used in the final version of the application. Feedback is connected to real order or attendance history, which improves the credibility of the comments displayed inside the platform and reduces the risk of uncontrolled or fake submissions. This matters because reviews influence later user decisions and therefore need a stronger trust basis than open anonymous comments. The figure documents how the application connects opinion sharing to verifiable participation in the system."),
    ("bidding products.png", "Figure 1.24. Auction browsing and bidding screen", "Figure 1.24 documents the auction module. Through this interface, users can inspect active auction items, observe the competitive sales model, and submit bids when they satisfy the access requirements of the platform. This screen is important because it introduces a second merchandise flow that is different from standard direct checkout. The screenshot therefore represents a broader system capability in which commerce is not limited to fixed-price transactions."),
    ("user blank profile.png", "Figure 1.25. New-user profile with minimal activity history", "Figure 1.25 presents the profile screen when the account has not yet accumulated much activity. The interface still shows the structure of the personal workspace, but it does so in a way that makes the empty state understandable rather than confusing. This is useful because a newly registered user needs to see what types of information will later appear, even before bookings, orders, or rewards exist. The figure demonstrates how the application remains informative and organized at the earliest stage of account usage."),
    ("user profile filled.png", "Figure 1.26. Filled user profile with accumulated activity", "Figure 1.26 shows the same profile area after the user has interacted more extensively with the system. As the account gathers bookings, rewards, reviews, and history, the screen becomes a more personalized control center rather than a mostly empty template. This screenshot is important because it illustrates the long-term value of maintaining user-linked data across several modules of the application. It also shows how the final version turns profile management into a real summary of platform activity."),
    ("profile with orders .png", "Figure 1.27. Profile view with bookings and product orders", "Figure 1.27 documents the unified profile workspace containing both event and product activity. This aggregation is important because it allows the user to manage several parts of the platform from one consistent personal area instead of moving through unrelated sections. The screen shows how booking history, merchandise orders, and account-related information can coexist inside the same account view. This figure therefore reflects the integrated design philosophy of the overall project."),
    ("msg notifiaction for user.png", "Figure 1.28. User notification and message inbox", "Figure 1.28 presents the in-app message and notification area. It supports communication between the platform and the user by keeping updates, support replies, and important information inside the application itself rather than depending only on external channels. This is important because order issues, ticket responses, and status changes need a visible and traceable communication path. The figure shows how the final version improves operational continuity by embedding messaging into the user workflow."),
    ("admin dashboard.png", "Figure 1.29. Admin dashboard overview", "Figure 1.29 shows the main dashboard used by administrators. This screen serves as the operational control center from which the administrative user can reach the major maintenance areas of the system, including events, products, rewards, users, and support. The dashboard is important because the final version would be difficult to manage without a centralized workspace for high-level control. The figure therefore represents the administrative counterpart to the user-facing home flow."),
    ("manageevents.png", "Figure 1.30. Admin event-management screen", "Figure 1.30 documents the event-management interface available in the administrative workspace. It is through this screen that the published event data can be monitored, edited, and maintained over time as the platform evolves. This function is essential because event booking depends on accurate titles, dates, prices, and other live records rather than hard-coded examples. The figure shows the practical maintenance layer behind the user-facing event discovery process."),
    ("createevent.png", "Figure 1.31. Admin create-event form", "Figure 1.31 presents the administrative form used to create or edit an event. This page is essential because it defines the structured data that later becomes visible in the user-facing event discovery and booking flow. The administrator enters and updates the key attributes that determine how an event behaves inside the system. The screenshot therefore demonstrates how the platform supports real content management instead of relying only on preloaded event samples."),
    ("manageproducts.png", "Figure 1.32. Product management screen", "Figure 1.32 presents the administrative merchandise-management page. Through this interface, administrators can supervise the product catalog and keep the store synchronized with the data shown to end users. This is important because the shopping experience depends on accurate stock, pricing, and product availability information. The figure reveals the operational side of the AnticoShop module and its dependence on active backend management."),
    ("create product.png", "Figure 1.33. Product creation form", "Figure 1.33 documents the product-creation and editing form. This screen supports the maintenance of title, price, stock, category, and other information needed for a functioning commerce module inside the application. The form is important because it gives administrators direct control over the item data that later appears in the catalog and checkout process. In this way, the screenshot links backend content preparation with the quality of the user-facing shopping workflow."),
    ("manage reservations.png", "Figure 1.34. Reservation management screen", "Figure 1.34 shows the reservation-management interface used by administrators. It allows the supervision and correction of booking records when operational changes, support actions, or conflict resolution become necessary. This is important because ticketing systems must be able to manage reservations after they are created, not only at the moment of purchase. The figure therefore documents the control layer that supports stable booking operations over time."),
    ("manage reviews.png", "Figure 1.35. Review moderation screen", "Figure 1.35 presents the review-moderation area. This screen supports administrative control over visible user feedback after reviews have been submitted through the verified review flow. Moderation is significant because even verified comments may still require oversight in order to preserve clarity, relevance, and platform quality. The figure demonstrates how user-generated content remains part of a controlled and managed system."),
    ("manage rewards.png", "Figure 1.36. Reward management screen", "Figure 1.36 shows the reward-management page used by administrators. It is through this interface that the reward catalog of the platform can be created, updated, and aligned with the user-facing reward economy. This is important because the wheel, coins, and discounts need a configurable management layer behind them in order to remain coherent and useful. The figure therefore documents the administrative logic that supports the engagement mechanisms seen on the user side."),
    ("manage users.png", "Figure 1.37. User management screen", "Figure 1.37 documents the user-management page in the administrative workspace. This screen supports the maintenance of registered accounts and reflects the larger amount of user-linked data stored in the final version of the system. User administration matters because bookings, rewards, orders, and review history all depend on stable identity records. The figure shows how the platform provides direct oversight of the user base as part of normal operations."),
    ("admin tickets opne cllosed reply.png", "Figure 1.38. Support-ticket management screen", "Figure 1.38 presents the administrative support-ticket workflow. It demonstrates how issue tickets can be reviewed, answered, and closed inside the same platform rather than being handled through an external support process. This is important because the final version includes post-purchase and post-order support as a real operational requirement, not just as a conceptual idea. The figure therefore closes the introduction walkthrough by showing how the system manages problems after the original user action has already been completed."),
]


def delete_paragraph(paragraph):
    element = paragraph._element
    parent = element.getparent()
    if parent is not None:
        parent.remove(element)


def set_run_font(run, size=12, bold=None):
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold


def set_paragraph_flag(paragraph, flag_name, enabled):
    p_pr = paragraph._element.get_or_add_pPr()
    existing = p_pr.find(qn(f"w:{flag_name}"))
    if enabled:
        if existing is None:
            p_pr.append(OxmlElement(f"w:{flag_name}"))
    elif existing is not None:
        p_pr.remove(existing)


def format_heading(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
    paragraph.paragraph_format.line_spacing = 1.5
    paragraph.paragraph_format.space_before = Pt(0)
    paragraph.paragraph_format.space_after = Pt(0)
    paragraph.paragraph_format.first_line_indent = Pt(0)
    for run in paragraph.runs:
        set_run_font(run, size=12, bold=True)


def format_intro(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    paragraph.paragraph_format.line_spacing = 1.5
    paragraph.paragraph_format.space_before = Pt(0)
    paragraph.paragraph_format.space_after = Pt(0)
    set_paragraph_flag(paragraph, "keepNext", True)
    for run in paragraph.runs:
        set_run_font(run, size=12)


def format_caption(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    paragraph.paragraph_format.line_spacing = 1.0
    paragraph.paragraph_format.space_before = Pt(0)
    paragraph.paragraph_format.space_after = Pt(0)
    paragraph.paragraph_format.first_line_indent = Pt(0)
    set_paragraph_flag(paragraph, "keepNext", True)
    set_paragraph_flag(paragraph, "keepLines", True)
    for run in paragraph.runs:
        set_run_font(run, size=10)


def format_explanation(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    paragraph.paragraph_format.line_spacing = 1.5
    paragraph.paragraph_format.space_before = Pt(0)
    paragraph.paragraph_format.space_after = Pt(0)
    set_paragraph_flag(paragraph, "keepLines", True)
    for run in paragraph.runs:
        set_run_font(run, size=12)


def format_image_paragraph(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    paragraph.paragraph_format.line_spacing = 1.0
    paragraph.paragraph_format.space_before = Pt(0)
    paragraph.paragraph_format.space_after = Pt(0)
    paragraph.paragraph_format.first_line_indent = Pt(0)
    set_paragraph_flag(paragraph, "keepNext", True)
    set_paragraph_flag(paragraph, "keepLines", True)


def rebuild_section(document):
    start_idx = next(i for i, p in enumerate(document.paragraphs) if p.text.strip() == SECTION_HEADING)

    for paragraph in list(document.paragraphs)[start_idx:]:
        delete_paragraph(paragraph)

    heading = document.add_paragraph(SECTION_HEADING)
    format_heading(heading)

    intro = document.add_paragraph(INTRO_TEXT)
    format_intro(intro)

    for filename, caption, explanation in FIGURES:
        image_path = IMG_DIR / filename
        if not image_path.exists():
            raise FileNotFoundError(image_path)

        image_paragraph = document.add_paragraph()
        format_image_paragraph(image_paragraph)
        image_paragraph.add_run().add_picture(str(image_path), width=IMAGE_WIDTH, height=IMAGE_HEIGHT)

        caption_paragraph = document.add_paragraph(caption)
        format_caption(caption_paragraph)

        explanation_paragraph = document.add_paragraph(explanation)
        format_explanation(explanation_paragraph)


def main():
    document = Document(DOC_PATH)
    rebuild_section(document)
    document.save(DOC_PATH)
    print(f"Updated {DOC_PATH.name}")
    print(f"Paragraphs: {len(document.paragraphs)}")
    print(f"Inline shapes: {len(document.inline_shapes)}")


if __name__ == "__main__":
    main()
