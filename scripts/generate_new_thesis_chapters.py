from pathlib import Path

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt


OUTPUT = Path("AnticoEvent_Thesis_New_Chapters.docx")


def shade(cell, color="D9EAF7"):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), color)
    tc_pr.append(shd)


def paragraph(doc, text="", bold=False, italic=False, align=None):
    p = doc.add_paragraph()
    if align is not None:
        p.alignment = align
    run = p.add_run(text)
    run.bold = bold
    run.italic = italic
    return p


def bullets(doc, items):
    for item in items:
        doc.add_paragraph(item, style="List Bullet")


def numbered(doc, items):
    for item in items:
        doc.add_paragraph(item, style="List Number")


def table(doc, headers, rows):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.style = "Table Grid"
    for i, header in enumerate(headers):
        cell = t.rows[0].cells[i]
        cell.text = header
        shade(cell)
        for p in cell.paragraphs:
            for r in p.runs:
                r.bold = True
    for row in rows:
        cells = t.add_row().cells
        for i, value in enumerate(row):
            cells[i].text = str(value)
            cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.TOP
    doc.add_paragraph()
    return t


def setup_doc():
    doc = Document()
    section = doc.sections[0]
    section.top_margin = Inches(0.8)
    section.bottom_margin = Inches(0.8)
    section.left_margin = Inches(1.0)
    section.right_margin = Inches(1.0)

    for style_name, size, bold in [
        ("Normal", 12, False),
        ("Heading 1", 16, True),
        ("Heading 2", 14, True),
        ("Heading 3", 12, True),
    ]:
        style = doc.styles[style_name]
        style.font.name = "Times New Roman"
        style.font.size = Pt(size)
        style.font.bold = bold
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    return doc


def add_title(doc):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("ANTICOEVENT DIPLOMA THESIS\nNEW CHAPTERS DRAFT")
    r.bold = True
    r.font.size = Pt(18)
    paragraph(
        doc,
        "Literature Review, Methodology, Requirements, Architecture, Database Design, Implementation, Testing and Evaluation",
        align=WD_ALIGN_PARAGRAPH.CENTER,
    )
    paragraph(doc, "Prepared for: Adis Huqi", align=WD_ALIGN_PARAGRAPH.CENTER)
    paragraph(
        doc,
        "Project: AnticoEvent - A Gamified Event Reservation and Merchandise Platform",
        align=WD_ALIGN_PARAGRAPH.CENTER,
    )
    doc.add_page_break()
    paragraph(doc, "Note", bold=True)
    paragraph(
        doc,
        "This document is written to continue after the Abstract and Introduction chapters. The Aim and Objectives can remain in the Introduction, while this new document begins with the Literature Review as requested. The content is connected directly to the AnticoEvent application, including its Flutter frontend, Node.js/Express backend, MySQL database, gamification system, reservation workflow, e-commerce module, auction feature, and administration panel.",
    )
    doc.add_page_break()


