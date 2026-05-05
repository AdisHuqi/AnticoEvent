const express = require('express');
const router = express.Router();
const reservationController = require('../controllers/reservationController');
const { verifyToken, verifyAdminToken, verifyNonGuest } = require('../middleware/auth');

// User routes
router.post('/', verifyToken, verifyNonGuest, reservationController.createReservation);
router.get('/', verifyAdminToken, reservationController.getAllReservations);
router.get('/user/:userId', verifyToken, reservationController.getUserReservations);
router.post('/:id/confirm-attendance', verifyToken, verifyNonGuest, reservationController.confirmAttendance);
router.put('/:id/admin', verifyAdminToken, reservationController.updateReservationAdmin);
router.delete('/:id/admin', verifyAdminToken, reservationController.deleteReservationAdmin);
router.get('/:id', verifyToken, reservationController.getReservationById);
router.put('/:id', verifyToken, reservationController.updateReservation);
router.delete('/:id', verifyToken, reservationController.cancelReservation);

module.exports = router;
