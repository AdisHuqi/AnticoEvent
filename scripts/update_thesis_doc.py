from datetime import datetime
from pathlib import Path
from shutil import copy2

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt

DOC_PATH = Path(r"c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent\Adis_Huqi_Diploma_Thesis_Fixed.docx")
IMG_DIR = Path(r"c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent\assets\images\word doc")


def delete_paragraph(paragraph):
    element = paragraph._element
    parent = element.getparent()
    if parent is not None:
        parent.remove(element)


def set_run_font(run, size=12, bold=None):
    run.font.name = 'Times New Roman'
    run._element.rPr.rFonts.set(qn('w:eastAsia'), 'Times New Roman')
    run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold


def style_paragraph(paragraph, align=WD_ALIGN_PARAGRAPH.JUSTIFY, size=12):
    paragraph.alignment = align
    paragraph.paragraph_format.line_spacing = 1.5
    for run in paragraph.runs:
        set_run_font(run, size=size)


def insert_text_before(anchor, text='', style='Normal', align=WD_ALIGN_PARAGRAPH.JUSTIFY, size=12):
    paragraph = anchor.insert_paragraph_before(text, style=style)
    if text:
        style_paragraph(paragraph, align=align, size=size)
    return paragraph


def insert_heading_before(anchor, text):
    paragraph = anchor.insert_paragraph_before(text, style='Heading 2')
    paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
    for run in paragraph.runs:
        set_run_font(run, size=12, bold=True)
    return paragraph


def insert_image_before(anchor, image_path):
    paragraph = anchor.insert_paragraph_before('', style='Normal')
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    picture = run.add_picture(str(image_path))
    picture.width = Inches(2.37)
    picture.height = Inches(5.07)
    return paragraph


def find_paragraph_exact(document, text):
    for paragraph in document.paragraphs:
        if paragraph.text.strip() == text:
            return paragraph
    raise ValueError(f'Paragraph not found: {text}')


def ensure_update_fields(document):
    settings = document.settings._element
    existing = settings.find(qn('w:updateFields'))
    if existing is None:
        update_fields = OxmlElement('w:updateFields')
        update_fields.set(qn('w:val'), 'true')
        settings.append(update_fields)
    else:
        existing.set(qn('w:val'), 'true')