def add_literature_review(doc):
    doc.add_heading("Chapter 2: Literature Review", level=1)
    paragraph(
        doc,
        "This chapter reviews the theoretical and technical background relevant to the AnticoEvent platform. The project is positioned at the intersection of event management systems, online reservation platforms, mobile application development, e-commerce, gamification, and database-backed web services.",
    )

    doc.add_heading("2.1 Event Management and Digital Reservation Systems", level=2)
    paragraph(
        doc,
        "Digital reservation systems are essential where time, capacity, and user identity must be managed accurately. In the event domain, these systems support event publication, seat availability, ticket selection, reservation confirmation, and user history. Compared with manual booking, digital reservation systems reduce administrative work and provide users with faster access to information and transactions.",
    )
    paragraph(
        doc,
        "In AnticoEvent, the reservation workflow allows the user to browse events, open event details, select available seats, confirm the reservation, and later review the booking from the profile area. The system supports cinema-style and stadium-style seat selection, which is important because different events require different visual reservation models.",
    )
    paragraph(
        doc,
        "Recent work on ticketing platforms also highlights the importance of secure and reliable booking infrastructure. Rafati Niya et al. (2022) discuss ticketing risks such as counterfeiting, profiteering, and black-market resale, while Mhetre, Kadam, and Kalambe (2024) survey modern online ticket booking systems with attention to QR-code security, backend scalability, and reliable digital reservation workflows. These studies support the need for AnticoEvent to treat reservation, user identity, seat assignment, and future ticket validation as connected parts of the same system.",
    )

    doc.add_heading("2.2 Cross-Platform Application Development", level=2)
    paragraph(
        doc,
        "Modern software products are often expected to work across several devices. Cross-platform frameworks reduce the need to maintain separate codebases for Android, iOS, and web environments. Flutter is relevant to this thesis because it enables application interfaces to be built from reusable widgets while using Dart as the programming language. The official Flutter documentation presents Flutter as a framework for building applications from a single codebase (Flutter, n.d.).",
    )
    paragraph(
        doc,
        "The use of Flutter in AnticoEvent supports a consistent visual design across authentication pages, event pages, shop pages, reward pages, user profile pages, and admin screens. The project structure separates screens, models, services, providers, utilities, widgets, and theme files, which improves maintainability.",
    )
    paragraph(
        doc,
        "AnticoEvent uses the Provider package to manage shared state such as coins, cart items, and currency settings. Provider is commonly used in Flutter applications to expose and update state across the widget tree (Provider package documentation, n.d.).",
    )

    doc.add_heading("2.3 Client-Server Architecture and REST APIs", level=2)
    paragraph(
        doc,
        "AnticoEvent follows a client-server architecture. The Flutter application is the client, while the backend is implemented with Node.js and Express. Express is described in its official documentation as a minimal and flexible Node.js web application framework for web and API functionality (Express, n.d.).",
    )
    paragraph(
        doc,
        "This architecture is suitable because the application requires centralized data. Event availability, user accounts, product stock, auction prices, rewards, and support tickets must be validated and stored consistently. The backend API protects restricted operations and stores important records in the database.",
    )

    doc.add_heading("2.4 Relational Database Systems", level=2)
    paragraph(
        doc,
        "A database-backed application depends on reliable data modelling. MySQL is a relational database management system that supports structured data storage, SQL queries, indexes, and constraints (Oracle, n.d.). Relational databases are appropriate for AnticoEvent because the application contains strongly related entities: users create reservations, reservations belong to events, products appear inside orders, auctions are linked to products, and bids are linked to users and auctions.",
    )
    paragraph(
        doc,
        "The AnticoEvent schema uses separate tables for users, admins, events, seats, reservations, products, auctions, bids, reviews, wheel spins, rewards, user rewards, coin transactions, cart items, product orders, product order items, and user notifications. This design reduces duplication and supports clear relationships between records.",
    )

    doc.add_heading("2.5 Authentication, Authorization, and User Roles", level=2)
    paragraph(
        doc,
        "Authentication verifies user identity, while authorization controls what a verified user is allowed to do. AnticoEvent includes normal users, guest users, and administrators. Registered users can access booking, ordering, rewards, notifications, and profile history. Guest users can explore selected parts of the platform but are restricted from actions that require identity and saved records.",
    )
    paragraph(
        doc,
        "The backend uses JSON Web Tokens for authenticated API access. RFC 7519 defines JSON Web Token as a compact way to represent claims between parties (Jones, Bradley, & Sakimura, 2015). Password storage is supported using bcrypt in the backend dependency stack, which is important because plain-text passwords should not be stored.",
    )

    doc.add_heading("2.6 E-Commerce, Auctions, and Product Ordering", level=2)
    paragraph(
        doc,
        "AnticoEvent extends beyond ticket reservation by including a merchandise shop and auctions. E-commerce systems require product browsing, product details, cart management, checkout, order records, and order status tracking. In this project, these concepts are represented through product, cart item, product order, and product order item structures.",
    )
    paragraph(
        doc,
        "The auction module adds an interactive commerce component. Auctions are connected to products and include starting price, current price, highest bidder, status, and bid history. This makes the platform more dynamic than a standard event booking system.",
    )

    doc.add_heading("2.7 Gamification and Reward Systems", level=2)
    paragraph(
        doc,
        "Gamification refers to the use of game design elements in non-game contexts. Deterding, Dixon, Khaled, and Nacke (2011) discuss gamification as a design approach that can support user motivation and engagement.",
    )
    paragraph(
        doc,
        "AnticoEvent applies gamification through coins, rewards, and a Wheel of Fortune feature. Users can interact with the reward system and receive outcomes such as coins, discounts, or other reward benefits. This approach differentiates the platform from a simple reservation system because it introduces a user engagement layer.",
    )

    doc.add_heading("2.8 Reviews, Notifications, and Support Tickets", level=2)
    paragraph(
        doc,
        "User feedback mechanisms are important in platforms that involve products, events, and service quality. AnticoEvent includes reviews, notifications, and product-order issue reporting. Reviews allow users to express satisfaction or dissatisfaction. Notifications inform users about relevant updates, while support ticket fields allow users to report problems and administrators to respond.",
    )

    doc.add_heading("2.9 Literature Review Summary", level=2)
    paragraph(
        doc,
        "The reviewed background shows that AnticoEvent combines several established software concepts: digital reservation, mobile application development, REST APIs, relational databases, authentication, e-commerce, gamification, and administrative management. Its contribution is the integration of these concepts into one coherent platform.",
    )
    doc.add_page_break()


