const express = require('express');
const router = express.Router();
const wheelController = require('../controllers/wheelController');
const { verifyToken } = require('../middleware/auth');

// Public routes
router.get('/rewards', wheelController.getAvailableRewards);

// User routes
router.post('/spin', verifyToken, wheelController.spinWheel);
router.get('/history/:userId', verifyToken, wheelController.getSpinHistory);
router.get('/rewards/:userId', verifyToken, wheelController.getWheelRewards);
router.post('/rewards/:rewardId/apply', verifyToken, wheelController.applyWheelReward);
router.post('/rewards/:rewardId/consume', verifyToken, wheelController.consumeWheelReward);
router.get('/can-spin/:userId', verifyToken, wheelController.canSpinWheel);
router.get('/last-spin/:userId', verifyToken, wheelController.getLastWheelSpin);
router.get('/next-spin/:userId', verifyToken, wheelController.getNextSpinTime);
router.get('/streak/:userId', verifyToken, wheelController.getSpinStreak);

module.exports = router;
