from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.text.paragraph import Paragraph
from pathlib import Path
import re


SRC = Path("Adis_Huqi_Diploma_Thesis_Fixed.docx")
OUT = Path("Adis_Huqi_Diploma_Thesis_Figures_Enhanced.docx")


FIGURES = {
    "3.1": ("High-level architecture of the AnticoEvent platform", "illustrates the overall system architecture. The diagram positions the Flutter client and administration interface as presentation layers that communicate with the REST API backend, while the backend coordinates business logic and persistent storage in the MySQL database. This figure is important because it clarifies how the platform separates user interaction, server-side processing, and data persistence into maintainable layers."),
    "3.2": ("Modular structure of the Flutter client application", "presents the internal organization of the Flutter client. The structure separates screens, services, providers, models, widgets, utilities, and theme definitions so that interface code, data communication, shared state, and reusable components remain clearly organized. This figure is important because it demonstrates how the application codebase supports maintainability and future extension."),
    "3.3": ("Entity-relationship model for the AnticoEvent database", "demonstrates the relational data model used by the backend. The schema connects users with reservations, orders, reviews, rewards, notifications, and support tickets, while events and products provide the main resources used by booking and commerce workflows. This figure is important because the system depends on reliable relationships between accounts, transactions, and administrative records."),
    "4.1": ("Login interface for user and administrator authentication", "illustrates the authentication entry point used by both standard users and administrators. The page collects the credentials needed to create a valid session and then routes the authenticated account to the correct workspace. This figure is important because protected modules such as booking, checkout, rewards, profile history, bidding, and administration all depend on a secure login process."),
    "4.2": ("Registration interface for new user onboarding", "presents the account-creation interface for new users. The page collects the identity and contact data required for later booking, ordering, profile, and support workflows, while validation reduces incomplete submissions. This figure is important because the created user account becomes the record that connects reservations, rewards, purchases, reviews, and support communication."),
    "4.3": ("Home screen for event discovery and navigation", "displays the main event-discovery area of the application. The page allows users to browse available events, inspect summary information, and continue toward detail or booking screens. This figure is important because the home screen connects the central event-booking purpose of the system with navigation to rewards, profile, notifications, and shopping modules."),
    "4.4": ("User profile workspace for personal activity tracking", "illustrates the profile workspace where personal data and user activity are grouped in one place. The page is designed to contain bookings, attended events, product orders, rewards, review eligibility, and support-related actions. This figure is important because it gives users a persistent control center for reviewing and continuing their platform activity."),
    "4.5": ("Rewards interface for coin and benefit management", "presents the reward-oriented area of the application. The module allows users to inspect earned coins, redeemed benefits, and reward options that can later influence checkout or booking flows. This figure is important because it shows how gamification is implemented as a functional part of the platform rather than as a decorative feature."),
    "4.6": ("Product detail interface for merchandise evaluation", "demonstrates the merchandise detail page. The screen combines product information, visual content, purchase options, stock-related state, and review information so that users can evaluate an item before ordering. This figure is important because it shows how the platform extends from event ticketing into a broader commerce workflow."),
    "4.7": ("Cinema seat-selection interface for ticket booking", "displays the cinema-oriented seat-selection module. The page allows users to choose exact seats from a structured auditorium layout instead of selecting only a ticket quantity. This figure is important because reservation accuracy depends on correctly tracking selected, available, VIP, and already reserved seats."),
    "4.8": ("Administration panel for operational management", "presents the role-protected administration panel. The page gives administrators access to modules for maintaining events, products, reservations, reviews, rewards, users, and support tickets. This figure is important because a live ticketing and commerce platform requires operational tools for managing the data used by user-facing screens."),
    "4.9": ("Use-case diagram of user and administrator interactions", "illustrates the principal actions supported by the platform. The diagram distinguishes user actions such as browsing, booking, purchasing, reviewing, and requesting support from administrator actions such as managing records and moderating content. This figure is important because it connects the functional requirements to the actors who perform them."),
    "4.10": ("Sequence diagram of the login and session-creation process", "presents the interaction flow behind authentication. The sequence begins in the client interface, continues through authentication services and backend validation, and ends with a session result that determines the next screen. This figure is important because the reliability of protected platform behavior depends on correct session creation."),
    "4.11": ("Sequence diagram of event retrieval and ticket reservation", "demonstrates the interaction flow used during ticket booking. The process includes event retrieval, seat or ticket validation, reservation creation, and confirmation back to the client. This figure is important because booking integrity requires the interface and backend to coordinate availability and reservation state consistently."),
    "4.12": ("Deployment diagram of the client, backend, and database layers", "displays the runtime separation between client devices, backend server, and MySQL database. The diagram explains where each part of the system operates and how the layers communicate. This figure is important because it clarifies the implemented environment of AnticoEvent as a multi-layer application."),
    "4.13": ("Login screen for role-aware platform access", "illustrates the final login screen used to authenticate platform accounts. The screen supports role-aware access by directing standard users and administrators to the appropriate workspace after validation. This figure is important because it is the first security boundary before users can reach protected functions such as booking, checkout, bidding, profile history, and administration."),
    "4.14": ("Registration screen for account creation and validation", "presents the final registration screen. The form validates required user details, password confirmation, and required acceptance conditions before account creation proceeds. This figure is important because reliable onboarding creates the user identity that later connects reservations, product orders, rewards, reviews, and support records."),
    "4.15": ("Guest landing page for limited platform exploration", "demonstrates the browsing state available to guest visitors. The screen allows exploration of the platform while preventing actions that require accountability, such as checkout, bidding, review submission, and full profile use. This figure is important because it balances accessibility for first-time visitors with protection of transactional workflows."),
    "4.16": ("General guest restriction message for protected actions", "displays the shared restriction pattern used when a guest attempts a protected operation. The message explains why the action cannot continue and guides the visitor toward authentication. This figure is important because consistent feedback improves usability while preserving business rules across booking, shopping, bidding, and review modules."),
    "4.17": ("Guest restriction message for auction bidding", "presents the restriction applied when a guest attempts to place a bid. Bidding must be connected to an authenticated user because it affects competitive pricing and transaction accountability. This figure is important because it protects auction reliability and prevents anonymous manipulation of bid values."),
    "4.18": ("Guest restriction message for event checkout and booking", "demonstrates the restriction applied to anonymous booking attempts. The system prevents guests from creating reservations because tickets, seats, attendance, and review eligibility must be linked to a verified account. This figure is important because reservation integrity depends on traceable user ownership."),
    "4.19": ("Guest profile state with sign-in guidance", "displays the limited profile state presented during a guest session. The interface previews the personal workspace but does not expose stored bookings, orders, rewards, or verified reviews. This figure is important because it separates temporary exploration from account-based ownership of platform data."),
    "4.20": ("Guest wheel outcome and retry limitation", "illustrates the restricted wheel outcome used for guest sessions. The guest flow prevents anonymous users from repeatedly collecting persistent rewards or coins. This figure is important because the reward economy must remain connected to authenticated accounts to avoid abuse and preserve meaningful reward tracking."),
    "4.21": ("Event discovery screen with filtering controls", "presents the updated event-discovery interface. The screen allows users to browse live events and apply filtering controls to narrow the displayed list. This figure is important because event discovery is the main path from platform entry to booking, and filtering improves usability as the event catalog grows."),
    "4.22": ("Festival detail screen with ticket-type selection", "demonstrates the event detail page for festival-style booking. The screen presents event information and ticket-type choices such as regular, student, or VIP options where applicable. This figure is important because event-specific pricing and eligibility rules must be visible before checkout begins."),
    "4.23": ("Daily wheel reward screen for gamified engagement", "displays the daily wheel reward module. The screen allows eligible users to spin and receive a coin or reward outcome controlled by backend rules. This figure is important because gamification encourages repeated platform visits while connecting engagement rewards to the authenticated user account."),
    "4.24": ("Landing page after a successful daily wheel spin", "presents the post-spin landing state. The screen confirms that the wheel result has been integrated into the current session and allows the user to continue using the platform. This figure is important because rewards become useful only when they are synchronized with the rest of the application experience."),
    "4.25": ("Authenticated landing page with reward-aware session state", "illustrates the signed-in landing experience. The screen combines event discovery, user identity, reward state, and navigation in one entry point. This figure is important because authenticated users receive a richer and more actionable platform state than guests or unauthenticated visitors."),
    "4.26": ("Coin and reward inventory screen", "displays the area where users inspect coins, available rewards, and redeemed benefits. The page makes the reward system visible and actionable. This figure is important because it turns gamification into a practical mechanism that can influence later ticket or product checkout behavior."),
    "4.27": ("Event checkout screen with reward-based ticket rules", "presents the checkout stage for event booking when rewards may affect ticket rules or price. The screen validates selected tickets, seat conditions, and eligible benefits before completion. This figure is important because it connects the reward module with reservation logic while preserving accurate booking and pricing behavior."),
    "4.28": ("Cinema seat-selection screen with row-based booking", "illustrates the row-based cinema booking interface. The user can select specific seats, review chosen positions, and continue toward checkout. This figure is important because concrete seat selection requires the interface to remain synchronized with reservation storage and availability rules."),
    "4.29": ("Stadium section and seat-selection screen", "demonstrates the large-venue booking workflow. The interface first presents stadium sections and then allows the user to move into detailed seat selection. This figure is important because sports and large events require a different layout strategy from cinema bookings in order to keep seat selection understandable."),
    "4.30": ("AnticoShop merchandise catalog interface", "presents the merchandise catalog within AnticoShop. The screen lists available products and supports browsing in the same application that handles events and rewards. This figure is important because it shows that the platform has expanded from ticket booking into integrated commerce."),
    "4.31": ("Product detail screen with purchase options and reviews", "displays the detailed view for an individual product. The interface combines product information, purchase configuration, stock-related details, and reviews. This figure is important because users need sufficient information and feedback before adding products to the cart or completing an order."),
    "4.32": ("Product checkout screen with an applied discount reward", "demonstrates the merchandise checkout flow when a reward discount is applied. The interface recalculates subtotal, discount value, and final total before order submission. This figure is important because it shows how earned rewards become operational benefits during real commerce interactions."),
    "4.33": ("Order-history screen for product lifecycle tracking", "presents the user-facing order history. The page allows users to inspect order status and continue with actions such as confirming receipt or reporting an issue. This figure is important because product commerce requires post-purchase visibility and support, not only checkout creation."),
    "4.34": ("Product issue-ticket creation screen", "illustrates the support workflow for product order problems. The user can submit a structured issue connected to a specific order. This figure is important because it links customer support to recorded order data and allows administrators to respond through the internal ticket-management process."),
    "4.35": ("Verified review workflow for products and events", "displays the review-verification workflow. Reviews are connected to real purchases or attendance records before they are accepted. This figure is important because verified feedback improves trust and prevents unrelated or unsupported reviews from weakening the quality of product and event evaluation."),
    "4.36": ("Auction browsing and bidding screen", "presents the live auction module. The screen allows authenticated users to inspect auction details, review current bid information, and submit a new bid. This figure is important because it adds a competitive commerce model that depends on validation, timing, and user accountability."),
    "4.37": ("New-user profile with minimal activity history", "illustrates the profile workspace before significant activity has been recorded. The page remains structured even when bookings, orders, rewards, or reviews are unavailable. This figure is important because empty-state design helps new users understand what the profile area will contain as they use the platform."),
    "4.38": ("Filled user profile with accumulated activity", "presents the profile after meaningful user activity has been recorded. The screen becomes a personalized dashboard containing booking, reward, attendance, and account-related information. This figure is important because it demonstrates how the application supports long-term user engagement and activity review."),
    "4.39": ("Unified profile view with bookings and product orders", "demonstrates how event bookings and product orders are combined in one personal workspace. The purpose is to avoid splitting user history across unrelated screens. This figure is important because AnticoEvent integrates event ticketing and merchandise commerce, so user activity must be presented coherently."),
    "4.40": ("User notification and message inbox", "displays the internal inbox for support replies and system messages. The screen allows users to review communication generated by backend workflows. This figure is important because support communication remains traceable inside the account instead of depending on external or temporary channels."),
    "4.41": ("Admin dashboard overview", "presents the main administrative entry point. The screen provides access to event, product, user, reservation, review, reward, and ticket-management modules. This figure is important because administrators need a centralized workspace to maintain the live data used by the user-facing application."),
    "4.42": ("Admin event-management screen", "illustrates the administrative list used to maintain event records. Administrators can inspect, edit, or delete events that appear in the public event-discovery and booking flows. This figure is important because event data must remain accurate for ticket availability, pricing, date information, and user trust."),
    "4.43": ("Admin create-event form", "presents the event creation and editing workflow. The form captures event attributes such as title, location, date, type, scope, capacity, and pricing information. This figure is important because accurate event creation directly affects discovery, checkout calculation, seat selection, and reservation integrity."),
    "4.44": ("Admin product-management screen", "demonstrates the administrative screen used to maintain merchandise records. The interface supports product listing, editing, and deletion for the shop catalog. This figure is important because product data must remain synchronized with the user-facing catalog, stock state, and checkout process."),
    "4.45": ("Admin create-product form", "displays the form used to create or edit merchandise items. The form captures product title, description, category, price, image path, and stock-related information. This figure is important because catalog quality affects product browsing, detail screens, checkout validation, and order fulfillment."),
    "4.46": ("Admin reservation-management screen", "presents the administrative area for reservation oversight. The interface allows administrators to inspect, update, or remove reservation records when operational corrections are required. This figure is important because reservation data affects seat availability, attendance confirmation, and later review eligibility."),
    "4.47": ("Admin review-moderation screen", "illustrates the moderation area for user reviews. Administrators can inspect feedback, control visibility, and remove inappropriate entries where necessary. This figure is important because verified reviews still require operational moderation to preserve quality, relevance, and trust in public feedback."),
    "4.48": ("Admin reward-management screen", "displays the reward catalog management interface. Administrators can maintain reward definitions that users redeem or receive through the wheel and coin system. This figure is important because reward values affect checkout discounts, engagement, and the balance of the gamification model."),
    "4.49": ("Admin user-management screen", "presents the account-maintenance interface for administrators. The screen supports inspection and controlled updates of user records. This figure is important because many platform records are user-linked, including reservations, orders, rewards, reviews, and support tickets."),
    "4.50": ("Admin ticket response and closure screen", "demonstrates the administrative support-ticket workflow. Administrators can reply to issue reports and move tickets through open, answered, or closed states. This figure is important because it completes the post-sale support path and keeps user communication traceable inside the platform."),
}


