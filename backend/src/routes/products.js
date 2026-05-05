const express = require('express');
const router = express.Router();
const productController = require('../controllers/productController');
const { verifyAdminToken } = require('../middleware/auth');

// Public routes
router.get('/', productController.getAllProducts);
router.get('/category/:category', productController.getProductsByCategory);
router.get('/:id', productController.getProductById);

// Admin routes
router.post('/', verifyAdminToken, productController.createProduct);
router.put('/:id', verifyAdminToken, productController.updateProduct);
router.delete('/:id', verifyAdminToken, productController.deleteProduct);

module.exports = router;
