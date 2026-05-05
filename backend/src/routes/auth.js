const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');

// User Routes
router.post('/user/signup', authController.userSignup);
router.post('/user/login', authController.userLogin);
router.post('/guest/login', authController.guestLogin);

// Admin Routes
router.post('/admin/signup', authController.adminSignup);
router.post('/admin/login', authController.adminLogin);

module.exports = router;
