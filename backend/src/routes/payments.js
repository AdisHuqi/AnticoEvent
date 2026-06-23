const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentController');
const { verifyToken, verifyNonGuest } = require('../middleware/auth');

router.get('/config', paymentController.getStripeConfig);
router.post('/checkout-session', verifyToken, verifyNonGuest, paymentController.createCheckoutSession);
router.post('/card-payment', verifyToken, verifyNonGuest, paymentController.createCardPayment);
router.post('/confirm-session', paymentController.confirmCheckoutSession);
router.post('/payment-intent', verifyToken, verifyNonGuest, paymentController.createPaymentIntent);
router.post('/confirm-payment-intent', paymentController.confirmPaymentIntent);

module.exports = router;