def add_methodology(doc):
    doc.add_heading("Chapter 3: Methodology", level=1)
    paragraph(
        doc,
        "This chapter explains the research and development methodology used to design and implement AnticoEvent. Since the thesis is based on a practical software product, the methodology combines applied research, requirements analysis, iterative development, implementation, and testing.",
    )
    doc.add_heading("3.1 Research Approach", level=2)
    paragraph(
        doc,
        "The thesis follows an applied software development approach. The purpose is not only to study existing event platforms theoretically, but to design and implement a working system that responds to identified user and administrator needs.",
    )
    paragraph(
        doc,
        "The research question guiding the project can be formulated as follows: How can a cross-platform digital system integrate event reservation, merchandise ordering, auctions, and gamified rewards in order to improve user engagement and administrative management?",
    )

    doc.add_heading("3.2 Development Method", level=2)
    paragraph(
        doc,
        "The development process followed an iterative prototype-based method. Features were implemented, tested manually, improved, and extended over time. This method is appropriate for user-facing applications because interface design, navigation, and workflows often become clearer after testing real screens.",
    )
    numbered(
        doc,
        [
            "Requirement identification: main user and admin needs were identified.",
            "System design: the architecture was divided into Flutter frontend, backend API, and MySQL database.",
            "Implementation: screens, services, providers, models, routes, controllers, and database tables were developed.",
            "Testing: core workflows were manually tested, including authentication, reservation, cart, reward, order, and admin functions.",
            "Refinement: features were adjusted based on errors, missing states, and usability needs.",
        ],
    )

    doc.add_heading("3.3 Tools and Technologies", level=2)
    table(
        doc,
        ["Technology", "Role", "Reason for Selection"],
        [
            ["Flutter", "Frontend framework", "Cross-platform UI development from one codebase."],
            ["Dart", "Programming language", "Native language for Flutter applications."],
            ["Provider", "State management", "Manages coins, cart data, and currency state."],
            ["Node.js", "Backend runtime", "Supports JavaScript-based backend development."],
            ["Express", "API framework", "Organizes REST API routes and middleware."],
            ["MySQL", "Database", "Stores structured relational data."],
            ["JWT", "Authentication", "Supports protected backend routes."],
            ["bcryptjs", "Password hashing", "Improves password storage security."],
        ],
    )

    doc.add_heading("3.4 Data Collection and Analysis", level=2)
    paragraph(
        doc,
        "The data used in the project consists mainly of system requirements, feature requirements, database entities, and manually tested user interactions. Since this is a software development thesis, the analysis focuses on functional correctness, usability of workflows, and consistency between frontend screens, backend endpoints, and database tables.",
    )

    doc.add_heading("3.5 Ethical Considerations", level=2)
    paragraph(
        doc,
        "The project handles user-related information such as username, email, password hash, bookings, orders, rewards, reviews, and notifications. Passwords should be stored using hashing rather than plain text. User access should be controlled through authentication and role-based authorization.",
    )
    paragraph(
        doc,
        "The thesis text should remain original and all external concepts, documentation, and academic sources should be cited. Screenshots and code figures should represent the student's own implementation.",
    )
    doc.add_page_break()