SECTIONS = [
    ('4.1. Authentication, Guest Access, and Onboarding', 'The first group of screenshots explains how the final version manages identity, onboarding, and controlled guest access.', [
        ('4.13', 'loginpage.png', 'Login screen', 'the main authentication entry point', 'it validates the identifier before the session is created and routes the user or administrator to the correct workspace', 'Implemented by LoginScreen._handleLogin and AuthServiceBackend.loginUser/adminLogin.'),
        ('4.14', 'singup.png', 'Registration screen', 'the account-creation flow', 'new users must provide valid profile data, matching passwords, and agreement to the terms before registration is accepted', 'Implemented by RegisterScreen._handleRegister and AuthServiceBackend.registerUser.'),
        ('4.15', 'guest landing page.png', 'Guest landing page', 'the browsing state available to guests', 'the platform allows exploration without allowing protected actions such as booking, checkout, bidding, or review submission', 'Triggered by LoginScreen._handleGuestLogin and AuthServiceBackend.loginAsGuest, then rendered through HomeScreen.'),
        ('4.16', 'guest limitation.png', 'General guest restriction message', 'the shared restriction pattern for protected features', 'the system shows a clear explanation instead of failing silently when a guest tries to perform a restricted action', 'Implemented by GuestActionGuard on the client and verifyNonGuest in backend/src/middleware/auth.js.'),
        ('4.17', 'guest limitation bidding.png', 'Guest restriction on auction bidding', 'the rule that blocks anonymous bids', 'auction prices would not be trustworthy if unauthenticated users could submit offers without traceability', 'Enforced by BiddingDetailsScreen._placeBid and the protected auctions backend routes.'),
        ('4.18', 'guest limitation bookign seats.png', 'Guest restriction on event checkout', 'the rule that blocks anonymous ticket checkout', 'seat availability and reservation integrity depend on authenticated identities', 'Enforced by the cinema and stadium seat-selection screens and by the reservations backend routes.'),
        ('4.19', 'guestprofile.png', 'Guest profile state', 'the limited profile view for a guest account', 'the interface previews the personal workspace without exposing stored orders, attended events, or verified review data', 'Rendered by ProfileScreen after role checks from AuthServiceBackend.'),
        ('4.20', 'guesttryagain.png', 'Guest wheel result and retry limitation', 'the guest-only outcome of the reward wheel', 'the reward economy should not be exploitable through disposable guest sessions', 'Implemented in backend/src/controllers/wheelController.js through the fixed guest prize of Try Again Tomorrow.'),
    ]),
    ('4.2. Event Discovery, Rewards, and Ticket Booking', 'The second group documents the ticketing journey together with the daily reward layer added in the final version.', [
        ('4.21', 'event page.png', 'Event discovery screen with filters', 'the updated event-discovery interface', 'users can browse a live event list and switch between all, national, and international event scopes', 'Implemented by HomeScreen and EventServiceBackend.'),
        ('4.22', 'festival detail page.png', 'Festival detail and ticket-type selection screen', 'the detailed booking view for festival events', 'the final version supports regular, student, and VIP ticket logic instead of a single generic ticket type', 'Implemented by EventDetailsScreen and ReviewServiceBackend eligibility checks.'),
        ('4.23', 'wheel page.png', 'Daily wheel reward screen', 'the once-per-day reward interaction', 'the platform now uses gamification to encourage repeated visits and a stronger retention loop', 'Implemented by WheelScreen and WheelServiceBackend.spinWheel.'),
        ('4.24', 'loginlandingafterspin.png', 'Landing page after a successful daily spin', 'the post-spin landing state', 'the wheel result feeds back into the rest of the application session instead of remaining isolated on one screen', 'Implemented through CoinProvider synchronization and HomeScreen refresh behavior.'),
        ('4.25', 'loginuserlandingpagewheelreward.png', 'Authenticated landing page with reward-aware session state', 'the signed-in home state with active user context', 'event discovery, rewards, and identity are combined into one coherent landing experience', 'Rendered through HomeScreen with AuthServiceBackend, CoinProvider, and CartProvider.'),
        ('4.26', 'coins page.png', 'Coin and reward inventory screen', 'the reward-shop and redeemed-inventory area', 'coins become actionable because they can be redeemed, tracked, and later applied as real benefits', 'Implemented by RewardShopScreen and RewardServiceBackend/rewardController.'),
        ('4.27', 'event checkout.png', 'Event checkout with reward-based ticket rules', 'the ticket-checkout stage', 'reward conditions can change the price, require VIP seats, or consume a free-ticket benefit only when the booking is valid', 'Implemented by EventDetailsScreen, CinemaSeatSelectionScreen, StadiumSeatSelectionScreen, and ticket reward helpers.'),
        ('4.28', 'cinema seat seletion.png', 'Cinema seat selection screen', 'the cinema-specific row-and-seat layout', 'the final version supports concrete seat choice instead of only ticket quantities', 'Implemented by CinemaSeatSelectionScreen and SeatReservationStorage.'),
        ('4.29', 'stadium seat picking.png', 'Stadium section and seat selection screen', 'the sports-oriented section-to-seat booking flow', 'large venues require a higher-level section overview before the user drills down into individual seats', 'Implemented by StadiumSeatSelectionScreen with section positioning and drilldown logic.'),
    ]),
    ('4.3. Merchandise, Orders, Reviews, and Auctions', 'The third group documents how the final version expands the project into commerce, order follow-up, verified reviews, and live bidding.', [
        ('4.30', 'anticoshop.png', 'AnticoShop merchandise catalog', 'the dedicated merchandise area', 'the platform now supports a live product catalog, cart behavior, and category filtering inside the same application as event booking', 'Implemented by ShopScreen, ProductServiceBackend, AuctionServiceBackend, and CartProvider.'),
        ('4.31', 'product details.png', 'Product detail screen with purchase options and reviews', 'the detailed view for an individual product', 'purchase validation now includes stock state, size selection for wearables, shipping configuration, and review visibility', 'Implemented by ProductDetailsScreen and ReviewServiceBackend.'),
        ('4.32', 'product checkout page with discount.png', 'Product checkout page with an applied discount reward', 'the discounted merchandise checkout flow', 'rewards now have operational value because they recalculate subtotal, discount amount, and total before order submission', 'Implemented by the ShopScreen checkout sheet, ProductOrderServiceBackend.createOrder, and rewardController.applyUserReward.'),
        ('4.33', 'how my order works.png', 'Order-history and order-lifecycle screen', 'the order-history view inside the profile workspace', 'commerce does not end at checkout because the user can inspect status, confirm delivery, and access review verification codes later', 'Implemented by ProductOrderServiceBackend.getMyOrders and ProfileScreen.'),
        ('4.34', 'open ticket for products if any issue.png', 'Issue-ticket creation for a product order', 'the support path used when a product order has a problem', 'the platform now supports a structured post-sale support workflow instead of ending the journey at order creation', 'Implemented by ProductOrderServiceBackend.reportIssue and backend/src/controllers/productOrderController.js.'),
        ('4.35', 'how reviews work.png', 'Verified review workflow for products and events', 'the review-verification model', 'feedback is tied to real orders or attended events instead of being left completely open', 'Implemented by backend/src/controllers/reviewController.js and ReviewServiceBackend.getReviewEligibility.'),
        ('4.36', 'bidding products.png', 'Auction browsing and bidding screen', 'the live auction module', 'the system supports a second commerce model in which users compete through bids rather than buying an item instantly', 'Implemented by BiddingDetailsScreen and the auctions backend routes.'),
    ]),
    ('4.4. Profile, Messages, and Activity Tracking', 'The fourth group explains how user history is preserved across bookings, orders, rewards, and support communication.', [
        ('4.37', 'user blank profile.png', 'New-user profile with minimal activity history', 'the profile state before the user accumulates meaningful activity', 'the interface still shows the structure of the workspace even when bookings, orders, and rewards are not yet available', 'Implemented by ProfileScreen with empty-state rendering from backend-loaded collections.'),
        ('4.38', 'user profile filled.png', 'Filled user profile with accumulated activity', 'the profile state after the user has generated meaningful platform history', 'the same screen becomes a personalized control center as the account accumulates bookings, rewards, and attended events', 'Implemented by ProfileScreen with repeated refresh logic and event caching.'),
        ('4.39', 'profile with orders .png', 'Profile view with bookings and product orders', 'the unified personal workspace', 'the final version aggregates event bookings, product orders, reward state, and review eligibility in one place instead of splitting them into unrelated pages', 'Implemented by AuthServiceBackend booking methods, ProductOrderServiceBackend, and ProfileScreen.'),
        ('4.40', 'msg notifiaction for user.png', 'User notification and message inbox', 'the internal inbox for ticket replies and promotions', 'support communication is now a traceable part of the application rather than an external process', 'Implemented by MessagesScreen, NotificationServiceBackend, and createUserNotification on the backend.'),
    ]),
    ('4.5. Administration and Operational Control', 'The last group documents the administrative workspace used to maintain the live dataset behind the final version.', [
        ('4.41', 'admin dashboard.png', 'Admin dashboard overview', 'the main entry point of the administrative workspace', 'administrators need one control center from which they can reach events, products, users, reservations, reviews, rewards, and tickets', 'Implemented by AdminHomeScreen and role checks from AuthServiceBackend.'),
        ('4.42', 'manageevents.png', 'Admin event-management screen', 'the event-maintenance list for administrators', 'ticketing requires live CRUD control over published events rather than hard-coded records', 'Implemented by the admin events screens and EventServiceBackend.'),
        ('4.43', 'createevent.png', 'Admin create-event form', 'the event-creation and editing form', 'the final system supports event type, scope, date, price, VIP price, and student-price configuration in one workflow', 'Implemented by AdminEventFormScreen and protected backend event routes.'),
        ('4.44', 'manageproducts.png', 'Admin product-management screen', 'the merchandise-maintenance list', 'a live shop requires administrators to keep catalog data, pricing, and stock synchronized with the user-facing store', 'Implemented by AdminProductsScreen and ProductServiceBackend.'),
        ('4.45', 'create product.png', 'Admin create-product form', 'the product-creation and editing form', 'commerce features depend on validated product data such as title, description, price, category, image path, and stock', 'Implemented by AdminProductFormScreen and protected backend product routes.'),
        ('4.46', 'manage reservations.png', 'Admin reservation-management screen', 'the reservation-oversight area', 'administrators must be able to inspect, update, and remove reservation records when operational corrections are required', 'Implemented by AdminReservationsScreen and reservation admin endpoints.'),
        ('4.47', 'manage reviews.png', 'Admin review-moderation screen', 'the moderation interface for user reviews', 'verified reviews still require administrative visibility control after publication', 'Implemented by AdminReviewsScreen, ReviewServiceBackend, and reviewController admin operations.'),
        ('4.48', 'manage rewards.png', 'Admin reward-management screen', 'the reward-catalog maintenance area', 'users can redeem and apply rewards only because administrators can create, edit, and remove those reward definitions', 'Implemented by AdminRewardsScreen, AdminRewardFormScreen, and rewardController.'),
        ('4.49', 'manage users.png', 'Admin user-management screen', 'the account-maintenance interface', 'the final system stores more user-linked data than the old draft, so identity maintenance and coin correction are more important operationally', 'Implemented by AdminUsersScreen and AuthServiceBackend admin methods.'),
        ('4.50', 'admin tickets opne cllosed reply.png', 'Admin ticket response and closure screen', 'the ticket-reply and closure workflow for support issues', 'after-sales support now moves through open, answered, and closed states and also notifies the user inbox', 'Implemented by AdminTicketsScreen, ProductOrderServiceBackend.respondToIssueTicket, and productOrderController.respondToIssueTicket.'),
    ]),
]


