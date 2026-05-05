const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const { verifyToken, verifyAdminToken } = require('../middleware/auth');

// User routes
router.get('/', verifyAdminToken, userController.getAllUsers);
router.put('/:id/admin', verifyAdminToken, userController.updateUserAdmin);
router.delete('/:id/admin', verifyAdminToken, userController.deleteUserAdmin);
router.get('/:id', verifyToken, userController.getUserProfile);
router.put('/:id', verifyToken, userController.updateUserProfile);
router.get('/:id/coins', verifyToken, userController.getUserCoins);
router.post('/:id/coins/add', verifyToken, userController.addCoins);

module.exports = router;