IMPLEMENTATION = {
    "4.1": "LoginScreen and AuthServiceBackend validate credentials and route authenticated sessions according to role.",
    "4.2": "RegisterScreen validates form input before AuthServiceBackend.registerUser submits account data.",
    "4.3": "HomeScreen retrieves event data through EventServiceBackend and combines it with navigation and session state.",
    "4.4": "ProfileScreen aggregates authentication, reservation, reward, order, and notification data.",
    "4.5": "CoinProvider, WheelServiceBackend, and RewardServiceBackend coordinate reward state and redemption behavior.",
    "4.6": "ProductDetailsScreen manages product information, purchase options, stock state, and review eligibility.",
    "4.7": "CinemaSeatSelectionScreen tracks selected seats, reserved seats, reward restrictions, and checkout preparation.",
    "4.8": "AdminHomeScreen protects the management workspace and routes administrators to the required modules.",
    "4.13": "LoginScreen._handleLogin coordinates user and administrator authentication through AuthServiceBackend.",
    "4.14": "RegisterScreen._handleRegister performs validation before account creation is sent to the backend.",
    "4.15": "LoginScreen._handleGuestLogin creates a limited guest session through AuthServiceBackend.loginAsGuest.",
    "4.16": "GuestActionGuard centralizes client-side restriction feedback for protected actions.",
    "4.17": "BiddingDetailsScreen._placeBid blocks guest bids before protected auction endpoints are called.",
    "4.18": "Seat-selection and checkout flows verify authentication before reservation creation.",
    "4.19": "ProfileScreen renders a limited profile view after reading guest state from AuthServiceBackend.",
    "4.20": "Wheel logic restricts guest outcomes so persistent rewards remain account-based.",
    "4.21": "HomeScreen loads events through EventServiceBackend and applies the selected filters.",
    "4.22": "EventDetailsScreen manages event-specific ticket options and checkout preparation.",
    "4.23": "WheelScreen calls WheelServiceBackend.spinWheel and updates reward state after the backend response.",
    "4.24": "CoinProvider synchronization and HomeScreen refresh logic connect spin results to the session.",
    "4.25": "HomeScreen combines AuthServiceBackend, CoinProvider, CartProvider, and notification loading.",
    "4.26": "RewardShopScreen works with CoinProvider and RewardServiceBackend to load and redeem rewards.",
    "4.27": "EventDetailsScreen and seat-selection screens apply ticket reward utilities before booking completion.",
    "4.28": "CinemaSeatSelectionScreen and SeatReservationStorage coordinate selected and reserved seat state.",
    "4.29": "StadiumSeatSelectionScreen manages section selection, drill-down logic, and checkout preparation.",
    "4.30": "ShopScreen, ProductServiceBackend, AuctionServiceBackend, and CartProvider support catalog behavior.",
    "4.31": "ProductDetailsScreen coordinates product display, reviews, and purchase actions.",
    "4.32": "ShopScreen recalculates totals after reward application during checkout.",
    "4.33": "ProductOrderServiceBackend.getMyOrders and ProfileScreen build the order-history workflow.",
    "4.34": "ProductOrderServiceBackend.reportIssue creates issue tickets for administrative handling.",
    "4.35": "ReviewServiceBackend validates eligibility before reviews are accepted or displayed.",
    "4.36": "BiddingDetailsScreen retrieves auction data, validates bids, and submits them to protected routes.",
    "4.37": "ProfileScreen renders empty states when backend-loaded activity collections are not yet available.",
    "4.38": "ProfileScreen refreshes user-linked collections and presents accumulated activity.",
    "4.39": "ProfileScreen combines booking, order, reward, and review-related data in one view.",
    "4.40": "MessagesScreen and NotificationServiceBackend retrieve user notifications and support replies.",
    "4.41": "AdminHomeScreen uses role state from AuthServiceBackend to protect administrative access.",
    "4.42": "AdminEventsScreen and EventServiceBackend provide event list, edit, and delete actions.",
    "4.43": "AdminEventFormScreen submits validated event data to protected backend event routes.",
    "4.44": "AdminProductsScreen and ProductServiceBackend maintain product catalog records.",
    "4.45": "AdminProductFormScreen submits validated product fields to protected backend product routes.",
    "4.46": "AdminReservationsScreen communicates with reservation admin endpoints.",
    "4.47": "AdminReviewsScreen and ReviewServiceBackend support visibility control and deletion.",
    "4.48": "AdminRewardsScreen, AdminRewardFormScreen, and RewardServiceBackend maintain reward definitions.",
    "4.49": "AdminUsersScreen uses AuthServiceBackend administrative methods to maintain accounts.",
    "4.50": "AdminTicketsScreen coordinates support replies, status updates, and user notifications.",
}