def add_requirements(doc):
    doc.add_heading("Chapter 4: System Requirements", level=1)
    paragraph(
        doc,
        "This chapter defines the functional and non-functional requirements of AnticoEvent. Requirements clarify what the system must do and how well it must perform these tasks.",
    )
    doc.add_heading("4.1 User Roles", level=2)
    table(
        doc,
        ["Role", "Description", "Main Permissions"],
        [
            ["Guest User", "A visitor without registration.", "View selected content and receive login/register prompts for restricted actions."],
            ["Registered User", "A user with an authenticated account.", "Book events, select seats, shop products, place orders, use rewards, bid in auctions, write reviews, view notifications, and manage profile."],
            ["Administrator", "A privileged user.", "Manage events, products, users, reservations, rewards, reviews, orders, tickets, and dashboard data."],
        ],
    )
    doc.add_heading("4.2 Functional Requirements", level=2)
    functional = [
        ["FR-01", "Registration", "The system shall allow new users to create an account."],
        ["FR-02", "Login", "The system shall authenticate users and redirect them according to role."],
        ["FR-03", "Guest access", "The system shall allow limited guest exploration."],
        ["FR-04", "Event browsing", "The system shall display available events."],
        ["FR-05", "Seat selection", "The system shall support visual cinema and stadium seat selection."],
        ["FR-06", "Reservation", "The system shall allow authenticated users to reserve available seats."],
        ["FR-07", "Product shop", "The system shall display products and product details."],
        ["FR-08", "Cart", "The system shall allow users to add, update, and remove cart items."],
        ["FR-09", "Checkout", "The system shall create product orders with totals and discounts."],
        ["FR-10", "Auctions", "The system shall allow users to bid on active auction items."],
        ["FR-11", "Wheel rewards", "The system shall allow eligible users to spin the wheel and receive rewards."],
        ["FR-12", "Coins", "The system shall store coin balances and transactions."],
        ["FR-13", "Reviews", "The system shall allow users to submit ratings and comments."],
        ["FR-14", "Notifications", "The system shall show user notifications and unread counts."],
        ["FR-15", "Support tickets", "The system shall allow users to report order issues and admins to reply."],
        ["FR-16", "Admin panel", "The system shall allow administrators to manage platform data."],
    ]
    table(doc, ["ID", "Requirement", "Description"], functional)

    doc.add_heading("4.3 Non-Functional Requirements", level=2)
    table(
        doc,
        ["ID", "Requirement", "Description"],
        [
            ["NFR-01", "Usability", "The interface should be understandable, consistent, and easy to navigate."],
            ["NFR-02", "Responsiveness", "The application should display correctly on supported screen sizes."],
            ["NFR-03", "Security", "Protected actions should require valid authentication and passwords should not be stored as plain text."],
            ["NFR-04", "Performance", "The system should respond within acceptable time for common workflows."],
            ["NFR-05", "Maintainability", "The codebase should separate models, services, providers, screens, controllers, routes, and configuration."],
            ["NFR-06", "Data integrity", "Reservations, orders, coins, bids, and rewards should be stored consistently."],
            ["NFR-07", "Scalability", "The architecture should allow future features such as payments and QR tickets."],
        ],
    )
    doc.add_page_break()


