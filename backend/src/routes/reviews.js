const express = require('express');
const router = express.Router();
const reviewController = require('../controllers/reviewController');
const { verifyToken, verifyNonGuest, verifyAdminToken } = require('../middleware/auth');

// Public routes
router.get('/admin/all', verifyAdminToken, reviewController.getAllReviewsAdmin);
router.get('/user/:id/count', verifyToken, reviewController.getUserReviewCount);
router.get('/eligibility/:type/:id', verifyToken, verifyNonGuest, reviewController.getReviewEligibility);
router.get('/:type/:id', reviewController.getReviewsByItem);

// User routes
router.post('/', verifyToken, verifyNonGuest, reviewController.createReview);
router.put('/:id', verifyToken, verifyNonGuest, reviewController.updateReview);
router.delete('/:id', verifyToken, verifyNonGuest, reviewController.deleteReview);
router.put('/:id/admin/visibility', verifyAdminToken, reviewController.updateReviewVisibilityAdmin);
router.delete('/:id/admin', verifyAdminToken, reviewController.deleteReviewAdmin);

module.exports = router;
