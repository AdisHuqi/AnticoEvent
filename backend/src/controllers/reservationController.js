const db = require('../config/database');
const { GUEST_RESTRICTION_MESSAGE } = require('../middleware/auth');

exports.createReservation = async (req, res) => {
  try {
    const { event_id, seat_ids, total_price } = req.body;
    const userId = req.user.id;

    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    if (!event_id || !seat_ids || seat_ids.length === 0) {
      return res.status(400).json({ message: 'Event ID and seat IDs are required' });
    }

    const connection = await db.getConnection();

    // Create reservation - NO COINS REQUIRED, just like adding to cart
    const [result] = await connection.query(
      'INSERT INTO reservations (user_id, event_id, seat_ids, total_price, status) VALUES (?, ?, ?, ?, ?)',
      [userId, event_id, JSON.stringify(seat_ids), total_price, 'confirmed']
    );

    // Mark seats as unavailable
    for (const seatId of seat_ids) {
      await connection.query(
        'UPDATE event_seats SET is_available = 0 WHERE id = ?',
        [seatId]
      );
    }

    connection.release();
    return res.status(201).json({
      message: 'Reservation created successfully',
      reservationId: result.insertId
    });
  } catch (error) {
    console.error('Create reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUserReservations = async (req, res) => {
  try {
    const { userId } = req.params;
    if (req.user?.role !== 'admin' && String(req.user?.id) !== String(userId)) {
      return res.status(403).json({ message: 'Forbidden' });
    }

    const connection = await db.getConnection();
    const [reservations] = await connection.query(
      'SELECT r.*, e.title, e.start_date, e.location FROM reservations r JOIN events e ON r.event_id = e.id WHERE r.user_id = ? ORDER BY r.created_at DESC',
      [userId]
    );
    connection.release();

    return res.status(200).json({ reservations });
  } catch (error) {
    console.error('Get reservations error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.confirmAttendance = async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    const connection = await db.getConnection();
    const [reservations] = await connection.query(
      `SELECT r.id, r.status
       FROM reservations r
       WHERE r.id = ? AND r.user_id = ?`,
      [id, userId]
    );

    if (reservations.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Reservation not found' });
    }

    const reservation = reservations[0];
    const status = (reservation.status ?? '').toLowerCase();

    if (status === 'cancelled') {
      connection.release();
      return res.status(400).json({ message: 'Cancelled reservations cannot be marked as attended' });
    }

    if (status === 'completed') {
      connection.release();
      return res.status(200).json({ message: 'Attendance already confirmed' });
    }

    await connection.query(
      'UPDATE reservations SET status = ? WHERE id = ? AND user_id = ?',
      ['completed', id, userId]
    );

    connection.release();
    return res.status(200).json({ message: 'Attendance confirmed successfully' });
  } catch (error) {
    console.error('Confirm attendance error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAllReservations = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [reservations] = await connection.query(
      `SELECT r.*, e.title, e.start_date, e.location, u.username, u.email
       FROM reservations r
       JOIN events e ON r.event_id = e.id
       JOIN users u ON r.user_id = u.id
       ORDER BY r.created_at DESC`
    );
    connection.release();

    return res.status(200).json({ reservations });
  } catch (error) {
    console.error('Get all reservations error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getReservationById = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    const [reservations] = await connection.query(
      'SELECT * FROM reservations WHERE id = ?',
      [id]
    );
    connection.release();

    if (reservations.length === 0) {
      return res.status(404).json({ message: 'Reservation not found' });
    }

    return res.status(200).json({ reservation: reservations[0] });
  } catch (error) {
    console.error('Get reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateReservation = async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    const connection = await db.getConnection();
    await connection.query(
      'UPDATE reservations SET status = ? WHERE id = ?',
      [status, id]
    );
    connection.release();

    return res.status(200).json({ message: 'Reservation updated successfully' });
  } catch (error) {
    console.error('Update reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateReservationAdmin = async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    const connection = await db.getConnection();
    await connection.query(
      'UPDATE reservations SET status = ? WHERE id = ?',
      [status, id]
    );
    connection.release();

    return res.status(200).json({ message: 'Reservation updated successfully' });
  } catch (error) {
    console.error('Admin update reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.cancelReservation = async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    const connection = await db.getConnection();

    // Get reservation
    const [reservations] = await connection.query(
      'SELECT * FROM reservations WHERE id = ? AND user_id = ?',
      [id, userId]
    );

    if (reservations.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Reservation not found' });
    }

    // Delete reservation - NO REFUND NEEDED since no coins were deducted
    await connection.query('DELETE FROM reservations WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Reservation cancelled successfully' });
  } catch (error) {
    console.error('Cancel reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteReservationAdmin = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    const [reservations] = await connection.query(
      'SELECT * FROM reservations WHERE id = ?',
      [id]
    );

    if (reservations.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Reservation not found' });
    }

    await connection.query('DELETE FROM reservations WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Reservation deleted successfully' });
  } catch (error) {
    console.error('Admin delete reservation error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
