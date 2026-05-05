const db = require('../config/database');

exports.getAllUsers = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [users] = await connection.query(
      `SELECT id, username, email, full_name, phone, profile_picture, coins, created_at
       FROM users
       WHERE is_guest = 0
       ORDER BY created_at DESC`
    );
    connection.release();

    return res.status(200).json({ users });
  } catch (error) {
    console.error('Get all users error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUserProfile = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    const [users] = await connection.query(
      `SELECT id, username, email, full_name, phone, profile_picture, coins,
              active_discount_percent, discount_expires_at, created_at
       FROM users
       WHERE id = ?`,
      [id]
    );

    if (users.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'User not found' });
    }

    connection.release();
    return res.status(200).json({ user: users[0] });
  } catch (error) {
    console.error('Get user profile error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateUserProfile = async (req, res) => {
  try {
    const { id } = req.params;
    const { full_name, phone, profile_picture } = req.body;

    const connection = await db.getConnection();

    await connection.query(
      'UPDATE users SET full_name = ?, phone = ?, profile_picture = ? WHERE id = ?',
      [full_name, phone, profile_picture, id]
    );

    connection.release();
    return res.status(200).json({ message: 'Profile updated successfully' });
  } catch (error) {
    console.error('Update user profile error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateUserAdmin = async (req, res) => {
  try {
    const { id } = req.params;
    const { username, email, full_name, phone, profile_picture, coins } = req.body;

    const connection = await db.getConnection();

    await connection.query(
      `UPDATE users
       SET username = ?, email = ?, full_name = ?, phone = ?, profile_picture = ?, coins = ?
       WHERE id = ?`,
      [username, email, full_name, phone, profile_picture, coins, id]
    );

    connection.release();
    return res.status(200).json({ message: 'User updated successfully' });
  } catch (error) {
    console.error('Admin update user error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteUserAdmin = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    await connection.query('DELETE FROM users WHERE id = ?', [id]);
    connection.release();

    return res.status(200).json({ message: 'User deleted successfully' });
  } catch (error) {
    console.error('Admin delete user error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUserCoins = async (req, res) => {
  try {
    const { id } = req.params;

    const connection = await db.getConnection();
    const [users] = await connection.query('SELECT coins FROM users WHERE id = ?', [id]);

    if (users.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'User not found' });
    }

    connection.release();
    return res.status(200).json({ coins: users[0].coins });
  } catch (error) {
    console.error('Get user coins error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.addCoins = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, description } = req.body;

    if (!amount || amount <= 0) {
      return res.status(400).json({ message: 'Amount must be greater than 0' });
    }

    const connection = await db.getConnection();

    // Add coins
    await connection.query(
      'UPDATE users SET coins = coins + ? WHERE id = ?',
      [amount, id]
    );

    // Record transaction
    await connection.query(
      'INSERT INTO coin_transactions (user_id, amount, transaction_type, description) VALUES (?, ?, ?, ?)',
      [id, amount, 'credit', description || 'Manual coin addition']
    );

    connection.release();
    return res.status(200).json({ message: 'Coins added successfully' });
  } catch (error) {
    console.error('Add coins error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
