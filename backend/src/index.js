require('dotenv').config();
const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const { ensureRuntimeSchema } = require('./config/migrateSchema');

const app = express();

// Middleware
app.use(cors());
app.use(bodyParser.json({ limit: '50mb' }));
app.use(bodyParser.urlencoded({ limit: '50mb', extended: true }));

// Routes
const authRoutes = require('./routes/auth');
const eventRoutes = require('./routes/events');
const reservationRoutes = require('./routes/reservations');
const productRoutes = require('./routes/products');
const auctionRoutes = require('./routes/auctions');
const reviewRoutes = require('./routes/reviews');
const wheelRoutes = require('./routes/wheel');
const rewardRoutes = require('./routes/rewards');
const userRoutes = require('./routes/users');
const cartRoutes = require('./routes/cart');
const productOrderRoutes = require('./routes/productOrders');
const notificationRoutes = require('./routes/notifications');
const paymentRoutes = require('./routes/payments');

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/events', eventRoutes);
app.use('/api/reservations', reservationRoutes);
app.use('/api/products', productRoutes);
app.use('/api/auctions', auctionRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/wheel', wheelRoutes);
app.use('/api/rewards', rewardRoutes);
app.use('/api/users', userRoutes);
app.use('/api/cart', cartRoutes);
app.use('/api/product-orders', productOrderRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/payments', paymentRoutes);

// Health check
app.get('/api/health', (req, res) => {
  res.status(200).json({ message: 'Server is running', timestamp: new Date() });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ message: 'Route not found' });
});

// Error handler
app.use((err, req, res, next) => {
  console.error('Server error:', err);
  res.status(500).json({ message: 'Server error', error: err.message });
});

const PORT = process.env.PORT || 5000;

async function startServer() {
  try {
    await ensureRuntimeSchema();

    app.listen(PORT, () => {
      console.log(`Server running on http://localhost:${PORT}`);
      console.log(`API Documentation: http://localhost:${PORT}/api`);
    });
  } catch (error) {
    if (error.code === 'ECONNREFUSED') {
      console.error(
        `Failed to connect to MySQL at ${process.env.DB_HOST || 'localhost'}:${process.env.DB_PORT || 3306}. ` +
          'Start your MySQL service, then run `npm run dev` again.'
      );
    }
    console.error('Failed to start server:', error);
    process.exit(1);
  }
}

startServer();
