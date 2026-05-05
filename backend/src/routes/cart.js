const express = require('express');
const router = express.Router();
const cartController = require('../controllers/cartController');
const { verifyToken, verifyNonGuest } = require('../middleware/auth');

router.get('/', verifyToken, cartController.getCart);
router.post('/items', verifyToken, verifyNonGuest, cartController.addCartItem);
router.put('/items/:productId', verifyToken, verifyNonGuest, cartController.updateCartItem);
router.delete('/items/:productId', verifyToken, verifyNonGuest, cartController.removeCartItem);
router.delete('/clear', verifyToken, verifyNonGuest, cartController.clearCart);

module.exports = router;
