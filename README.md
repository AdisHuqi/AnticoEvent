# 🎉 AnticoEvent - Event Reservation & Merchandise Platform

## Developer
- **Adis Huqi**

---

## 📱 Application Description

**AnticoEvent** is a gamified Flutter application that combines event ticketing, merchandise shopping, and an engaging daily Wheel of Fortune reward system. The platform provides users with an intuitive interface to browse and book tickets for upcoming events, purchase merchandise, spin the daily wheel for rewards, and manage their profile.

### Core Functionality:
- **🔐 Authentication System** - Login, registration, and guest mode access
- **🎫 Event Management** - Browse, view details, and book event tickets (max 5 per user per event)
- **🛍️ Merchandise Store** - Browse products by category with shopping cart functionality
- **🎡 Wheel of Fortune** - Daily spin for rewards including discounts, free tickets, vouchers, and VIP passes
- **👤 User Profiles** - Track bookings, collected rewards, and personal information
- **📊 Real-time Updates** - Live reward tracking and booking confirmations

---

## 💻 Technologies Used

### Framework & Language
- **Flutter** - Cross-platform mobile framework
- **Dart** - Programming language for Flutter

### Backend
- **Node.js** - Server runtime
- **Express** - REST API framework
- **MySQL** - Database
- **JWT** - Authentication tokens

### Dependencies
- **provider** (^6.0.0) - State management
- **intl** (^0.19.0) - Internationalization and date formatting
- **http** (^1.1.0) - HTTP client for API integration
- **shared_preferences** (^2.2.0) - Local data persistence
- **cupertino_icons** (^1.0.2) - iOS-style icons

### Development Tools
- **Flutter SDK** (>=3.0.0 <4.0.0)
- **Dart SDK** (included with Flutter)

### Architecture
- **MVC Pattern** - Models, Services, and Screens separation
- **Provider Pattern** - Efficient state management
- **Clean Code** - Modular, scalable structure

---

## 📁 Project Structure

```
AnticoEvent/
??? backend/                           # Node.js + Express + MySQL backend
├── lib/
│   ├── main.dart                          # App entry point & theme configuration
│   ├── models/                            # Data models
│   │   ├── user.dart                      # User model with guest support
│   │   ├── event.dart                     # Event model with utilities
│   │   ├── product.dart                   # Product & CartItem models
│   │   ├── booking.dart                   # Booking model
│   │   ├── auction.dart                   # Auction model
│   │   ├── reward.dart                    # Reward model
│   │   └── coin_reward.dart               # Coin reward model
│   │
│   ├── providers/                         # State management
│   │   ├── cart_provider.dart             # Shopping cart state
│   │   └── coin_provider.dart             # Coins/rewards state
│   │
│   ├── services/                          # Business logic
│   │   ├── auth_service.dart              # Authentication service
│   │   ├── auth_service_backend.dart      # Backend auth integration
│   │   ├── event_service_backend.dart     # Event data service
│   │   ├── product_service_backend.dart   # Product data service
│   │   ├── auction_service_backend.dart   # Auction service
│   │   ├── reward_service_backend.dart    # Reward service
│   │   └── api_client.dart                # HTTP client
│   │
│   ├── screens/                           # UI screens
│   │   ├── home_screen.dart               # Event listing & booking
│   │   ├── shop_screen.dart               # Merchandise store
│   │   ├── wheel_screen.dart              # Daily wheel of fortune
│   │   ├── profile_screen.dart            # User profile & history
│   │   ├── login_screen.dart              # Authentication
│   │   ├── register_screen.dart           # User registration
│   │   ├── event_details_screen.dart      # Event details & booking
│   │   ├── product_details_screen.dart    # Product details
│   │   ├── bidding_details_screen.dart    # Auction details
│   │   ├── cinema_seat_selection_screen.dart   # Seat selection
│   │   ├── stadium_seat_selection_screen.dart  # Seat selection
│   │   ├── reward_shop_screen.dart        # Redeem rewards
│   │   └── admin/                         # Admin screens
│   │
│   ├── theme/                             # UI theme & styling
│   │   ├── app_colors.dart                # Color palette
│   │   └── app_theme.dart                 # Theme configuration
│   │
│   ├── utils/                             # Utilities
│   │   └── mock_data.dart                 # Sample data for development
│   │
│   └── widgets/                           # Reusable UI components
│       ├── coin_display.dart              # Coin/reward display
│       ├── result_popup.dart              # Popup notifications
│       └── ...                            # Other UI components
│
├── assets/
│   ├── images/                            # Event & product images
│   │   ├── 2.0x/                          # 2x resolution assets
│   │   ├── 3.0x/                          # 3x resolution assets
│   │   └── [image files]
│   ├── Videos/                            # Demo videos
│   └── antico_event_logo.png              # App logo
│
├── scripts/                               # Development scripts
│   ├── seed_auctions.dart
│   ├── seed_events.dart
│   ├── seed_products.dart
│   └── seed_rewards.dart
│
├── android/                               # Android native configuration
├── ios/                                   # iOS native configuration
├── web/                                   # Web version configuration
│
├── pubspec.yaml                           # Dependencies & project config
├── analysis_options.yaml                  # Dart linting rules
└── README.md                              # This file
```

