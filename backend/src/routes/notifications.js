const express = require('express');
const router = express.Router();
const notificationController = require('../controllers/notificationController');
const { verifyToken, verifyNonGuest } = require('../middleware/auth');

router.get('/mine', verifyToken, verifyNonGuest, notificationController.getMyNotifications);
router.get('/unread-count', verifyToken, verifyNonGuest, notificationController.getUnreadNotificationCount);
router.post('/read-all', verifyToken, verifyNonGuest, notificationController.markAllNotificationsRead);

module.exports = router;
