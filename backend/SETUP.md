# Backend Setup & Data Migration Guide

## Overview
The Flutter app has been updated to use **ONLY backend data** (no mock data). This guide explains how to set up the backend database with the migrated data.

## Quick Setup

### Option 1: Automated Setup (Recommended)
```bash
cd backend
npm install
npm run setup
```

This will:
1. ✅ Create all database tables
2. ✅ Seed with test data (6 events, 6 products, 4 auctions, 7 rewards)

### Option 2: Manual Setup
```bash
cd backend

# First, create the database and tables
npm run db:setup

# Then, seed with test data
npm run db:seed
```

### Option 3: Manual Steps
```bash
cd backend
npm install

# In separate commands
node src/config/setupDatabase.js
node src/config/seedDatabase.js
```

## Environment Setup

Make sure your `.env` file is configured:
```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=anticoplatform
PORT=5000
JWT_SECRET=your_secret_key
ADMIN_USERNAME=admin
ADMIN_EMAIL=your_private_admin_email
ADMIN_PASSWORD=your_private_admin_password
ADMIN_SIGNUP_TOKEN=your_private_setup_token
```

## Data Migrated to Backend

### Events (6 total)
- Captain America: Brave New World
- Travis Scott: Coachella Valley Music Festival
- Color Day Festival 2026
- UEFA Champions League Final
- Tech Summit 2026 Conference
- Cinematic Experiences: The Matrix

### Products (6 total)
- AC/DC Hoodie
- Astroworld Hoodie
- Premium Concert Plis
- Limited Edition Vinyl Record
- World Cup Trophy Memorabilia
- Rafael Leão Football Card

### Auctions (4 total)
- World Cup Trophy Memorabilia
- Rafael Leão Football Card
- Limited Edition Vinyl Record
- Astroworld Hoodie

### Wheel Rewards (7 total)
- 10 Coins
- 15 Coins
- 20 Coins
- 50 Coins
- Try Again Tomorrow
- 15% Discount - All Products
- 25% Discount - Collectibles

## Database Schema

The following tables are created automatically:
- `users` - User accounts and guest profiles
- `admins` - Admin users for content management
- `events` - Events with seating and pricing
- `reservations` - Event ticket reservations
- `products` - Shop merchandise items
- `auctions` - Bidding items
- `bids` - Individual bids on auctions
- `reviews` - User reviews for products, events, auctions
- `rewards` - Reward shop items (coin purchases)
- `user_rewards` - Redeemed rewards
- `wheel_spins` - Lucky wheel spin history
- `coin_transactions` - Coin transaction history
- `cart_items` - User shopping cart

## Running the Backend

After setup:
```bash
# Development (with hot reload)
npm run dev

# Production
npm start
```

The backend will be available at: `http://localhost:5000`

## API Endpoints

All endpoints are now fully connected to the database:
- `GET /api/events` - Fetch all events
- `GET /api/products` - Fetch all products
- `GET /api/auctions` - Fetch all auctions
- `GET /api/rewards` - Fetch wheel rewards
- `GET /api/wheel/rewards` - Get spin rewards
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - User login
- And many more...

## Troubleshooting

### "Database doesn't exist" error
Make sure MySQL is running and your `.env` credentials are correct.

### "Connection refused" error
Ensure MySQL server is started:
- **Linux/Mac**: `brew services start mysql-server`
- **Windows**: Search "Services" and start MySQL service

### "Admin already exists" error
This is normal if you've run setup before. The script checks for existing data.

### Can't connect from Flutter app
Verify backend is running and accessible:
```bash
curl http://localhost:5000/api/health
```

Should return:
```json
{"message":"Server is running","timestamp":"2026-04-08T..."}
```

## Next Steps

1. ✅ Run backend setup: `npm run setup`
2. ✅ Start backend: `npm run dev`
3. ✅ Build and run Flutter app: `flutter run`
4. ✅ The app will now fetch all data from backend

## Important Notes

- ✅ Mock data from Flutter app has been completely removed
- ✅ All data now comes from the backend database
- ✅ The seeding script checks if data exists before inserting (won't duplicate)
- ⚠️ Do NOT modify seed values directly in the Flutter app
- ⚠️ Use the admin panel or API endpoints to manage data going forward

## Admin Credentials

After seeding, use these to log in as admin:
- Admin credentials are configured privately in `.env`.

⚠️ **IMPORTANT**: Change these credentials in production!

---

**Status**: Backend is now fully prepared with all test data. The Flutter app is ready to consume this data through API calls.
