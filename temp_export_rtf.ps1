$text = Get-Content -Raw 'Adis_Huqi_Diploma_Thesis_Draft.md'
$text = $text -replace '\\', '\\'
$text = $text -replace '\{', '\{'
$text = $text -replace '\}', '\}'
$text = $text -replace '(?m)^---\r?\n', "\par `r`n"
$text = $text -replace '(?m)^# (.+)$', "\par\b $1\b0\par"
$text = $text -replace '(?m)^## (.+)$', "\par\b $1\b0\par"
$text = $text -replace '\*\*', ''
$text = $text -replace '\r?\n', "\par `r`n"

$rtf = "{\rtf1\ansi\deff0{\fonttbl{\f0 Times New Roman;}}\fs24 " + $text + "}"
Set-Content -Path 'Adis_Huqi_Diploma_Thesis_Draft.rtf' -Value $rtf -Encoding ASCII
here is the guideline for the theiss of my diploma u have word docs there to have some more information 
as well as have every file in memory that u will need 
 mund te perfshish teknologjite e perdorur, metodologjine agile, design patterns qe ke perdor, pjesen praktike: api endpoints implementation, unit testet etc...i ke te renditura me poshte nje strukture qe mund te perdoresh). Shiko strukturen qe te dergova, mendo planin qe do realizosh per diplomen edhe dergoja fillimisht planin profesorit nqs ta miraton si teme diplome idene tende. Nqs nuk ta miratojne mund te realizoni tema qe profesoret perkates mund t'u japin si ide.

Tema: Design and Implementation of a Cross-Platform Event Ticketing System with Mobile Application and Web Administration Panel

INTRODUCTION (5-8 pages)

├── Problem: manual ticket selling, no centralized platform, fraud

├── Goal: build a digital ticketing system (mobile + admin)

├── Objectives:

│   ├── Analyze existing solutions (Eventbrite, Ticketmaster)

│   ├── Design the architecture

│   ├── Implement mobile app + admin panel + API

│   └── Test and validate

└── Methodology: Agile, iterative development



PART I — THEORETICAL

Chapter 1: Event Management Domain (8-10 pages)

What is event management and ticketing
The digitalization of ticket sales
Problems with traditional ticketing (scalping, fraud, no analytics)
Analysis of existing platforms:
Platform

Pros

Cons

Eventbrite

Large market, easy to use

High fees, limited customization

Ticketmaster

Huge catalog

Monopolistic, expensive

Local solutions

Cheap

Poor UX, no mobile app

    •	What the student's solution brings differently

Chapter 2: Technologies Used (10-12 pages)

Mobile development
Flutter framework, Dart language
Why cross-platform (cost, single codebase)
Web development
React.js / Vue.js for admin panel
Backend
Node.js + Express
REST API architecture
MVC pattern
Database
PostgreSQL / MongoDB
Relational vs NoSQL comparison
Authentication & Security
JWT tokens
Role-based access (user, organizer, admin)
QR Code technology for ticket validation
Push notifications (Firebase Cloud Messaging)
Chapter 3: Software Engineering Concepts (8-10 pages)

Agile methodology
UML diagrams overview (use case, sequence, activity)
Design patterns (Repository, Singleton, Observer)
API design principles (RESTful conventions)


PART II — PRACTICAL

Chapter 4: Analysis & Design (10-12 pages)

Functional requirements:

ID

Requirement

Actor

F1

Register/Login

User

F2

Browse events

User

F3

Purchase ticket

User

F4

Receive QR code ticket

User

F5

View my tickets

User

F6

Create/edit events

Organizer/Admin

F7

View sales analytics

Admin

F8

Scan/validate tickets

Organizer

Non-functional requirements:

Performance, security, usability, scalability
Diagrams to include:

Use case diagram (user, organizer, admin)
ER diagram (database)
Sequence diagram (ticket purchase flow)
Activity diagram (event creation flow)
Chapter 5: Implementation (12-15 pages)

Project structure (folder organization)
Backend API — key endpoints:
POST /auth/register, POST /auth/login
GET /events, GET /events/:id
POST /tickets/purchase
GET /tickets/my-tickets
POST /events (admin)
Mobile app — key screens with screenshots:
Login / Register
Event list (home)
Event detail
Ticket purchase
My tickets (with QR code)
Admin panel — key pages with screenshots:
Dashboard (total sales, active events)
Event management (CRUD)
Ticket list / validation
User management
Key code snippets (2-3 important ones explained)
Chapter 6: Testing & Results (5-8 pages)

Unit tests (API endpoint tests)
Manual testing scenarios
User testing feedback (ask 5-10 people to try it)
Results table:
Test Case

Expected

Actual

Status

User registers

Account created

Account created

PASS

Buy ticket

QR code generated

QR code generated

PASS

Scan QR code

Ticket validated

Ticket validated

PASS

CONCLUSIONS (3-5 pages)

All objectives achieved
Personal contributions (what is original)
Limitations (payment is simulated, not real gateway)
Future work (real payments, seat selection, social sharing)
BIBLIOGRAPHY (15-25 sources)

Flutter official documentation
Node.js documentation
Books on software engineering
Research papers on digital ticketing	
REST API design references
See more
Guidelines for preparing graduate thesis (2).pdf
1.2m
19.8k


779 kB
waves
92.5k
1.0m
