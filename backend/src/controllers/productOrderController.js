const db = require('../config/database');
const { generateReviewVerificationCode } = require('../utils/reviewVerification');
const { createUserNotification } = require('../utils/notificationHelpers');

function toNumber(value) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : 0;
}

const TRACKING_STATUSES = new Set([
  'processing',
  'packing',
  'shipped',
  'delivered',
  'completed',
]);

exports.createProductOrder = async (req, res) => {
  let connection;

  try {
    const userId = req.user.id;
    const {
      items,
      payment_method,
      shipping_method,
      shipping_country,
      discount_percent,
      shipping_fee,
    } = req.body;

    if (!Array.isArray(items) || items.length === 0) {
      return res.status(400).json({ message: 'At least one order item is required' });
    }

    if (!payment_method) {
      return res.status(400).json({ message: 'payment_method is required' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const normalizedItems = items
      .map((item) => ({
        productId: parseInt(item.product_id, 10),
        quantity: parseInt(item.quantity, 10) || 0,
      }))
      .filter((item) => Number.isFinite(item.productId) && item.productId > 0 && item.quantity > 0);

    if (normalizedItems.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(400).json({ message: 'No valid order items provided' });
    }

    const productIds = normalizedItems.map((item) => item.productId);
    const placeholders = productIds.map(() => '?').join(', ');
    const [products] = await connection.query(
      `SELECT id, title, price, stock
       FROM products
       WHERE id IN (${placeholders})
       FOR UPDATE`,
      productIds
    );

    const productsById = new Map(products.map((product) => [product.id, product]));
    const orderItems = [];
    let subtotalAmount = 0;

    for (const item of normalizedItems) {
      const product = productsById.get(item.productId);

      if (!product) {
        await connection.rollback();
        connection.release();
        return res.status(404).json({ message: `Product ${item.productId} not found` });
      }

      if (toNumber(product.stock) < item.quantity) {
        await connection.rollback();
        connection.release();
        return res.status(400).json({
          message: `Insufficient stock for ${product.title}`,
        });
      }

      const unitPrice = toNumber(product.price);
      const lineTotal = unitPrice * item.quantity;
      subtotalAmount += lineTotal;

      orderItems.push({
        productId: item.productId,
        title: product.title,
        unitPrice,
        quantity: item.quantity,
        lineTotal,
      });
    }

    const resolvedDiscountPercent = Math.max(0, toNumber(discount_percent));
    const resolvedShippingFee = Math.max(0, toNumber(shipping_fee));
    const discountAmount = subtotalAmount * (resolvedDiscountPercent / 100);
    const totalAmount = Math.max(0, subtotalAmount - discountAmount + resolvedShippingFee);

    const [orderResult] = await connection.query(
      `INSERT INTO product_orders
       (user_id, payment_method, status, shipping_method, shipping_country,
        subtotal_amount, discount_percent, discount_amount, total_amount)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        userId,
        payment_method,
        'processing',
        shipping_method || null,
        shipping_country || null,
        subtotalAmount,
        resolvedDiscountPercent,
        discountAmount,
        totalAmount,
      ]
    );

    const orderId = orderResult.insertId;

    for (const item of orderItems) {
      await connection.query(
        `INSERT INTO product_order_items
         (order_id, product_id, product_title, unit_price, quantity, line_total)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [
          orderId,
          item.productId,
          item.title,
          item.unitPrice,
          item.quantity,
          item.lineTotal,
        ]
      );

      await connection.query(
        'UPDATE products SET stock = stock - ? WHERE id = ?',
        [item.quantity, item.productId]
      );
    }

    await connection.commit();
    connection.release();

    return res.status(201).json({
      message: 'Product order created successfully',
      orderId,
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }

    console.error('Create product order error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getMyProductOrders = async (req, res) => {
  try {
    const userId = req.user.id;
    const connection = await db.getConnection();

    const [orders] = await connection.query(
      `SELECT
         po.id,
         po.user_id,
         po.payment_method,
         po.status,
         po.confirmed_received_at,
         po.issue_message,
         po.issue_reported_at,
         po.ticket_status,
         po.ticket_admin_reply,
         po.ticket_admin_replied_at,
         po.ticket_closed_at,
         po.shipping_method,
         po.shipping_country,
         po.subtotal_amount,
         po.discount_percent,
         po.discount_amount,
         po.total_amount,
         po.created_at,
         poi.product_id,
         poi.product_title,
         poi.unit_price,
         poi.quantity,
         poi.line_total
       FROM product_orders po
       LEFT JOIN product_order_items poi ON poi.order_id = po.id
       WHERE po.user_id = ?
       ORDER BY po.created_at DESC, poi.id ASC`,
      [userId]
    );

    connection.release();

    const grouped = new Map();
    for (const row of orders) {
      if (!grouped.has(row.id)) {
        grouped.set(row.id, {
          id: row.id,
          user_id: row.user_id,
          payment_method: row.payment_method,
          status: row.status,
          confirmed_received_at: row.confirmed_received_at,
          issue_message: row.issue_message,
          issue_reported_at: row.issue_reported_at,
          ticket_status: row.ticket_status,
          ticket_admin_reply: row.ticket_admin_reply,
          ticket_admin_replied_at: row.ticket_admin_replied_at,
          ticket_closed_at: row.ticket_closed_at,
          shipping_method: row.shipping_method,
          shipping_country: row.shipping_country,
          subtotal_amount: row.subtotal_amount,
          discount_percent: row.discount_percent,
          discount_amount: row.discount_amount,
          total_amount: row.total_amount,
          created_at: row.created_at,
          items: [],
        });
      }

      if (row.product_id != null) {
        grouped.get(row.id).items.push({
          product_id: row.product_id,
          product_title: row.product_title,
          unit_price: row.unit_price,
          quantity: row.quantity,
          line_total: row.line_total,
          review_verification_code: generateReviewVerificationCode({
            userId: row.user_id,
            type: 'product',
            itemId: row.product_id,
            sourceId: row.id,
          }),
        });
      }
    }

    return res.status(200).json({ orders: Array.from(grouped.values()) });
  } catch (error) {
    console.error('Get product orders error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.confirmProductOrderReceived = async (req, res) => {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const connection = await db.getConnection();

    const [orders] = await connection.query(
      'SELECT id, status FROM product_orders WHERE id = ? AND user_id = ?',
      [id, userId]
    );

    if (orders.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Order not found' });
    }

    const currentStatus = (orders[0].status ?? '').toLowerCase();
    if (currentStatus === 'completed') {
      connection.release();
      return res.status(200).json({ message: 'Order already confirmed' });
    }

    await connection.query(
      `UPDATE product_orders
       SET status = ?, confirmed_received_at = NOW()
       WHERE id = ? AND user_id = ?`,
      ['completed', id, userId]
    );

    connection.release();
    return res.status(200).json({ message: 'Order confirmed successfully' });
  } catch (error) {
    console.error('Confirm product order received error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.reportProductOrderIssue = async (req, res) => {
  try {
    const userId = req.user.id;
    const { id } = req.params;
    const issueMessage = (req.body?.issue_message ?? '').toString().trim();

    if (!issueMessage) {
      return res.status(400).json({ message: 'issue_message is required' });
    }

    const connection = await db.getConnection();
    const [orders] = await connection.query(
      'SELECT id FROM product_orders WHERE id = ? AND user_id = ?',
      [id, userId]
    );

    if (orders.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Order not found' });
    }

    await connection.query(
      `UPDATE product_orders
       SET status = ?,
           issue_message = ?,
           issue_reported_at = NOW(),
           ticket_status = ?,
           ticket_admin_reply = NULL,
           ticket_admin_replied_at = NULL,
           ticket_closed_at = NULL
       WHERE id = ? AND user_id = ?`,
      ['issue_reported', issueMessage, 'open', id, userId]
    );

    connection.release();
    return res.status(200).json({ message: 'Issue ticket opened successfully' });
  } catch (error) {
    console.error('Report product order issue error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAllIssueTickets = async (req, res) => {
  try {
    const connection = await db.getConnection();

    const [orders] = await connection.query(
      `SELECT
         po.id,
         po.user_id,
         po.status,
         po.issue_message,
         po.issue_reported_at,
         po.ticket_status,
         po.ticket_admin_reply,
         po.ticket_admin_replied_at,
         po.ticket_closed_at,
         po.payment_method,
         po.shipping_method,
         po.shipping_country,
         po.total_amount,
         po.created_at,
         u.username,
         u.email,
         poi.product_id,
         poi.product_title,
         poi.quantity
       FROM product_orders po
       JOIN users u ON u.id = po.user_id
       LEFT JOIN product_order_items poi ON poi.order_id = po.id
       WHERE po.issue_reported_at IS NOT NULL
          OR po.status = 'issue_reported'
       ORDER BY po.issue_reported_at DESC, po.created_at DESC, poi.id ASC`
    );

    connection.release();

    const grouped = new Map();
    for (const row of orders) {
      if (!grouped.has(row.id)) {
        grouped.set(row.id, {
          id: row.id,
          user_id: row.user_id,
          username: row.username,
          email: row.email,
          status: row.status,
          issue_message: row.issue_message,
          issue_reported_at: row.issue_reported_at,
          ticket_status: row.ticket_status || 'open',
          ticket_admin_reply: row.ticket_admin_reply,
          ticket_admin_replied_at: row.ticket_admin_replied_at,
          ticket_closed_at: row.ticket_closed_at,
          payment_method: row.payment_method,
          shipping_method: row.shipping_method,
          shipping_country: row.shipping_country,
          total_amount: row.total_amount,
          created_at: row.created_at,
          items: [],
        });
      }

      if (row.product_id != null) {
        grouped.get(row.id).items.push({
          product_id: row.product_id,
          product_title: row.product_title,
          quantity: row.quantity,
        });
      }
    }

    return res.status(200).json({ tickets: Array.from(grouped.values()) });
  } catch (error) {
    console.error('Get all issue tickets error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAllProductOrdersAdmin = async (req, res) => {
  try {
    const connection = await db.getConnection();

    const [orders] = await connection.query(
      `SELECT
         po.id,
         po.user_id,
         po.payment_method,
         po.status,
         po.confirmed_received_at,
         po.issue_message,
         po.issue_reported_at,
         po.ticket_status,
         po.shipping_method,
         po.shipping_country,
         po.subtotal_amount,
         po.discount_percent,
         po.discount_amount,
         po.total_amount,
         po.created_at,
         po.updated_at,
         u.username,
         u.email,
         poi.product_id,
         poi.product_title,
         poi.unit_price,
         poi.quantity,
         poi.line_total
       FROM product_orders po
       JOIN users u ON u.id = po.user_id
       LEFT JOIN product_order_items poi ON poi.order_id = po.id
       ORDER BY po.created_at DESC, poi.id ASC`
    );

    connection.release();

    const grouped = new Map();
    for (const row of orders) {
      if (!grouped.has(row.id)) {
        grouped.set(row.id, {
          id: row.id,
          user_id: row.user_id,
          username: row.username,
          email: row.email,
          payment_method: row.payment_method,
          status: row.status,
          confirmed_received_at: row.confirmed_received_at,
          issue_message: row.issue_message,
          issue_reported_at: row.issue_reported_at,
          ticket_status: row.ticket_status,
          shipping_method: row.shipping_method,
          shipping_country: row.shipping_country,
          subtotal_amount: row.subtotal_amount,
          discount_percent: row.discount_percent,
          discount_amount: row.discount_amount,
          total_amount: row.total_amount,
          created_at: row.created_at,
          updated_at: row.updated_at,
          items: [],
        });
      }

      if (row.product_id != null) {
        grouped.get(row.id).items.push({
          product_id: row.product_id,
          product_title: row.product_title,
          unit_price: row.unit_price,
          quantity: row.quantity,
          line_total: row.line_total,
        });
      }
    }

    return res.status(200).json({ orders: Array.from(grouped.values()) });
  } catch (error) {
    console.error('Get all product orders error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateProductOrderStatusAdmin = async (req, res) => {
  try {
    const { id } = req.params;
    const status = (req.body?.status ?? '').toString().trim().toLowerCase();

    if (!TRACKING_STATUSES.has(status)) {
      return res.status(400).json({
        message: 'Status must be processing, packing, shipped, delivered, or completed',
      });
    }

    const connection = await db.getConnection();
    const [result] = await connection.query(
      `UPDATE product_orders
       SET status = ?,
           confirmed_received_at = CASE
             WHEN ? IN ('delivered', 'completed') AND confirmed_received_at IS NULL THEN NOW()
             ELSE confirmed_received_at
           END
       WHERE id = ?`,
      [status, status, id]
    );

    connection.release();

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Order not found' });
    }

    return res.status(200).json({ message: 'Order status updated successfully' });
  } catch (error) {
    console.error('Update product order status error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.respondToIssueTicket = async (req, res) => {
  let connection;

  try {
    const { id } = req.params;
    const replyMessage = (req.body?.reply_message ?? '').toString().trim();
    const closeTicket = req.body?.close_ticket === true;

    if (!replyMessage && !closeTicket) {
      return res.status(400).json({
        message: 'Provide a reply message or close the ticket',
      });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [orders] = await connection.query(
      `SELECT id, user_id, ticket_status
       FROM product_orders
       WHERE id = ? AND issue_reported_at IS NOT NULL`,
      [id]
    );

    if (orders.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Ticket not found' });
    }

    const order = orders[0];
    const nextTicketStatus = closeTicket
      ? 'closed'
      : replyMessage
          ? 'answered'
          : (order.ticket_status || 'open');

    await connection.query(
      `UPDATE product_orders
       SET ticket_status = ?,
           ticket_admin_reply = CASE WHEN ? <> '' THEN ? ELSE ticket_admin_reply END,
           ticket_admin_replied_at = CASE WHEN ? <> '' THEN NOW() ELSE ticket_admin_replied_at END,
           ticket_closed_at = CASE WHEN ? THEN NOW() ELSE ticket_closed_at END
       WHERE id = ?`,
      [nextTicketStatus, replyMessage, replyMessage, replyMessage, closeTicket, id]
    );

    if (replyMessage) {
      const notificationMessage = closeTicket
        ? `${replyMessage}\n\nThis ticket has been closed by support.`
        : replyMessage;

      await createUserNotification(connection, {
        userId: order.user_id,
        type: closeTicket ? 'ticket_update' : 'ticket_reply',
        title: `Support update for order #${id}`,
        message: notificationMessage,
        relatedOrderId: id,
      });
    } else if (closeTicket) {
      await createUserNotification(connection, {
        userId: order.user_id,
        type: 'ticket_closed',
        title: `Ticket closed for order #${id}`,
        message:
          'Your support ticket has been closed. If the issue still exists, open a new ticket from your order.',
        relatedOrderId: id,
      });
    }

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: closeTicket
        ? 'Ticket updated and closed successfully'
        : 'Ticket reply sent successfully',
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }

    console.error('Respond to issue ticket error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