def update_text_sections(doc):
    abs_heading = find_paragraph_exact(doc, 'ABSTRAKT')
    paragraphs = doc.paragraphs
    idx = next(i for i, p in enumerate(paragraphs) if p.text.strip() == 'ABSTRAKT')
    updates = [
        "Ky punim diplome paraqet versionin final të AnticoEvent, një platformë cross-platform për menaxhimin e eventeve, biletave dhe angazhimit të përdoruesit, e ndërtuar me aplikacion Flutter për përdoruesit fundorë, panel administrimi dhe backend REST. Qëllimi i studimit është të tregojë se një arkitekturë e unifikuar full-stack mund të centralizojë zbulimin e eventeve, rezervimin e vendeve, shitjen e produkteve, shpërblimet, njoftimet dhe kontrollin administrativ në një sistem të vetëm.",
        "Punimi u zhvillua me një qasje praktike dhe modulare. Flutter dhe Dart u përdorën për ndërfaqen e klientit, Node.js dhe Express për API-në e backend-it, ndërsa MySQL për ruajtjen relacionele të të dhënave. Implementimi ndan screens, providers, services, routes, controllers, middleware dhe databazën, duke mbështetur mirëmbajtje më të lehtë, gjendje reaktive dhe autentikim të sigurt me JWT për përdorues, guest dhe administratorë.",
        "Rezultatet tregojnë se versioni final shkon përtej prototipit fillestar. Sistemi tashmë përfshin guest mode me kufizime të kontrolluara, wheel ditor, reward shop me monedha, aplikim zbritjesh, histori porosish, tickets për probleme me porositë, inbox njoftimesh, ankande me bid history dhe verifikim review-sh për produkte dhe evente përmes kodeve të gjeneruara nga sistemi. Paneli administrativ mbështet CRUD për evente, produkte, rewards, rezervime, reviews, tickets dhe përdorues.",
        "Punimi arrin në përfundimin se Flutter, Node.js, Express dhe MySQL ofrojnë një bazë praktike dhe të zgjerueshme për një ekosistem modern ticketing që nuk kufizohet vetëm te rezervimi i biletave. Zgjidhja demonstron arkitekturë koherente, integrim funksionesh dhe hapësirë për zgjerime të ardhshme si pagesat online, validimi me QR code, analytics dhe deployment më i qëndrueshëm.",
        "Fjalët kyçe: ankande, aplikacion cross-platform, event ticketing, Flutter, njoftime, panel administrimi web, REST API, reward system",
    ]
    for offset, text in enumerate(updates, start=2):
        paragraphs[idx + offset].text = text
        style_paragraph(paragraphs[idx + offset])

    en_heading = find_paragraph_exact(doc, 'ABSTRACT')
    paragraphs = doc.paragraphs
    idx = next(i for i, p in enumerate(paragraphs) if p.text.strip() == 'ABSTRACT')
    updates = [
        "This thesis presents the final version of AnticoEvent, a cross-platform event ticketing and user-engagement platform composed of a Flutter client for end users, an administrative workspace, and a RESTful backend. The goal of the study is to demonstrate that one unified full-stack architecture can centralize event discovery, seat booking, merchandise sales, rewards, notifications, and administrative control inside a single software system.",
        "The project was implemented with a practical modular approach. Flutter and Dart were used for the client interface, Node.js and Express for the backend API, and MySQL for persistent relational storage. The solution separates screens, providers, services, routes, controllers, middleware, and database logic in order to support maintainability, reactive state handling, and secure JWT-based authentication for users, guests, and administrators.",
        "The final implementation extends the earlier prototype with controlled guest access, daily wheel rewards, a coin-based reward shop, discount application, product-order tracking, issue-ticket handling, notification messaging, auction bidding with country tagging, attended-event confirmation, and verification-code-based reviews for products and events. Administrative screens support CRUD management for events, products, rewards, reservations, reviews, issue tickets, and users, while all mobile data is now served from the backend database instead of client-side mock data.",
        "The study concludes that Flutter, Node.js, Express, and MySQL provide a practical and extensible foundation for a modern ticketing ecosystem that goes beyond basic reservation workflows. The implemented platform demonstrates coherent architecture, strong feature integration, and clear opportunities for future extensions such as online payments, QR validation, analytics dashboards, and deployment hardening.",
        "Keywords: auction bidding, cross-platform application, event ticketing, Flutter, notifications, REST API, reward system, web administration panel",
    ]
    for offset, text in enumerate(updates, start=2):
        paragraphs[idx + offset].text = text
        style_paragraph(paragraphs[idx + offset])

    results_heading = find_paragraph_exact(doc, '4. RESULTS')
    paragraphs = doc.paragraphs
    idx = next(i for i, p in enumerate(paragraphs) if p.text.strip() == '4. RESULTS')
    paragraphs[idx + 1].text = "The final result of this thesis is a full-stack event and commerce platform that integrates a Flutter client, a Node.js and Express backend, and a MySQL relational database into one coherent software product. In its April 8, 2026 state, AnticoEvent no longer represents only an event-listing prototype; it operates as a broader digital ecosystem that combines ticketing, merchandise, rewards, auctions, notifications, moderated reviews, and administrative supervision."
    paragraphs[idx + 2].text = "Compared with the earlier thesis draft, the implemented version now documents a larger and more realistic production flow. Guest users can explore the platform without performing protected actions, authenticated users can accumulate and redeem coins, wheel rewards can be converted into temporary discounts, product orders can be confirmed or reported through issue tickets, reviews are tied to verifiable purchase or attendance history, and administrators can monitor reservations, reviews, rewards, users, and support communication from one dashboard. In addition, the client now depends on backend-served data rather than local mock data."
    paragraphs[idx + 3].text = 'The implemented final version includes the following major modules:'
    for pos in range(1, 4):
        style_paragraph(paragraphs[idx + pos])
    bullets = [
        'authentication for user, admin, and guest access modes',
        'event discovery, event details, and ticket booking with seat-selection flows',
        'daily wheel rewards, coin accumulation, and reward redemption',
        'merchandise browsing, cart management, and discounted product checkout',
        'profile history, attendance confirmation, verified reviews, and notifications',
        'live auction browsing and bid submission with country tagging',
        'administrative management for events, products, users, reservations, reviews, rewards, and support tickets.',
    ]
    for i, bullet in enumerate(bullets, start=4):
        paragraphs[idx + i].text = bullet
        style_paragraph(paragraphs[idx + i], align=WD_ALIGN_PARAGRAPH.LEFT)
    paragraphs[idx + 11].text = 'The following extended walkthrough records the final interface set and explains the business rules that connect the visible screens to the underlying services, controllers, middleware, and database operations.'
    style_paragraph(paragraphs[idx + 11])
    discussion_heading = find_paragraph_exact(doc, '5. DISCUSSION')
    paragraphs = doc.paragraphs
    idx = next(i for i, p in enumerate(paragraphs) if p.text.strip() == '5. DISCUSSION')
    discussion_updates = [
        'The implemented system demonstrates that a unified cross-platform architecture can successfully combine ticketing, commerce, engagement, and operational support inside the same application domain. Event booking, merchandise ordering, rewards, reviews, notifications, and support tickets all operate on shared backend data and therefore contribute to a more coherent platform.',
        'Another important improvement lies in the backend-first data model. Flutter screens consume REST endpoints backed by MySQL, runtime schema updates, and controller-based business logic. This makes the visible interface defensible as a software-engineering case study because it is tied to stored data, authorization rules, and recoverable workflows rather than only mock demonstrations.',
        'The access-control model also adds practical value. Guests can browse the application, but protected actions are blocked at both the client and server layers. Reviews require verification codes derived from actual product orders or attended events, issue tickets move through open, answered, and closed states, and wheel rewards can be applied or consumed with explicit constraints.',
        'From a usability perspective, the system benefits from grouping related actions around clear user journeys. The home screen combines event discovery with notifications and rewards, the profile screen aggregates bookings, orders, attended events, and review codes, and the administration area exposes separate workspaces for maintenance and moderation.',
        'At the same time, several limitations remain. The project still uses simulated purchase methods rather than real payment gateways, ticket validation is not yet handled through QR or barcode scanning, advanced analytics are absent, and deployment hardening has not been explored in depth. Even so, the final version offers a substantially more complete and realistic feature set than the earlier thesis draft.',
    ]
    for offset, text in enumerate(discussion_updates, start=1):
        paragraphs[idx + offset].text = text
        style_paragraph(paragraphs[idx + offset])

    conclusion_heading = find_paragraph_exact(doc, '6. CONCLUSION AND FUTURE PERSPECTIVES')
    paragraphs = doc.paragraphs
    idx = next(i for i, p in enumerate(paragraphs) if p.text.strip() == '6. CONCLUSION AND FUTURE PERSPECTIVES')
    conclusion_updates = [
        'This thesis presented the design and implementation of the final AnticoEvent platform, a cross-platform system that integrates event ticketing, merchandise sales, rewards, notifications, reviews, auctions, and administration within one coordinated architecture. The work moved beyond a narrow reservation prototype and produced a broader operational platform supported by a mobile client, backend API, and relational database.',
        'The implementation confirms that Flutter, Node.js, Express, and MySQL form a suitable technology combination for a modular full-stack system in the event-management domain. The final codebase shows that one architecture can support multiple user roles, enforce business constraints, centralize administrative control, and maintain consistent data across booking, commerce, reward, and moderation flows.',
        'The main objective of the thesis has therefore been achieved. A working system was designed, expanded, and documented in a way that reflects real feature integration rather than isolated interface examples. The project demonstrates practical software-engineering decisions in state management, route organization, controller logic, authentication, persistence, and operational workflows.',
        'Future work should prioritize real payment integration, QR-based ticket validation, push notifications, richer reporting dashboards, stronger deployment and security configuration, and broader usability testing with external users. These additions would extend the platform from a strong academic prototype into a more deployment-ready event ecosystem.',
    ]
    for offset, text in enumerate(conclusion_updates, start=1):
        paragraphs[idx + offset].text = text
        style_paragraph(paragraphs[idx + offset])