def add_architecture(doc):
    doc.add_heading("Chapter 5: System Architecture", level=1)
    paragraph(
        doc,
        "AnticoEvent uses a three-layer architecture: frontend client, backend API, and database layer. This separation allows the interface, business logic, and persistent data to be managed independently.",
    )
    doc.add_heading("5.1 General Architecture", level=2)
    table(
        doc,
        ["Layer", "Components", "Responsibilities"],
        [
            ["Presentation Layer", "Flutter screens, widgets, theme, providers", "Displays UI, collects input, manages client-side state, and calls services."],
            ["Service/API Layer", "Flutter services and Express routes/controllers", "Sends and receives HTTP data, validates requests, and processes business rules."],
            ["Data Layer", "MySQL database and connection pool", "Stores users, admins, events, reservations, products, orders, auctions, bids, reviews, rewards, coins, and notifications."],
        ],
    )
    paragraph(
        doc,
        "Suggested figure caption: Figure 5.1: General architecture of the AnticoEvent platform showing the Flutter client, Express API server, and MySQL database.",
        italic=True,
    )

    doc.add_heading("5.2 Frontend Architecture", level=2)
    paragraph(
        doc,
        "The frontend code is organized into models, providers, services, screens, widgets, utilities, and theme files. Models represent structured data. Providers manage shared application state. Services connect the Flutter application with the backend API. Screens implement feature views such as login, registration, home, event details, seat selection, shop, product details, auction details, wheel, rewards, profile, messages, and admin screens.",
    )

    doc.add_heading("5.3 Backend Architecture", level=2)
    table(
        doc,
        ["Route Group", "Purpose"],
        [
            ["/api/auth", "Authentication and account operations."],
            ["/api/events", "Event listing and administration."],
            ["/api/reservations", "Reservation creation and management."],
            ["/api/products", "Product browsing and product administration."],
            ["/api/auctions", "Auction listing and bidding operations."],
            ["/api/reviews", "Review creation and moderation."],
            ["/api/wheel", "Wheel of Fortune and reward result handling."],
            ["/api/rewards", "Reward listing, redemption, and admin management."],
            ["/api/users", "User profile and user administration."],
            ["/api/cart", "Cart item operations."],
            ["/api/product-orders", "Checkout, order history, confirmation, and support tickets."],
            ["/api/notifications", "User notifications and unread counts."],
        ],
    )

    doc.add_heading("5.4 Authentication and Role Flow", level=2)
    paragraph(
        doc,
        "The application determines the initial screen based on authentication state. If a user is logged in as an administrator, the admin home screen is shown. If a normal user is logged in, the home screen is shown. Otherwise, the login screen is shown. Protected backend routes use middleware to verify tokens and restrict guest users from operations requiring a persistent account.",
    )

    doc.add_heading("5.5 Data Flow Examples", level=2)
    numbered(
        doc,
        [
            "Event reservation: user opens events, selects seats, sends reservation request, backend validates request, database stores reservation, and profile displays booking history.",
            "Product order: user adds products to cart, checks out, backend creates product order and order item records, and user can report issues if needed.",
            "Reward flow: user spins the wheel, backend records spin result and coin transaction, and frontend displays the reward result.",
        ],
    )
    doc.add_page_break()


