# 🚀 Running AnticoPlatform with Live Backend

## Quick Start (3 Steps)

### Step 1: Setup Backend Database
```bash
cd backend
npm install        # Install dependencies (if not done)
npm run setup      # Creates tables + seeds data
```

**What it does:**
- ✅ Creates MySQL database
- ✅ Creates all tables
- ✅ Populates with 7 events, 10 products, 4 auctions, 16 rewards

### Step 2: Start Backend Server
```bash
cd backend
npm run dev
```

**Expected output:**
```
> anticoplatform-backend@1.0.0 dev
> nodemon src/index.js

[nodemon] 3.0.2
[nodemon] to restart at any time, type `rs`
[nodemon] watching path(s): src/**/*
[nodemon] watching extensions: js,json

Server running on port 5000
Database connected successfully
```

### Step 3: Run Flutter App
```bash
# Open new terminal
flutter run
```

**The app will now:**
- ✅ Load events from backend
- ✅ Load products from backend
- ✅ Load auctions from backend
- ✅ Load wheel rewards from backend
- ✅ Persist user data to database
- ✅ Use real authentication

---

## Verification Commands

### Check database contents
```bash
cd backend
node verify.js
```

Result:
```
✅ Events: 7 records
✅ Products: 10 records
✅ Auctions: 4 records
✅ Rewards: 16 records
✅ Users: 13 registered accounts
✅ Database is ready for the Flutter app!
```

### Check backend API
```bash
curl http://localhost:5000/api/health
```

Response:
```json
{"message":"Server is running","timestamp":"2026-04-08T..."}
```

### Check events endpoint
```bash
curl http://localhost:5000/api/events
```

Response: Returns array of 7 events with all details

---

## Architecture Overview

```
┌─────────────────────────────────────────┐
│         Flutter Mobile App              │
│  (No mock data - uses backend only)     │
└────────────┬────────────────────────────┘
             │
             │ HTTP Calls
             │ (port 5000)
             ▼
┌─────────────────────────────────────────┐
│      Express.js Backend Server          │
│  - Authentication (JWT)                 │
│  - Event management                     │
│  - Product/Auction handling             │
│  - Wheel/Rewards logic                  │
│  - Cart & reservations                  │
└────────────┬────────────────────────────┘
             │
             │ SQL Queries
             │ (port 3306)
             ▼
┌─────────────────────────────────────────┐
│      MySQL Database                     │
│  - events (7 records)                   │
│  - products (10 records)                │
│  - auctions (4 records)                 │
│  - rewards (16 records)                 │
│  - users (persistent)                   │
│  - All transactions logged              │
└─────────────────────────────────────────┘
```

---

## Troubleshooting

### Backend won't start: "Connection refused"
```bash
# Check if MySQL is running
# Windows: Services > search "MySQL"
# Mac: brew services list
# Linux: sudo service mysql status

# Verify .env file has correct credentials
cat backend/.env
```

### App shows empty lists
1. Make sure backend is running: `curl http://localhost:5000/api/health`
2. Verify database has data: `node backend/verify.js`
3. Check phone logs for connection errors

### "Admin already exists" during setup
This is normal! The script checks for existing data and skips if found.
Safe to run multiple times.

### Port already in use
```bash
# Change port in backend/.env or:
# Find what's using port 5000
lsof -i :5000           # Mac/Linux
netstat -ano | grep 5000  # Windows

# Kill process and try again
```

---

## Data Flow Examples

### When User Opens App

```
User opens app
  ↓
App calls: GET /api/events
  ↓
Backend queries: SELECT * FROM events
  ↓
Returns JSON with 7 events
  ↓
App displays events on Home Screen
  ↓
No mock data involved ✅
```

### When User Spins Wheel

```
User clicks "Spin"
  ↓
App calls: GET /api/wheel/rewards
  ↓
Backend queries: SELECT * FROM rewards
  ↓
Returns 16 reward options
  ↓
App animates wheel with real rewards
  ↓
User wins reward (saved to database)
  ↓
Coins updated in database
```

### When User Purchases Product

```
User clicks "Buy"
  ↓
App calls: POST /api/cart/add
  ↓
Backend inserts into cart_items table
  ↓
Returns confirmation
  ↓
App updates cart UI
  ↓
Data persists across sessions ✅
```

---

## Development vs Production

### Development Setup (Your Machine)
```
Backend: localhost:5000
Database: localhost:3306
Data: Seed data (6 events, etc.)
```

### Production Setup (Server)
```
Backend: api.anticoplatform.com
Database: cloud-db.amazonaws.com
Data: Live user data
```

---

## Files Created for Backend Integration

1. **`backend/src/config/seedDatabase.js`** - Database population script
2. **`backend/setup.js`** - One-command setup automation
3. **`backend/verify.js`** - Database verification tool
4. **`backend/SETUP.md`** - Detailed setup documentation
5. **`backend/package.json`** - Updated with npm scripts
6. **`MIGRATION_SUMMARY.md`** - This migration overview

---

## Success Indicators

✅ **Backend is working if you see:**
- Server running message
- Database connected message
- API health endpoint responds
- Events/Products/Auctions endpoints return data

✅ **App is working if you see:**
- Events load in Home screen
- Products list in Shop
- Auctions show in bidding
- Wheel spinner loads
- No "Demo data" messages

❌ **Something's wrong if you see:**
- Empty lists with no error
- "Connection refused" errors
- "Demo data" messages (means mock fallback is happening)
- Crashes when loading screens

---

## One-liner to Start Everything

```bash
# Setup databases + start server
cd backend && npm run setup && npm run dev

# In another terminal
cd && flutter run
```

---

**Questions?** Check:
1. `backend/SETUP.md` - Detailed setup guide
2. `MIGRATION_SUMMARY.md` - What changed
3. `backend/.env` - Configuration
4. Backend logs - Error messages

**Status**: All systems ready for production! 🎉
