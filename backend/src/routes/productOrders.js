const express = require('express');
const router = express.Router();
const productOrderController = require('../controllers/productOrderController');
const { verifyToken, verifyAdminToken, verifyNonGuest } = require('../middleware/auth');

router.get('/issues/admin', verifyAdminToken, productOrderController.getAllIssueTickets);
router.post('/issues/:id/respond', verifyAdminToken, productOrderController.respondToIssueTicket);
router.get('/admin', verifyAdminToken, productOrderController.getAllProductOrdersAdmin);
router.patch('/admin/:id/status', verifyAdminToken, productOrderController.updateProductOrderStatusAdmin);
router.get('/mine', verifyToken, verifyNonGuest, productOrderController.getMyProductOrders);
router.post('/', verifyToken, verifyNonGuest, productOrderController.createProductOrder);
router.post('/:id/confirm-received', verifyToken, verifyNonGuest, productOrderController.confirmProductOrderReceived);
router.post('/:id/report-issue', verifyToken, verifyNonGuest, productOrderController.reportProductOrderIssue);

module.exports = router;
