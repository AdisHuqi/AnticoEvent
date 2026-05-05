const express = require('express');
const router = express.Router();
const auctionController = require('../controllers/auctionController');
const { verifyToken, verifyAdminToken, verifyNonGuest } = require('../middleware/auth');

// Public routes
router.get('/', auctionController.getAllAuctions);
router.get('/:id', auctionController.getAuctionById);
router.get('/:id/bids', auctionController.getAuctionBids);

// User routes
router.post('/:id/bid', verifyToken, verifyNonGuest, auctionController.placeBid);

// Admin routes
router.post('/', verifyAdminToken, auctionController.createAuction);
router.put('/:id', verifyAdminToken, auctionController.updateAuction);
router.delete('/:id', verifyAdminToken, auctionController.deleteAuction);

module.exports = router;
