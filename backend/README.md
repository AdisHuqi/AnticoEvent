# AnticoPlatform Backend

Complete Node.js + Express + MySQL backend for the AnticoPlatform application.

## 🚀 Features

- **User Authentication**: Login/Signup with JWT
- **Admin Management**: Separate admin login/signup with role-based access
- **Events Management**: Create, read, update, delete events with seat selection
- **Reservations**: Book event seats with coin-based payment
- **Auctions**: Create and manage auctions with real-time bidding
- **Products**: Product catalog with categories
- **Reviews**: Rate and review products, auctions, and events
- **Rewards System**: Earn and redeem rewards with coins
- **Wheel Spins**: Lucky wheel with coin rewards
- **Coin System**: Coin transactions and balance management

## 📋 Prerequisites

- **Node.js** (v14 or higher)
- **MySQL** (v5.7 or higher)
- **npm** or **yarn**
- **Postman** (for API testing)

## 🔧 Installation

### 1. Open the Backend Folder
```bash
cd c:\Users\User\Desktop\viti3\Adis_Huqi_AnticoEvent\backend
```

### 2. Install Dependencies
```bash
npm install
```

### 3. Configure Environment Variables
Edit `.env` file with your MySQL credentials:
```
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=anticoplatform
ADMIN_USERNAME=admin
ADMIN_EMAIL=your_private_admin_email
ADMIN_PASSWORD=your_private_admin_password
ADMIN_SIGNUP_TOKEN=your_private_setup_token
```

### 4. Create Database and Tables
```bash
npm run db:setup
```

### 5. Seed Demo Data
```bash
npm run db:seed
```

Demo credentials:
- `demo@anticoplatform.com` / `password123`
- Admin credentials are configured privately in `.env`.

### 6. Start the Server
**Development Mode** (with auto-reload):
```bash
npm run dev
```

**Production Mode**:
```bash
npm start
```

Server will run on `http://localhost:5000`

## 📁 Project Structure

```
backend/
├── src/
│   ├── config/
│   │   ├── database.js         # MySQL connection pool
│   │   └── setupDatabase.js    # Database initialization
│   ├── controllers/            # Request handlers
│   │   ├── authController.js
│   │   ├── eventController.js
│   │   ├── reservationController.js
│   │   ├── productController.js
│   │   ├── auctionController.js
│   │   ├── reviewController.js
│   │   ├── wheelController.js
│   │   ├── rewardController.js
│   │   └── userController.js
│   ├── routes/                 # API endpoints
│   │   ├── auth.js
│   │   ├── events.js
│   │   ├── reservations.js
│   │   ├── products.js
│   │   ├── auctions.js
│   │   ├── reviews.js
│   │   ├── wheel.js
│   │   ├── rewards.js
│   │   └── users.js
│   ├── middleware/
│   │   └── auth.js             # JWT verification
│   └── index.js                # Server entry point
├── .env                        # Environment variables
├── .gitignore
├── package.json
└── README.md
```

## 🔐 Authentication

### User Signup
```http
POST /api/auth/user/signup
Content-Type: application/json

{
  "username": "john_doe",
  "email": "john@example.com",
  "password": "password123",
  "full_name": "John Doe",
  "phone": "1234567890"
}
```

### User Login
```http
POST /api/auth/user/login
Content-Type: application/json

{
  "email": "john@example.com",
  "password": "password123"
}
```

**Response**:
```json
{
  "message": "Login successful",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": 1,
    "username": "john_doe",
    "email": "john@example.com",
    "full_name": "John Doe",
    "coins": 0
  }
}
```

### Admin Login
```http
POST /api/auth/admin/login
Content-Type: application/json

{
  "email": "<private admin email>",
  "password": "<private admin password>"
}
```

## 🎫 API Endpoints

