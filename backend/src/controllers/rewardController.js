const db = require('../config/database');

exports.getAllRewards = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [rewards] = await connection.query('SELECT * FROM rewards ORDER BY coins_required ASC');
    connection.release();

    return res.status(200).json({ rewards });
  } catch (error) {
    console.error('Get rewards error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getRewardById = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    const [rewards] = await connection.query('SELECT * FROM rewards WHERE id = ?', [id]);

    if (rewards.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Reward not found' });
    }

    connection.release();
    return res.status(200).json({ reward: rewards[0] });
  } catch (error) {
    console.error('Get reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUserRewards = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();

    const [userRewards] = await connection.query(
      `SELECT
         ur.id,
         ur.id AS user_reward_id,
         ur.user_id,
         ur.reward_id,
         ur.reward_id AS rewardId,
         ur.redeemed,
         ur.redeemed_at,
         ur.created_at,
         r.id AS catalog_reward_id,
         r.title,
         r.description,
         r.coins_required,
         r.image_url,
         r.discount_percent,
         r.product_id,
         'shop' AS origin
       FROM user_rewards ur 
       JOIN rewards r ON ur.reward_id = r.id 
       WHERE ur.user_id = ? 
       ORDER BY ur.created_at DESC`,
      [userId]
    );

    connection.release();
    return res.status(200).json({ rewards: userRewards });
  } catch (error) {
    console.error('Get user rewards error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.redeemReward = async (req, res) => {
  let connection;
  try {
    const { id } = req.params;
    const userId = req.user.id;

    connection = await db.getConnection();
    await connection.beginTransaction();

    // Get reward
    const [rewards] = await connection.query('SELECT * FROM rewards WHERE id = ?', [id]);

    if (rewards.length === 0) {
      await connection.rollback();
      return res.status(404).json({ message: 'Reward not found' });
    }

    const reward = rewards[0];
    // Check if user already redeemed this reward (DUPLICATE PREVENTION)
    const [existingRedemption] = await connection.query(
      'SELECT * FROM user_rewards WHERE user_id = ? AND reward_id = ?',
      [userId, id]
    );

    if (existingRedemption.length > 0) {
      await connection.rollback();
      return res.status(409).json({
        message: 'You have already redeemed this reward',
        userRewardId: existingRedemption[0].id
      });
    }

    // Check user coins
    const [user] = await connection.query(
      'SELECT coins FROM users WHERE id = ? FOR UPDATE',
      [userId]
    );

    if (user.length === 0 || user[0].coins < reward.coins_required) {
      await connection.rollback();
      return res.status(400).json({ message: 'Insufficient coins' });
    }

    const updatedCoins = user[0].coins - reward.coins_required;

    // Deduct coins
    await connection.query(
      'UPDATE users SET coins = ? WHERE id = ?',
      [updatedCoins, userId]
    );

    // Record transaction
    await connection.query(
      `INSERT INTO coin_transactions
       (user_id, amount, transaction_type, description, balance_after)
       VALUES (?, ?, ?, ?, ?)`,
      [
        userId,
        -reward.coins_required,
        'debit',
        `Reward redemption: ${reward.title}`,
        updatedCoins
      ]
    );

    // Add to user rewards
    const [result] = await connection.query(
      'INSERT INTO user_rewards (user_id, reward_id, redeemed, redeemed_at) VALUES (?, ?, 1, NOW())',
      [userId, id]
    );

    await connection.commit();
    connection.release();

    return res.status(201).json({
      message: 'Reward redeemed successfully',
      userRewardId: result.insertId,
      coins: updatedCoins
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Redeem reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.consumeUserReward = async (req, res) => {
  try {
    const { userRewardId } = req.params;
    const userId = req.user.id;
    const connection = await db.getConnection();

    const [rows] = await connection.query(
      'SELECT id FROM user_rewards WHERE id = ? AND user_id = ?',
      [userRewardId, userId]
    );

    if (rows.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Reward not found for this user' });
    }

    await connection.query(
      'DELETE FROM user_rewards WHERE id = ? AND user_id = ?',
      [userRewardId, userId]
    );

    connection.release();
    return res.status(200).json({ message: 'Reward consumed successfully' });
  } catch (error) {
    console.error('Consume user reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.applyUserReward = async (req, res) => {
  let connection;
  try {
    const { userRewardId } = req.params;
    const userId = req.user.id;

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [rows] = await connection.query(
      `SELECT
         ur.id,
         ur.user_id,
         ur.reward_id,
         r.title,
         r.discount_percent
       FROM user_rewards ur
       JOIN rewards r ON r.id = ur.reward_id
       WHERE ur.id = ? AND ur.user_id = ?`,
      [userRewardId, userId]
    );

    if (rows.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Reward not found for this user' });
    }

    const reward = rows[0];
    const discountPercent = Number(reward.discount_percent || 0);

    if (!discountPercent || discountPercent <= 0) {
      await connection.rollback();
      connection.release();
      return res.status(400).json({ message: 'This reward cannot be used as a discount' });
    }

    await connection.query(
      `UPDATE users
       SET active_discount_percent = ?, discount_expires_at = DATE_ADD(NOW(), INTERVAL 24 HOUR)
       WHERE id = ?`,
      [discountPercent, userId]
    );

    await connection.query('DELETE FROM user_rewards WHERE id = ? AND user_id = ?', [
      userRewardId,
      userId
    ]);

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: 'Reward applied successfully',
      discountPercent
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Apply user reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.createReward = async (req, res) => {
  try {
    const { title, description, coins_required, image_url, discount_percent, product_id } = req.body;
    const adminId = req.admin.id;

    if (!title || coins_required === undefined || coins_required === null) {
      return res.status(400).json({ message: 'Title and coins_required are required' });
    }

    const connection = await db.getConnection();

    const [result] = await connection.query(
      'INSERT INTO rewards (title, description, coins_required, image_url, discount_percent, product_id, created_by) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [title, description, coins_required, image_url, discount_percent, product_id || null, adminId]
    );

    connection.release();
    return res.status(201).json({ message: 'Reward created successfully', rewardId: result.insertId });
  } catch (error) {
    console.error('Create reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateReward = async (req, res) => {
  try {
    const { id } = req.params;
    const { title, description, coins_required, image_url, discount_percent, product_id } = req.body;

    const connection = await db.getConnection();

    await connection.query(
      'UPDATE rewards SET title = ?, description = ?, coins_required = ?, image_url = ?, discount_percent = ?, product_id = ? WHERE id = ?',
      [title, description, coins_required, image_url, discount_percent, product_id || null, id]
    );

    connection.release();
    return res.status(200).json({ message: 'Reward updated successfully' });
  } catch (error) {
    console.error('Update reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteReward = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    await connection.query('DELETE FROM rewards WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Reward deleted successfully' });
  } catch (error) {
    console.error('Delete reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