PLACEHOLDERS = {
    "Insert a diagram showing Mobile App and Web Admin Panel communicating with the REST API backend, and the backend communicating with the MySQL database.": "The architecture diagram summarizes the communication path between the Flutter client, the administration interface, the REST API backend, and the MySQL database.",
    "Insert a component diagram showing `main.dart`, screens, services, providers, models, widgets, and theme modules.": "The client component diagram summarizes the internal organization of the Flutter project and the responsibilities of its principal folders.",
    "Insert an ER diagram showing the main tables and their relationships.": "The entity-relationship diagram summarizes the principal database tables and the relationships that connect users, events, products, reservations, reviews, rewards, and support records.",
    "Insert a diagram with the actors User and Admin and their main actions.": "The use-case diagram summarizes the main actions available to users and administrators within the AnticoEvent platform.",
    "Insert the login process from mobile app to backend and token response.": "The login sequence diagram summarizes the exchange between the client, authentication service, backend controller, and stored user data during session creation.",
    "Insert a sequence showing event retrieval, seat validation, reservation creation, and confirmation.": "The reservation sequence diagram summarizes how event data, seat validation, reservation creation, and confirmation are coordinated.",
    "Insert a diagram showing client devices, backend server, and MySQL database.": "The deployment diagram summarizes how the client, backend server, and MySQL database are separated at runtime.",
}