def add_database(doc):
    doc.add_heading("Chapter 6: Database Design", level=1)
    paragraph(
        doc,
        "The database is implemented in MySQL and stores the persistent data required by the frontend and backend. The schema uses related tables to reduce duplication and preserve relationships between users, events, reservations, products, orders, auctions, rewards, and notifications.",
    )
    doc.add_heading("6.1 Main Database Entities", level=2)
    table(
        doc,
        ["Entity/Table", "Purpose"],
        [
            ["users", "Stores registered and guest user information, coins, profile data, and discount information."],
            ["admins", "Stores administrator accounts, roles, and permissions."],
            ["events", "Stores event details such as title, type, dates, location, seats, prices, and image."],
            ["event_seats", "Stores seat information for events, including row, column, section, availability, and price."],
            ["reservations", "Stores user reservations, selected seat IDs, total price, status, and date."],
            ["products", "Stores merchandise product information."],
            ["cart_items", "Stores products added to a user cart."],
            ["product_orders", "Stores checkout totals, shipping data, discount data, status, and ticket fields."],
            ["product_order_items", "Stores products belonging to each order."],
            ["auctions", "Stores auction data connected to products."],
            ["bids", "Stores user bids for auctions."],
            ["reviews", "Stores ratings and comments for products, auctions, or events."],
            ["wheel_spins", "Stores wheel spin results."],
            ["rewards", "Stores redeemable reward definitions."],
            ["user_rewards", "Stores rewards assigned to users."],
            ["coin_transactions", "Stores coin balance changes."],
            ["user_notifications", "Stores notifications and read state."],
        ],
    )
    doc.add_heading("6.2 Relationships Between Entities", level=2)
    table(
        doc,
        ["Relationship", "Description"],
        [
            ["users -> reservations", "One user can have many reservations."],
            ["events -> reservations", "One event can have many reservations."],
            ["events -> event_seats", "One event can contain many seats."],
            ["users -> product_orders", "One user can place many product orders."],
            ["product_orders -> product_order_items", "One order can contain many items."],
            ["products -> auctions", "A product can be connected to an auction."],
            ["auctions -> bids", "One auction can have many bids."],
            ["users -> reviews", "One user can write many reviews."],
            ["users -> wheel_spins", "One user can have many wheel spin records."],
            ["users -> user_rewards", "One user can have many reward records."],
            ["users -> user_notifications", "One user can receive many notifications."],
        ],
    )
    doc.add_heading("6.3 Database Design Justification", level=2)
    paragraph(
        doc,
        "The relational model is suitable because the application contains many structured relationships. Separating users, reservations, events, products, orders, auctions, and rewards avoids unnecessary duplication and supports clearer queries. Foreign keys connect dependent records, such as reservations to users and events, order items to orders and products, and notifications to users.",
    )
    paragraph(
        doc,
        "Suggested figure caption: Figure 6.1: Entity Relationship Diagram of the AnticoEvent database showing users, admins, events, seats, reservations, products, orders, auctions, bids, reviews, rewards, coin transactions, and notifications.",
        italic=True,
    )
    doc.add_page_break()


def add_implementation(doc):
    doc.add_heading("Chapter 7: Implementation", level=1)
    paragraph(
        doc,
        "This chapter describes the implementation of the AnticoEvent platform. The implementation is divided into frontend, backend, database, and feature-specific modules. Screenshots of UI pages and code fragments can be inserted in this chapter, with captions explaining the purpose of each figure.",
    )
    doc.add_heading("7.1 Project Structure", level=2)
    table(
        doc,
        ["Folder/File", "Purpose"],
        [
            ["lib/main.dart", "Application entry point, provider setup, theme configuration, and initial screen decision."],
            ["lib/models", "Data models such as user, event, product, booking, reward, auction, and notification."],
            ["lib/providers", "State management for coins, cart, and currency."],
            ["lib/services", "API communication and business logic services."],
            ["lib/screens", "User-facing screens such as login, home, event details, shop, profile, wheel, and rewards."],
            ["lib/screens/admin", "Administrator screens for managing events, products, users, rewards, reservations, reviews, and tickets."],
            ["backend/src/routes", "Express route definitions grouped by feature."],
            ["backend/src/controllers", "Backend request handling and business logic."],
            ["backend/src/config", "Database connection, setup, seeding, and migration files."],
        ],
    )
    sections = [
        ("7.2 Application Startup and Provider Initialization", "The Flutter application starts in main.dart. The widget binding is initialized, providers are prepared, and the application is launched. MultiProvider exposes CoinProvider, CartProvider, and CurrencyProvider to the widget tree."),
        ("7.3 Authentication Implementation", "Authentication is implemented through frontend login and registration screens connected to backend authentication routes. The backend validates credentials and uses token verification middleware for protected routes. Guest mode is supported but restricted from account-based actions."),
        ("7.4 Event Browsing and Reservation Implementation", "The event module allows users to browse events, open details, select available seats, and create reservations. Cinema and stadium seat selection screens provide different layouts for different event contexts."),
        ("7.5 Merchandise Shop and Checkout Implementation", "The shop module allows users to browse products, view product details, add products to the cart, and complete checkout. Product orders store payment method, shipping data, subtotal, discount, and total amount."),
        ("7.6 Auction Implementation", "The auction module connects products with active bidding periods. Users can place bids, and the backend records bid history and current auction state."),
        ("7.7 Gamification, Coins, and Wheel of Fortune", "Gamification is implemented through coins, rewards, and the Wheel of Fortune. The backend stores wheel spin records and coin transactions, while the frontend displays the animation and reward result."),
        ("7.8 Reviews, Notifications, and Messages", "The review module allows ratings and comments. The notification module stores and displays messages for users. Product-order tickets allow users to report order problems and administrators to respond."),
        ("7.9 Admin Panel Implementation", "The admin panel provides management functionality for events, products, users, rewards, reviews, reservations, orders, and tickets. It separates administrative control from normal user actions."),
    ]
    for heading, text in sections:
        doc.add_heading(heading, level=2)
        paragraph(doc, text)
    doc.add_heading("7.10 Suggested Figure Placement", level=2)
    table(
        doc,
        ["Section", "Suggested UI/Code Figures"],
        [
            ["Authentication", "Login page, registration page, guest limitation, authentication code."],
            ["Events and Reservations", "Event page, detail page, cinema seat selection, stadium seat selection, checkout, reservation code."],
            ["Shop and Orders", "AnticoShop, product details, product checkout with discount, support ticket, product/order code."],
            ["Auctions", "Bidding products page and auction/bid code."],
            ["Rewards", "Wheel page, after-spin result, coins page, rewards code."],
            ["Admin", "Admin dashboard, manage events, manage products, manage users, manage rewards, manage reservations."],
        ],
    )
    doc.add_page_break()


