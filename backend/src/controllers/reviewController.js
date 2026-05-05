const db = require('../config/database');
const { GUEST_RESTRICTION_MESSAGE } = require('../middleware/auth');
const {
  generateReviewVerificationCode,
  normalizeReviewType,
  normalizeVerificationCode,
} = require('../utils/reviewVerification');

const ensureReviewHiddenColumn = async (connection) => {
  const [rows] = await connection.query(
    `SELECT COLUMN_NAME
     FROM INFORMATION_SCHEMA.COLUMNS
     WHERE TABLE_SCHEMA = ?
       AND TABLE_NAME = 'reviews'
       AND COLUMN_NAME = 'is_hidden'`,
    [process.env.DB_NAME]
  );

  if (rows.length === 0) {
    await connection.query(
      'ALTER TABLE reviews ADD COLUMN is_hidden BOOLEAN DEFAULT 0 AFTER is_anonymous'
    );
  }
};

function resolveReviewTarget({ product_id, auction_id, event_id }) {
  const targets = [];

  if (product_id != null) {
    targets.push({ type: 'product', itemId: Number(product_id) });
  }
  if (auction_id != null) {
    targets.push({ type: 'auction', itemId: Number(auction_id) });
  }
  if (event_id != null) {
    targets.push({ type: 'event', itemId: Number(event_id) });
  }

  if (targets.length !== 1 || !Number.isFinite(targets[0].itemId) || targets[0].itemId <= 0) {
    return null;
  }

  return targets[0];
}

async function getProductVerificationSources(connection, userId, productId) {
  const [rows] = await connection.query(
    `SELECT po.id AS source_id
     FROM product_orders po
     JOIN product_order_items poi ON poi.order_id = po.id
     WHERE po.user_id = ?
       AND poi.product_id = ?
       AND COALESCE(po.status, 'pending') <> 'cancelled'
     ORDER BY po.created_at DESC, po.id DESC`,
    [userId, productId]
  );

  return rows.map((row) => ({
    sourceId: row.source_id,
    sourceLabel: `Order #${row.source_id}`,
    verificationCode: generateReviewVerificationCode({
      userId,
      type: 'product',
      itemId: productId,
      sourceId: row.source_id,
    }),
  }));
}

async function getEventVerificationSources(connection, userId, eventId) {
  const [rows] = await connection.query(
    `SELECT r.id AS source_id
     FROM reservations r
     JOIN events e ON e.id = r.event_id
     WHERE r.user_id = ?
       AND r.event_id = ?
       AND COALESCE(r.status, 'confirmed') <> 'cancelled'
       AND e.start_date <= NOW()
     ORDER BY e.start_date DESC, r.created_at DESC, r.id DESC`,
    [userId, eventId]
  );

  return rows.map((row) => ({
    sourceId: row.source_id,
    sourceLabel: `Attended event #${row.source_id}`,
    verificationCode: generateReviewVerificationCode({
      userId,
      type: 'event',
      itemId: eventId,
      sourceId: row.source_id,
    }),
  }));
}

async function getReviewVerificationContext(connection, userId, { type, itemId }) {
  if (type === 'product') {
    const sources = await getProductVerificationSources(connection, userId, itemId);
    return {
      eligible: sources.length > 0,
      requiresVerification: true,
      verificationLocation: 'My Orders',
      message:
        sources.length > 0
          ? 'Enter the verification code from My Orders to review this product.'
          : 'Only users with a matching order in My Orders can review this product.',
      sources,
    };
  }

  if (type === 'event') {
    const sources = await getEventVerificationSources(connection, userId, itemId);
    return {
      eligible: sources.length > 0,
      requiresVerification: true,
      verificationLocation: 'Attended Events',
      message:
        sources.length > 0
          ? 'Enter the verification code from Attended Events to review this event.'
          : 'Only users with this event in Attended Events can review it after it takes place.',
      sources,
    };
  }

  if (type === 'auction') {
    return {
      eligible: true,
      requiresVerification: false,
      verificationLocation: null,
      message: 'Signed-in users can review auctions.',
      sources: [],
    };
  }

  return null;
}

exports.createReview = async (req, res) => {
  let connection;

  try {
    const {
      product_id,
      auction_id,
      event_id,
      rating,
      comment,
      is_anonymous,
      verification_code,
    } = req.body;
    const userId = req.user.id;
    const reviewTarget = resolveReviewTarget({ product_id, auction_id, event_id });

    if (!rating || (rating < 1 || rating > 5)) {
      return res.status(400).json({ message: 'Rating must be between 1 and 5' });
    }

    if (!reviewTarget) {
      return res
        .status(400)
        .json({ message: 'Exactly one valid product, auction, or event ID is required' });
    }

    if (!comment || !String(comment).trim()) {
      return res.status(400).json({ message: 'Comment cannot be empty' });
    }

    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    connection = await db.getConnection();
    const verification = await getReviewVerificationContext(connection, userId, reviewTarget);

    if (!verification) {
      return res.status(400).json({ message: 'Invalid review type' });
    }

    if (!verification.eligible) {
      return res.status(403).json({ message: verification.message });
    }

    if (verification.requiresVerification) {
      const submittedCode = normalizeVerificationCode(verification_code);

      if (!submittedCode) {
        return res.status(400).json({
          message: `Verification code is required. ${verification.message}`,
        });
      }

      const isValidCode = verification.sources.some(
        (source) => normalizeVerificationCode(source.verificationCode) === submittedCode
      );

      if (!isValidCode) {
        return res.status(400).json({
          message: `Invalid verification code. ${verification.message}`,
        });
      }
    }

    const [result] = await connection.query(
      'INSERT INTO reviews (user_id, product_id, auction_id, event_id, rating, comment, is_anonymous) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        userId,
        product_id || null,
        auction_id || null,
        event_id || null,
        rating,
        String(comment).trim(),
        is_anonymous || false,
      ]
    );

    return res.status(201).json({ message: 'Review created successfully', reviewId: result.insertId });
  } catch (error) {
    console.error('Create review error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  } finally {
    if (connection) {
      connection.release();
    }
  }
};

