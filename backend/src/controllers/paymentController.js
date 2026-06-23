const Stripe = require('stripe');
const db = require('../config/database');

const stripeSecretKey = process.env.STRIPE_SECRET_KEY;
const stripe = stripeSecretKey ? new Stripe(stripeSecretKey) : null;

const demoPaymentMethodIds = new Set(['pm_card_visa', 'pm_card_chargeDeclined']);

function isDemoPaymentMethod(paymentMethodId) {
  return (
    demoPaymentMethodIds.has(paymentMethodId) ||
    paymentMethodId.startsWith('pm_success') ||
    paymentMethodId.startsWith('pm_fail')
  );
}

function toNumber(value) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : 0;
}

function toPositiveInt(value) {
  const parsed = parseInt(value, 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
}

function resolveFrontendUrl(req) {
  const fromBody = req.body?.frontend_url;
  if (typeof fromBody === 'string' && fromBody.trim()) {
    return fromBody.replace(/\/$/, '');
  }
  return (process.env.FRONTEND_URL || 'http://localhost:3000').replace(/\/$/, '');
}

function checkoutResultUrl(frontendUrl, route) {
  return `${frontendUrl}/#/${route}?session_id={CHECKOUT_SESSION_ID}`;
}

async function chargePaymentMethod({ amount, currency, paymentMethodId }) {
  if (isDemoPaymentMethod(paymentMethodId)) {
    if (paymentMethodId === 'pm_card_chargeDeclined' || paymentMethodId.startsWith('pm_fail')) {
      const error = new Error('Demo card was declined');
      error.statusCode = 402;
      throw error;
    }

    return {
      id: `pi_demo_${Date.now()}`,
      status: 'succeeded',
      amount_received: amount,
      amount,
    };
  }

  if (!stripe) {
    throw new Error('Stripe is not configured on the server');
  }

  return stripe.paymentIntents.create({
    amount,
    currency,
    payment_method: paymentMethodId,
    confirm: true,
    automatic_payment_methods: {
      enabled: true,
      allow_redirects: 'never',
    },
  });
}

async function createProductOrderFromPayload(connection, userId, payload, expectedAmountCents) {
  const {
    items,
    payment_method,
    shipping_method,
    shipping_country,
    discount_percent,
    shipping_fee,
  } = payload;

  const normalizedItems = (Array.isArray(items) ? items : [])
    .map((item) => ({
      productId: toPositiveInt(item.product_id),
      quantity: toPositiveInt(item.quantity),
    }))
    .filter((item) => item.productId > 0 && item.quantity > 0);

  if (normalizedItems.length === 0) {
    throw new Error('No valid order items provided');
  }

  const productIds = normalizedItems.map((item) => item.productId);
  const placeholders = productIds.map(() => '?').join(', ');
  const [products] = await connection.query(
    `SELECT id, title, price, stock FROM products WHERE id IN (${placeholders}) FOR UPDATE`,
    productIds
  );

  const productsById = new Map(products.map((product) => [product.id, product]));
  const orderItems = [];
  let subtotalAmount = 0;

  for (const item of normalizedItems) {
    const product = productsById.get(item.productId);
    if (!product) {
      throw new Error(`Product ${item.productId} not found`);
    }
    if (toNumber(product.stock) < item.quantity) {
      throw new Error(`Insufficient stock for ${product.title}`);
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
  const calculatedAmountCents = Math.round(totalAmount * 100);
  if (calculatedAmountCents !== expectedAmountCents) {
    throw new Error('Paid amount does not match the order total');
  }

  const [orderResult] = await connection.query(
    `INSERT INTO product_orders
     (user_id, payment_method, status, shipping_method, shipping_country,
      subtotal_amount, discount_percent, discount_amount, total_amount)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      userId,
      payment_method || 'card',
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
      [orderId, item.productId, item.title, item.unitPrice, item.quantity, item.lineTotal]
    );
    await connection.query('UPDATE products SET stock = stock - ? WHERE id = ?', [
      item.quantity,
      item.productId,
    ]);
  }

  return orderId;
}

async function createReservationFromPayload(connection, userId, payload, expectedAmountCents) {
  const eventId = toPositiveInt(payload.event_id);
  const seatIds = Array.isArray(payload.seat_ids)
    ? payload.seat_ids.map(toPositiveInt).filter((seatId) => seatId > 0)
    : [];
  const totalPrice = Math.max(0, toNumber(payload.total_price));
  const calculatedAmountCents = Math.round(totalPrice * 100);

  if (!eventId || seatIds.length === 0) {
    throw new Error('Event ID and seat IDs are required');
  }
  if (calculatedAmountCents !== expectedAmountCents) {
    throw new Error('Paid amount does not match the reservation total');
  }

  const [result] = await connection.query(
    'INSERT INTO reservations (user_id, event_id, seat_ids, total_price, status) VALUES (?, ?, ?, ?, ?)',
    [userId, eventId, JSON.stringify(seatIds), totalPrice, 'confirmed']
  );

  for (const seatId of seatIds) {
    await connection.query('UPDATE event_seats SET is_available = 0 WHERE id = ?', [seatId]);
  }

  return result.insertId;
}

exports.createCheckoutSession = async (req, res) => {
  let connection;

  try {
    if (!stripe) {
      return res.status(500).json({ message: 'Stripe is not configured on the server' });
    }

    const userId = req.user.id;
    const checkoutType = req.body?.type;
    const title = (req.body?.title || 'AnticoEvent purchase').toString();
    const currency = (req.body?.currency || 'eur').toString().toLowerCase();
    const amount = Math.round(Math.max(0, toNumber(req.body?.amount)) * 100);

    if (!['event', 'product'].includes(checkoutType)) {
      return res.status(400).json({ message: 'Unsupported checkout type' });
    }
    if (amount < 50) {
      return res.status(400).json({ message: 'Stripe card payments must be at least 0.50' });
    }

    const frontendUrl = resolveFrontendUrl(req);
    const payload = checkoutType === 'event' ? req.body?.reservation : req.body?.order;
    if (!payload || typeof payload !== 'object') {
      return res.status(400).json({ message: 'Checkout payload is required' });
    }

    connection = await db.getConnection();
    const [localResult] = await connection.query(
      `INSERT INTO stripe_checkout_sessions (user_id, checkout_type, payload, status)
       VALUES (?, ?, ?, ?)`,
      [userId, checkoutType, JSON.stringify(payload), 'created']
    );

    const localSessionId = localResult.insertId;
    const session = await stripe.checkout.sessions.create({
      mode: 'payment',
      payment_method_types: ['card'],
      line_items: [
        {
          price_data: {
            currency,
            product_data: { name: title },
            unit_amount: amount,
          },
          quantity: 1,
        },
      ],
      metadata: {
        local_session_id: String(localSessionId),
        checkout_type: checkoutType,
        user_id: String(userId),
      },
      success_url: checkoutResultUrl(frontendUrl, 'payment-success'),
      cancel_url: checkoutResultUrl(frontendUrl, 'payment-failed'),
    });

    await connection.query(
      'UPDATE stripe_checkout_sessions SET stripe_session_id = ? WHERE id = ?',
      [session.id, localSessionId]
    );
    connection.release();

    return res.status(201).json({
      sessionId: session.id,
      url: session.url,
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
    });
  } catch (error) {
    if (connection) {
      connection.release();
    }
    console.error('Create Stripe checkout session error:', error);
    return res.status(500).json({ message: 'Stripe checkout failed', error: error.message });
  }
};

exports.getStripeConfig = async (_req, res) => {
  return res.status(200).json({
    publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
  });
};

exports.createCardPayment = async (req, res) => {
  let connection;

  try {
    const userId = req.user.id;
    const checkoutType = req.body?.type;
    const currency = (req.body?.currency || 'eur').toString().toLowerCase();
    const amount = Math.round(Math.max(0, toNumber(req.body?.amount)) * 100);
    const paymentMethodId = req.body?.payment_method_id?.toString();

    if (!['event', 'product'].includes(checkoutType)) {
      return res.status(400).json({ message: 'Unsupported checkout type' });
    }
    if (amount < 50) {
      return res.status(400).json({ message: 'Stripe card payments must be at least 0.50' });
    }
    if (!paymentMethodId) {
      return res.status(400).json({ message: 'payment_method_id is required' });
    }

    const payload = checkoutType === 'event' ? req.body?.reservation : req.body?.order;
    if (!payload || typeof payload !== 'object') {
      return res.status(400).json({ message: 'Checkout payload is required' });
    }

    const paymentIntent = await chargePaymentMethod({
      amount,
      currency,
      paymentMethodId,
    });

    if (paymentIntent.status !== 'succeeded') {
      return res.status(402).json({ message: 'Payment was not completed' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [localResult] = await connection.query(
      `INSERT INTO stripe_checkout_sessions
       (user_id, stripe_session_id, checkout_type, payload, status)
       VALUES (?, ?, ?, ?, ?)`,
      [userId, paymentIntent.id, checkoutType, JSON.stringify(payload), 'created']
    );

    const paidAmount = paymentIntent.amount_received || paymentIntent.amount;
    const relatedId =
      checkoutType === 'product'
        ? await createProductOrderFromPayload(connection, userId, payload, paidAmount)
        : await createReservationFromPayload(connection, userId, payload, paidAmount);

    await connection.query(
      `UPDATE stripe_checkout_sessions
       SET status = ?, related_id = ?
       WHERE id = ?`,
      ['completed', relatedId, localResult.insertId]
    );

    await connection.commit();
    connection.release();

    return res.status(201).json({
      message: 'Payment confirmed successfully',
      type: checkoutType,
      relatedId,
      paymentIntentId: paymentIntent.id,
      payment: {
        paymentIntentId: paymentIntent.id,
        status: 'succeeded',
      },
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }

    console.error('Create Stripe card payment error:', error);
    return res.status(error.statusCode || 500).json({
      message: error.statusCode === 402 ? 'Payment failed' : 'Stripe payment failed',
      error: error.message,
    });
  }
};

exports.createPaymentIntent = async (req, res) => {
  let connection;

  try {
    if (!stripe) {
      return res.status(500).json({ message: 'Stripe is not configured on the server' });
    }

    const userId = req.user.id;
    const checkoutType = req.body?.type;
    const title = (req.body?.title || 'AnticoEvent purchase').toString();
    const currency = (req.body?.currency || 'eur').toString().toLowerCase();
    const amount = Math.round(Math.max(0, toNumber(req.body?.amount)) * 100);

    if (!['event', 'product'].includes(checkoutType)) {
      return res.status(400).json({ message: 'Unsupported checkout type' });
    }
    if (amount < 50) {
      return res.status(400).json({ message: 'Stripe card payments must be at least 0.50' });
    }

    const payload = checkoutType === 'event' ? req.body?.reservation : req.body?.order;
    if (!payload || typeof payload !== 'object') {
      return res.status(400).json({ message: 'Checkout payload is required' });
    }

    connection = await db.getConnection();
    const [localResult] = await connection.query(
      `INSERT INTO stripe_checkout_sessions (user_id, checkout_type, payload, status)
       VALUES (?, ?, ?, ?)`,
      [userId, checkoutType, JSON.stringify(payload), 'created']
    );

    const localSessionId = localResult.insertId;
    const paymentIntent = await stripe.paymentIntents.create({
      amount,
      currency,
      description: title,
      automatic_payment_methods: {
        enabled: true,
      },
      metadata: {
        local_session_id: String(localSessionId),
        checkout_type: checkoutType,
        user_id: String(userId),
      },
    });

    await connection.query(
      'UPDATE stripe_checkout_sessions SET stripe_session_id = ? WHERE id = ?',
      [paymentIntent.id, localSessionId]
    );
    connection.release();

    return res.status(201).json({
      paymentIntentId: paymentIntent.id,
      clientSecret: paymentIntent.client_secret,
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
    });
  } catch (error) {
    if (connection) {
      connection.release();
    }
    console.error('Create Stripe payment intent error:', error);
    return res.status(500).json({ message: 'Stripe payment failed', error: error.message });
  }
};

exports.confirmPaymentIntent = async (req, res) => {
  let connection;

  try {
    if (!stripe) {
      return res.status(500).json({ message: 'Stripe is not configured on the server' });
    }

    const paymentIntentId = req.body?.payment_intent_id;
    if (!paymentIntentId) {
      return res.status(400).json({ message: 'payment_intent_id is required' });
    }

    const paymentIntent = await stripe.paymentIntents.retrieve(paymentIntentId);
    if (paymentIntent.status !== 'succeeded') {
      return res.status(400).json({ message: 'Payment was not completed' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [rows] = await connection.query(
      `SELECT * FROM stripe_checkout_sessions
       WHERE stripe_session_id = ?
       FOR UPDATE`,
      [paymentIntentId]
    );

    if (rows.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Payment intent not found' });
    }

    const checkout = rows[0];
    if (checkout.status === 'completed') {
      await connection.commit();
      connection.release();
      return res.status(200).json({
        message: 'Payment already confirmed',
        type: checkout.checkout_type,
        relatedId: checkout.related_id,
      });
    }

    const payload =
      typeof checkout.payload === 'string' ? JSON.parse(checkout.payload) : checkout.payload;
    const paidAmount = paymentIntent.amount_received || paymentIntent.amount;
    const relatedId =
      checkout.checkout_type === 'product'
        ? await createProductOrderFromPayload(connection, checkout.user_id, payload, paidAmount)
        : await createReservationFromPayload(connection, checkout.user_id, payload, paidAmount);

    await connection.query(
      `UPDATE stripe_checkout_sessions
       SET status = ?, related_id = ?
       WHERE id = ?`,
      ['completed', relatedId, checkout.id]
    );

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: 'Payment confirmed successfully',
      type: checkout.checkout_type,
      relatedId,
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Confirm Stripe payment intent error:', error);
    return res.status(500).json({ message: 'Payment confirmation failed', error: error.message });
  }
};

exports.confirmCheckoutSession = async (req, res) => {
  let connection;

  try {
    if (!stripe) {
      return res.status(500).json({ message: 'Stripe is not configured on the server' });
    }

    const sessionId = req.body?.session_id;
    if (!sessionId) {
      return res.status(400).json({ message: 'session_id is required' });
    }

    const stripeSession = await stripe.checkout.sessions.retrieve(sessionId);
    if (stripeSession.payment_status !== 'paid') {
      return res.status(400).json({ message: 'Payment was not completed' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [rows] = await connection.query(
      `SELECT * FROM stripe_checkout_sessions
       WHERE stripe_session_id = ?
       FOR UPDATE`,
      [sessionId]
    );

    if (rows.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Checkout session not found' });
    }

    const checkout = rows[0];
    if (checkout.status === 'completed') {
      await connection.commit();
      connection.release();
      return res.status(200).json({
        message: 'Payment already confirmed',
        type: checkout.checkout_type,
        relatedId: checkout.related_id,
      });
    }

    const payload =
      typeof checkout.payload === 'string' ? JSON.parse(checkout.payload) : checkout.payload;
    const relatedId =
      checkout.checkout_type === 'product'
        ? await createProductOrderFromPayload(
            connection,
            checkout.user_id,
            payload,
            stripeSession.amount_total
          )
        : await createReservationFromPayload(
            connection,
            checkout.user_id,
            payload,
            stripeSession.amount_total
          );

    await connection.query(
      `UPDATE stripe_checkout_sessions
       SET status = ?, related_id = ?
       WHERE id = ?`,
      ['completed', relatedId, checkout.id]
    );

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: 'Payment confirmed successfully',
      type: checkout.checkout_type,
      relatedId,
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Confirm Stripe checkout session error:', error);
    return res.status(500).json({ message: 'Payment confirmation failed', error: error.message });
  }
};