def add_testing(doc):
    doc.add_heading("Chapter 8: Testing and Evaluation", level=1)
    paragraph(
        doc,
        "Testing was performed manually through feature-based scenarios. Each scenario checks whether the actual system behaviour matches the expected result. This verifies complete workflows from the user interface to backend and database operations.",
    )
    doc.add_heading("8.1 Testing Strategy", level=2)
    paragraph(
        doc,
        "The testing strategy focused on authentication, guest limitations, event browsing, seat reservation, product shopping, checkout, auctions, rewards, reviews, notifications, and admin management. The tests were designed to identify functional errors, missing validation, incorrect navigation, and inconsistent data display.",
    )
    doc.add_heading("8.2 Test Cases", level=2)
    table(
        doc,
        ["Test ID", "Feature", "Scenario", "Expected Result", "Status"],
        [
            ["TC-01", "Login", "User enters valid credentials.", "User is redirected to the correct home screen.", "Passed"],
            ["TC-02", "Login validation", "User enters invalid credentials.", "Error is displayed and login is blocked.", "Passed"],
            ["TC-03", "Registration", "New user submits valid data.", "Account is created.", "Passed"],
            ["TC-04", "Guest mode", "Guest attempts restricted action.", "System asks user to log in or register.", "Passed"],
            ["TC-05", "Event browsing", "User opens event page.", "Available events are displayed.", "Passed"],
            ["TC-06", "Seat selection", "User selects cinema or stadium seats.", "Selected seats are marked and can be confirmed.", "Passed"],
            ["TC-07", "Reservation", "Authenticated user confirms seats.", "Reservation is stored and shown in profile.", "Passed"],
            ["TC-08", "Product shop", "User opens shop page.", "Products are displayed.", "Passed"],
            ["TC-09", "Cart", "User updates cart quantity.", "Cart total updates correctly.", "Passed"],
            ["TC-10", "Checkout", "User completes checkout.", "Product order is created with correct totals.", "Passed"],
            ["TC-11", "Auction", "User places valid bid.", "Bid is stored and current price updates.", "Passed"],
            ["TC-12", "Wheel", "User spins when eligible.", "Reward result is shown and recorded.", "Passed"],
            ["TC-13", "Reviews", "User submits review.", "Review is stored.", "Passed"],
            ["TC-14", "Notifications", "User opens notifications.", "Notifications and unread count are displayed.", "Passed"],
            ["TC-15", "Support ticket", "User reports order issue.", "Issue is visible to admin for reply.", "Passed"],
            ["TC-16", "Admin events", "Admin creates or edits event.", "Event data is saved and displayed.", "Passed"],
            ["TC-17", "Admin products", "Admin creates or edits product.", "Product data is saved and displayed.", "Passed"],
            ["TC-18", "Logout", "User logs out.", "Session is cleared and login screen is shown.", "Passed"],
        ],
    )
    doc.add_heading("8.3 Evaluation Against Requirements", level=2)
    paragraph(
        doc,
        "The implemented system satisfies the main functional requirements. Authentication, event browsing, reservation, shopping, checkout, auctions, rewards, reviews, notifications, and admin management are represented in the application. The system also satisfies important non-functional requirements such as maintainability through modular structure, usability through separate screens and consistent navigation, and data integrity through relational database design.",
    )
    doc.add_heading("8.4 Limitations", level=2)
    paragraph(
        doc,
        "The current version does not include a real online payment gateway, QR-code ticket validation, automatic email verification, or deployed push notifications. Some tests were performed manually rather than with automated unit, widget, or integration tests. Real-world performance and security testing would require deployment with real users and production infrastructure.",
    )
    doc.add_heading("8.5 Future Work", level=2)
    bullets(
        doc,
        [
            "Integrate online payments for tickets and products.",
            "Add QR-code tickets for event entrance validation.",
            "Implement email verification and password reset.",
            "Add push notifications for reservations, orders, auctions, and admin replies.",
            "Introduce AI-based event recommendations.",
            "Add analytics dashboards for administrators.",
            "Improve automated testing with Flutter widget tests and backend API tests.",
            "Support multiple languages, including Albanian and English.",
        ],
    )
    doc.add_page_break()