---

## 🚀 Installation & Run Instructions

### Prerequisites
Ensure you have installed:
- **Flutter SDK** (latest stable version)
- **Dart SDK** (comes with Flutter)
- **Android Studio** or **Xcode** (for mobile development)
- **Node.js** (v14+)
- **MySQL** (v5.7+)

### Installation Steps

#### 1. Extract the Project
```bash
# Navigate to the project folder
cd path/to/Adis_Huqi_AnticoEvent
```

#### 2. Get Dependencies
```bash
flutter pub get
```

#### 3. Start the Backend (from this same project)
The backend now lives inside this repository at `backend/`, so you do not need a separate project folder.
```bash
cd backend
npm install
# Configure MySQL credentials in backend/.env if needed
npm run db:setup
npm run db:seed
npm run dev
```
Backend runs at: `http://localhost:5000`

#### 4. Run the Flutter Application (in a new terminal)

**For Android:**
```bash
flutter run -d android
```

**For iOS:**
```bash
flutter run -d ios
```

**For Web (if configured):**
```bash
flutter run -d chrome
```

### Quick Start (Copy & Paste)
```bash
cd C:\Users\User\Desktop\Adis_Huqi_AnticoEvent
flutter pub get
flutter run
```

---

## 🎮 Testing the Application

### Demo Account
- **Email**: `demo@anticoplatform.com`
- **Password**: `password123`

### Admin Account
- Admin credentials are configured privately in `backend/.env`.

### Features to Test

#### 1. Authentication
- [ ] Login with demo account
- [ ] Register new account
- [ ] Continue as Guest

#### 2. Wheel of Fortune
- [ ] Spin the daily wheel (first screen)
- [ ] Verify reward popup
- [ ] Check reward tracking

#### 3. Event Booking
- [ ] Browse events on home screen
- [ ] Tap event for details
- [ ] Select tickets (1-5 max)
- [ ] Complete booking
- [ ] View booking in profile

#### 4. Merchandise Store
- [ ] Browse products by category
- [ ] Add items to cart
- [ ] Adjust quantities
- [ ] View cart summary

#### 5. User Profile
- [ ] View personal information
- [ ] Check booking history
- [ ] View collected rewards
- [ ] Check reward expiration dates

#### 6. Special Features
- [ ] Try cinema seat selection
- [ ] Try stadium seat selection
- [ ] Access admin features (if available)

### 📹 Demo Video

A demo video showcasing the features and testing scenarios of the application can be found in the `assets/Videos/` folder.

---

## 📊 Key Features Explained

### 🔐 Authentication System
- **Login**: Validate user credentials
- **Register**: Create new user account with email validation
- **Guest Mode**: Access platform without account creation
- **Profile Management**: Update personal information

### 🎫 Smart Event Booking
- **Smart Limit System**: Maximum 5 tickets per user per event
- **Real-time Confirmation**: Instant booking feedback
- **Flexible Seat Selection**: Cinema and stadium seat mapping
- **Booking History**: Track all past bookings

### 🎡 Wheel of Fortune (Main Feature)
- **Daily Spin Mechanic**: One spin per day per user
- **5 Reward Types**:
  - 10% Discount
  - Free Ticket
  - €5 Voucher
  - VIP Pass
  - No Reward
- **Reward Tracking**: View collected rewards with expiration dates
- **Animation**: Smooth, engaging wheel rotation

### 🛍️ Merchandise Store
- **Category Browsing**: Filter products by type
- **Shopping Cart**: Add/remove items, manage quantities
- **Cart Management**: View total, proceed to checkout

### 👤 User Profile
- **Personal Information**: View and manage profile details
- **Booking History**: Complete list of all bookings
- **Reward Tracking**: Active and expired rewards
- **Account Management**: Logout and preferences

---

## 🔧 Configuration

### Custom Configuration
All configuration files are in the root directory:
- **pubspec.yaml** - Manage dependencies
- **analysis_options.yaml** - Lint rules

### Firebase Integration (Optional)
The project is structured to support Firebase integration:
- Replace mock data in `utils/mock_data.dart`
- Configure Firebase in `pubspec.yaml`
- Update services in `services/` folder

---

## 📸 Screenshots

The `screenshots/` folder should contain at least 3 screenshots showing:
1. Authentication screens (Login/Register)
2. Wheel of Fortune spinner
3. Event booking interface
4. Merchandise store
5. User profile

---

## Support & Ownership

### Developed By
- **Adis Huqi**

### Code Quality
- Clean architecture with separation of concerns
- Provider pattern for efficient state management
- Comprehensive error handling
- Input validation on all forms
- Responsive design for various screen sizes

---


---

## 🎯 Future Enhancements

- [ ] Firebase backend integration
- [ ] Push notifications
- [ ] Payment gateway integration
- [ ] Social sharing features
- [ ] Advanced analytics
- [ ] Multi-language support
- [ ] Dark mode theme
- [ ] Offline functionality

---

## 📞 Contact
For questions or issues, please contact the development team.

---