def remove_checklist(doc):
    checklist = find_paragraph_exact(doc, 'To comply with the university PDF guideline when you paste this draft into Word:')
    remove_mode = False
    for paragraph in list(doc.paragraphs):
        if paragraph.text.strip() == checklist.text.strip():
            remove_mode = True
        if remove_mode:
            delete_paragraph(paragraph)


def insert_screenshot_walkthrough(doc):
    anchor = find_paragraph_exact(doc, '5. DISCUSSION')
    insert_text_before(anchor, 'The following subsection documents the final user and administrator interface set. Each image was taken from the current project assets and is described in relation to the actual implementation logic rather than the earlier March draft.')
    for heading, intro, figures in SECTIONS:
        insert_heading_before(anchor, heading)
        insert_text_before(anchor, intro)
        for number, filename, caption, purpose, rule, impl in figures:
            image_path = IMG_DIR / filename
            if not image_path.exists():
                raise FileNotFoundError(image_path)
            insert_image_before(anchor, image_path)
            caption_paragraph = insert_text_before(anchor, f'Figure {number}. {caption}', style='Figure Caption', align=WD_ALIGN_PARAGRAPH.CENTER)
            caption_paragraph.paragraph_format.line_spacing = 1.0
            insert_text_before(anchor, f'Figure {number} documents {purpose}. In the final version, this screen matters because {rule}.')
            insert_text_before(anchor, f'Implementation note. {impl}')


def main():
    backup_path = DOC_PATH.with_name(f'{DOC_PATH.stem}_backup_{datetime.now().strftime("%Y%m%d_%H%M%S")}.docx')
    copy2(DOC_PATH, backup_path)
    doc = Document(DOC_PATH)
    update_text_sections(doc)
    remove_checklist(doc)
    insert_screenshot_walkthrough(doc)
    ensure_update_fields(doc)
    doc.save(DOC_PATH)
    print(f'Updated thesis: {DOC_PATH}')
    print(f'Backup created: {backup_path}')
    print(f'Paragraphs: {len(doc.paragraphs)}')
    print(f'Inline shapes: {len(doc.inline_shapes)}')


if __name__ == '__main__':
    main()
