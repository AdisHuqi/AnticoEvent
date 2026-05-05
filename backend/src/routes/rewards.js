const express = require('express');
const router = express.Router();
const rewardController = require('../controllers/rewardController');
const { verifyToken, verifyAdminToken } = require('../middleware/auth');

// Public routes
router.get('/', rewardController.getAllRewards);

// User routes
router.get('/user/:userId', verifyToken, rewardController.getUserRewards);
router.post('/user/:userRewardId/apply', verifyToken, rewardController.applyUserReward);
router.post('/user/:userRewardId/consume', verifyToken, rewardController.consumeUserReward);
router.post('/:id/redeem', verifyToken, rewardController.redeemReward);
router.get('/:id', rewardController.getRewardById);

// Admin routes
router.post('/', verifyAdminToken, rewardController.createReward);
router.put('/:id', verifyAdminToken, rewardController.updateReward);
router.delete('/:id', verifyAdminToken, rewardController.deleteReward);

module.exports = router;