INDEX_PAGES = {
    "3.1": "10", "3.2": "10", "3.3": "11", "4.1": "15", "4.2": "17",
    "4.3": "19", "4.4": "21", "4.5": "23", "4.6": "25", "4.7": "27",
    "4.8": "29", "4.9": "30", "4.10": "30", "4.11": "30", "4.12": "30",
}


def set_para_text(paragraph, text):
    for child in list(paragraph._p):
        if child.tag != qn("w:pPr"):
            paragraph._p.remove(child)
    paragraph.add_run(text)


def insert_after(paragraph, text):
    new_p = OxmlElement("w:p")
    paragraph._p.addnext(new_p)
    new_para = Paragraph(new_p, paragraph._parent)
    new_para.style = paragraph.style
    new_para.add_run(text)
    return new_para


def main():
    doc = Document(SRC)

    for paragraph in doc.paragraphs:
        stripped = paragraph.text.strip()
        if stripped in PLACEHOLDERS:
            set_para_text(paragraph, PLACEHOLDERS[stripped])

    for paragraph in doc.paragraphs:
        match = re.match(r"^Figure\s+(\d+\.\d+)\.\s+(.+?)\t(\d+)\s*$", paragraph.text.strip())
        if match and match.group(1) in INDEX_PAGES and match.group(1) in FIGURES:
            number = match.group(1)
            set_para_text(paragraph, f"Figure {number}. {FIGURES[number][0]}\t{INDEX_PAGES[number]}")

    i = 0
    while i < len(doc.paragraphs):
        paragraph = doc.paragraphs[i]
        if "\t" in paragraph.text:
            i += 1
            continue
        match = re.match(r"^Figure\s+(\d+\.\d+)\.", paragraph.text.strip())
        if not match:
            i += 1
            continue

        number = match.group(1)
        if number not in FIGURES:
            i += 1
            continue

        title, explanation = FIGURES[number]
        set_para_text(paragraph, f"Figure {number}. {title}")

        next_paragraph = doc.paragraphs[i + 1] if i + 1 < len(doc.paragraphs) else None
        if next_paragraph is not None and next_paragraph.text.strip().startswith(f"Figure {number}"):
            set_para_text(next_paragraph, f"Figure {number} {explanation}")
            explanation_index = i + 1
        else:
            insert_after(paragraph, f"Figure {number} {explanation}")
            explanation_index = i + 1

        if number in IMPLEMENTATION and explanation_index + 1 < len(doc.paragraphs):
            implementation_paragraph = doc.paragraphs[explanation_index + 1]
            if implementation_paragraph.text.strip().startswith("Implementation note."):
                set_para_text(
                    implementation_paragraph,
                    f"Implementation note. {IMPLEMENTATION[number]}",
                )

        i += 1

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