### Events
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/events` | - | Get all events |
| GET | `/api/events/:id` | - | Get event details |
| GET | `/api/events/:id/seats` | - | Get event seats |
| POST | `/api/events` | Admin | Create event |
| PUT | `/api/events/:id` | Admin | Update event |
| DELETE | `/api/events/:id` | Admin | Delete event |

### Reservations
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/api/reservations` | User | Create reservation |
| GET | `/api/reservations/user/:userId` | User | Get user reservations |
| GET | `/api/reservations/:id` | User | Get reservation details |
| PUT | `/api/reservations/:id` | User | Update reservation |
| DELETE | `/api/reservations/:id` | User | Cancel reservation |

### Products
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/products` | - | Get all products |
| GET | `/api/products/:id` | - | Get product details |
| GET | `/api/products/category/:category` | - | Get products by category |
| POST | `/api/products` | Admin | Create product |
| PUT | `/api/products/:id` | Admin | Update product |
| DELETE | `/api/products/:id` | Admin | Delete product |

### Auctions
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/auctions` | - | Get active auctions |
| GET | `/api/auctions/:id` | - | Get auction details |
| GET | `/api/auctions/:id/bids` | - | Get auction bids |
| POST | `/api/auctions/:id/bid` | User | Place bid |
| POST | `/api/auctions` | Admin | Create auction |
| PUT | `/api/auctions/:id` | Admin | Update auction |
| DELETE | `/api/auctions/:id` | Admin | Delete auction |

### Reviews
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/reviews/:type/:id` | - | Get reviews (product/auction/event) |
| POST | `/api/reviews` | User | Create review |
| PUT | `/api/reviews/:id` | User | Update review |
| DELETE | `/api/reviews/:id` | User | Delete review |

### Wheel
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/api/wheel/spin` | User | Spin wheel |
| GET | `/api/wheel/history/:userId` | User | Get spin history |

### Rewards
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/rewards` | - | Get all rewards |
| GET | `/api/rewards/:id` | - | Get reward details |
| GET | `/api/rewards/user/:userId` | User | Get user rewards |
| POST | `/api/rewards/:id/redeem` | User | Redeem reward |
| POST | `/api/rewards` | Admin | Create reward |
| PUT | `/api/rewards/:id` | Admin | Update reward |
| DELETE | `/api/rewards/:id` | Admin | Delete reward |

### Users
| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/api/users/:id` | User | Get user profile |
| PUT | `/api/users/:id` | User | Update profile |
| GET | `/api/users/:id/coins` | User | Get user coins |
| POST | `/api/users/:id/coins/add` | User | Add coins |

## 🧪 Testing with Postman

### Import Collection
1. Open Postman
2. Click **Import**
3. Create a new collection: `AnticoPlatform`
4. Add requests following the API endpoints above

### Authentication
For protected routes, add the JWT token to the Authorization header:
```
Authorization: Bearer <token_from_login>
```

## 📊 Database Schema

### Tables
- `users` - User accounts and profiles
- `admins` - Admin accounts
- `events` - Event listings
- `event_seats` - Seat configuration for events
- `reservations` - User event bookings
- `products` - Product catalog
- `auctions` - Auction listings
- `bids` - Auction bids
- `reviews` - Ratings and comments
- `wheel_spins` - Wheel spin records
- `rewards` - Reward definitions
- `user_rewards` - User reward redemptions
- `coin_transactions` - Coin transaction history

## 🔑 JWT Token Format

```json
{
  "id": 1,
  "username": "john_doe",
  "email": "john@example.com",
  "role": "user",
  "iat": 1234567890,
  "exp": 1234654290
}
```

## 🐛 Error Handling

All endpoints return standard error responses:
```json
{
  "message": "Error description",
  "error": "Detailed error message"
}
```

## 📝 Notes

- Change `JWT_SECRET` in `.env` for production
- Update database credentials before deployment
- Implement rate limiting for production
- Add email verification for user signup
- Implement payment gateway for real transactions

## 📞 Support

For issues or questions, check:
- Database connection in `src/config/database.js`
- Route definitions in `src/routes/`
- Controller logic in `src/controllers/`

---

**Backend Ready!** 🎉 Connect your Flutter app to `http://localhost:5000`