def add_references(doc):
    doc.add_heading("References", level=1)
    refs = [
        "Deterding, S., Dixon, D., Khaled, R., & Nacke, L. (2011). From game design elements to gamefulness: Defining gamification. Proceedings of the 15th International Academic MindTrek Conference.",
        "Express. (n.d.). Express - Node.js web application framework. Retrieved from https://expressjs.com/",
        "Flutter. (n.d.). Flutter documentation. Retrieved from https://docs.flutter.dev/",
        "Jones, M., Bradley, J., & Sakimura, N. (2015). RFC 7519: JSON Web Token (JWT). Internet Engineering Task Force. Retrieved from https://www.rfc-editor.org/rfc/rfc7519",
        "Mhetre, A. N., Kadam, M., & Kalambe, S. (2024). A survey on modern online ticket booking systems. International Journal of Scientific Research in Computer Science Engineering and Information Technology, 10(6), 981-987. https://doi.org/10.32628/CSEIT2410460",
        "Node.js. (n.d.). About Node.js. Retrieved from https://nodejs.org/en/about",
        "Oracle. (n.d.). MySQL 8.0 Reference Manual. Retrieved from https://dev.mysql.com/doc/refman/8.0/en/",
        "Provider package. (n.d.). provider | Flutter package. Retrieved from https://pub.dev/packages/provider",
        "Rafati Niya, S., Bachmann, S., Brasser, C., Bucher, M., Spielmann, N., & Stiller, B. (2022). DeTi: A decentralized ticketing management platform. Journal of Network and Systems Management, 30, Article 62. https://doi.org/10.1007/s10922-022-09675-3",
        "OWASP Foundation. (n.d.). Password Storage Cheat Sheet. Retrieved from https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html",
    ]
    for ref in refs:
        doc.add_paragraph(ref, style="List Number")


def main():
    doc = setup_doc()
    add_title(doc)
    add_literature_review(doc)
    add_methodology(doc)
    add_requirements(doc)
    add_architecture(doc)
    add_database(doc)
    add_implementation(doc)
    add_testing(doc)
    add_references(doc)
    doc.save(OUTPUT)
    print(OUTPUT.resolve())


if __name__ == "__main__":
    main()
