const db = require('../config/database');
const { GUEST_RESTRICTION_MESSAGE } = require('../middleware/auth');

exports.getAllAuctions = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [auctions] = await connection.query(
      `SELECT a.*, p.title, p.image_url FROM auctions a 
       JOIN products p ON a.product_id = p.id 
       WHERE a.status = 'active' AND a.end_date > NOW()
       ORDER BY a.end_date ASC`
    );
    connection.release();

    return res.status(200).json({ auctions });
  } catch (error) {
    console.error('Get auctions error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAuctionById = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    const [auctions] = await connection.query(
      `SELECT a.*, p.title, p.description, p.image_url FROM auctions a 
       JOIN products p ON a.product_id = p.id 
       WHERE a.id = ?`,
      [id]
    );

    if (auctions.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Auction not found' });
    }

    connection.release();
    return res.status(200).json({ auction: auctions[0] });
  } catch (error) {
    console.error('Get auction error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAuctionBids = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    const [bids] = await connection.query(
      `SELECT b.*, u.username FROM bids b 
       JOIN users u ON b.user_id = u.id 
       WHERE b.auction_id = ? 
       ORDER BY b.bid_amount DESC, b.bid_time DESC`,
      [id]
    );

    connection.release();
    return res.status(200).json({ bids });
  } catch (error) {
    console.error('Get auction bids error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.createAuction = async (req, res) => {
  try {
    const { product_id, starting_price, start_date, end_date } = req.body;
    const adminId = req.admin.id;

    if (!product_id || !starting_price || !start_date || !end_date) {
      return res.status(400).json({ message: 'All fields are required' });
    }

    const connection = await db.getConnection();

    const [result] = await connection.query(
      `INSERT INTO auctions (product_id, starting_price, current_price, start_date, end_date, status, created_by)
       VALUES (?, ?, ?, ?, ?, 'active', ?)`,
      [product_id, starting_price, starting_price, start_date, end_date, adminId]
    );

    connection.release();
    return res.status(201).json({ message: 'Auction created successfully', auctionId: result.insertId });
  } catch (error) {
    console.error('Create auction error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.placeBid = async (req, res) => {
  try {
    const { id } = req.params;
    const { bid_amount, country_code } = req.body;
    const userId = req.user.id;

    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    const bidAmount = Number(bid_amount);
    if (!Number.isFinite(bidAmount) || bidAmount <= 0) {
      return res.status(400).json({ message: 'Bid amount is required' });
    }

    const normalizedCountryCode = (country_code ?? '').toString().trim().toUpperCase();
    if (!/^[A-Z]{2}$/.test(normalizedCountryCode)) {
      return res.status(400).json({ message: 'A valid 2-letter country code is required' });
    }

    const connection = await db.getConnection();

    // Get auction
    const [auctions] = await connection.query('SELECT * FROM auctions WHERE id = ?', [id]);

    if (auctions.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Auction not found' });
    }

    const auction = auctions[0];

    if (bidAmount <= Number(auction.current_price)) {
      connection.release();
      return res.status(400).json({ message: 'Bid must be higher than current price' });
    }

    if (new Date(auction.end_date) < new Date()) {
      connection.release();
      return res.status(400).json({ message: 'Auction has ended' });
    }

    // Place bid
    await connection.query(
      'INSERT INTO bids (auction_id, user_id, country_code, bid_amount) VALUES (?, ?, ?, ?)',
      [id, userId, normalizedCountryCode, bidAmount]
    );

    // Update auction
    await connection.query(
      'UPDATE auctions SET current_price = ?, highest_bidder_id = ? WHERE id = ?',
      [bidAmount, userId, id]
    );

    connection.release();
    return res.status(201).json({ message: 'Bid placed successfully' });
  } catch (error) {
    console.error('Place bid error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateAuction = async (req, res) => {
  try {
    const { id } = req.params;
    const { starting_price, start_date, end_date, status } = req.body;

    const connection = await db.getConnection();

    await connection.query(
      'UPDATE auctions SET starting_price = ?, start_date = ?, end_date = ?, status = ? WHERE id = ?',
      [starting_price, start_date, end_date, status, id]
    );

    connection.release();
    return res.status(200).json({ message: 'Auction updated successfully' });
  } catch (error) {
    console.error('Update auction error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteAuction = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    await connection.query('DELETE FROM auctions WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Auction deleted successfully' });
  } catch (error) {
    console.error('Delete auction error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