exports.getReviewEligibility = async (req, res) => {
  let connection;

  try {
    const type = normalizeReviewType(req.params.type);
    const itemId = Number(req.params.id);

    if (!type || !Number.isFinite(itemId) || itemId <= 0) {
      return res.status(400).json({ message: 'Invalid review type or item ID' });
    }

    connection = await db.getConnection();
    const verification = await getReviewVerificationContext(connection, req.user.id, {
      type,
      itemId,
    });

    if (!verification) {
      return res.status(400).json({ message: 'Invalid review type' });
    }

    return res.status(200).json({
      eligible: verification.eligible,
      requires_verification: verification.requiresVerification,
      verification_location: verification.verificationLocation,
      message: verification.message,
    });
  } catch (error) {
    console.error('Get review eligibility error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  } finally {
    if (connection) {
      connection.release();
    }
  }
};

exports.getReviewsByItem = async (req, res) => {
  try {
    const { type, id } = req.params;

    let query = 'SELECT r.*, u.username, u.profile_picture FROM reviews r JOIN users u ON r.user_id = u.id WHERE ';
    if (type === 'product') {
      query += 'r.product_id = ?';
    } else if (type === 'auction') {
      query += 'r.auction_id = ?';
    } else if (type === 'event') {
      query += 'r.event_id = ?';
    } else {
      return res.status(400).json({ message: 'Invalid review type' });
    }

    query += ' AND r.is_hidden = 0';
    query += ' ORDER BY r.created_at DESC';

    const connection = await db.getConnection();
    await ensureReviewHiddenColumn(connection);
    const [reviews] = await connection.query(query, [id]);
    connection.release();

    return res.status(200).json({ reviews });
  } catch (error) {
    console.error('Get reviews error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAllReviewsAdmin = async (req, res) => {
  try {
    const connection = await db.getConnection();
    await ensureReviewHiddenColumn(connection);
    const [reviews] = await connection.query(
      `SELECT
         r.id,
         r.user_id,
         r.product_id,
         r.auction_id,
         r.event_id,
         r.rating,
         r.comment,
         r.is_anonymous,
         r.is_hidden,
         r.created_at,
         r.updated_at,
         u.username,
         p.title AS product_title,
         ap.title AS auction_title,
         e.title AS event_title
       FROM reviews r
       JOIN users u ON r.user_id = u.id
       LEFT JOIN products p ON r.product_id = p.id
       LEFT JOIN auctions a ON r.auction_id = a.id
       LEFT JOIN products ap ON a.product_id = ap.id
       LEFT JOIN events e ON r.event_id = e.id
       ORDER BY r.created_at DESC`
    );
    connection.release();

    return res.status(200).json({ reviews });
  } catch (error) {
    console.error('Get all admin reviews error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateReviewVisibilityAdmin = async (req, res) => {
  try {
    const { id } = req.params;
    const isHidden = req.body?.is_hidden ? 1 : 0;

    const connection = await db.getConnection();
    await ensureReviewHiddenColumn(connection);
    const [reviews] = await connection.query('SELECT id FROM reviews WHERE id = ?', [id]);
    if (reviews.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Review not found' });
    }

    await connection.query('UPDATE reviews SET is_hidden = ? WHERE id = ?', [isHidden, id]);
    connection.release();

    return res.status(200).json({
      message: isHidden ? 'Review hidden successfully' : 'Review made visible successfully'
    });
  } catch (error) {
    console.error('Admin update review visibility error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteReviewAdmin = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    const [reviews] = await connection.query('SELECT id FROM reviews WHERE id = ?', [id]);
    if (reviews.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Review not found' });
    }

    await connection.query('DELETE FROM reviews WHERE id = ?', [id]);
    connection.release();

    return res.status(200).json({ message: 'Review deleted successfully' });
  } catch (error) {
    console.error('Admin delete review error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateReview = async (req, res) => {
  try {
    const { id } = req.params;
    const { rating, comment } = req.body;
    const userId = req.user.id;

    const connection = await db.getConnection();

    // Check if review belongs to user
    const [reviews] = await connection.query('SELECT * FROM reviews WHERE id = ? AND user_id = ?', [id, userId]);
    if (reviews.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Review not found' });
    }

    await connection.query(
      'UPDATE reviews SET rating = ?, comment = ? WHERE id = ?',
      [rating, comment, id]
    );

    connection.release();
    return res.status(200).json({ message: 'Review updated successfully' });
  } catch (error) {
    console.error('Update review error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteReview = async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    const connection = await db.getConnection();

    // Check if review belongs to user
    const [reviews] = await connection.query('SELECT * FROM reviews WHERE id = ? AND user_id = ?', [id, userId]);
    if (reviews.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Review not found' });
    }

    await connection.query('DELETE FROM reviews WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Review deleted successfully' });
  } catch (error) {
    console.error('Delete review error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUserReviewCount = async (req, res) => {
  try {
    const { id } = req.params;
    if (req.user?.role !== 'admin' && String(req.user?.id) !== String(id)) {
      return res.status(403).json({ message: 'Forbidden' });
    }

    const connection = await db.getConnection();
    const [rows] = await connection.query(
      'SELECT COUNT(*) AS count FROM reviews WHERE user_id = ?',
      [id]
    );
    connection.release();

    return res.status(200).json({ count: rows[0]?.count ?? 0 });
  } catch (error) {
    console.error('Get user review count error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
