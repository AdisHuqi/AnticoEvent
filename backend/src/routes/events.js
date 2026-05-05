const express = require('express');
const router = express.Router();
const eventController = require('../controllers/eventController');
const { verifyToken, verifyAdminToken } = require('../middleware/auth');

// Public routes
router.get('/', eventController.getAllEvents);
router.get('/attended/:userId', verifyToken, eventController.getAttendedEvents);
router.get('/:id', eventController.getEventById);
router.get('/:id/seats', eventController.getEventSeats);

// Admin routes
router.post('/', verifyAdminToken, eventController.createEvent);
router.put('/:id', verifyAdminToken, eventController.updateEvent);
router.delete('/:id', verifyAdminToken, eventController.deleteEvent);

module.exports = router;
