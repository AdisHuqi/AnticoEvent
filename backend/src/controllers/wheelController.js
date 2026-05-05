const db = require('../config/database');

const WHEEL_PRIZES = [
  { id: 1, prize: '10', coins: 10, type: 'voucher' },
  { id: 2, prize: '15', coins: 15, type: 'voucher' },
  { id: 3, prize: '20', coins: 20, type: 'voucher' },
  { id: 4, prize: '50', coins: 50, type: 'voucher' },
  { id: 5, prize: 'Try Again Tomorrow', coins: 0, type: 'noReward' }
];

const GUEST_PRIZE = WHEEL_PRIZES.find((prize) => prize.prize === 'Try Again Tomorrow');

const normalizePrizeName = (value) => String(value || '').trim().toLowerCase();

const findPrizeByName = (name) =>
  WHEEL_PRIZES.find((prize) => normalizePrizeName(prize.prize) === normalizePrizeName(name));

const pickRandomPrize = () => WHEEL_PRIZES[Math.floor(Math.random() * WHEEL_PRIZES.length)];

const ensureWheelRewardConsumedColumn = async (connection) => {
  const [rows] = await connection.query(
    `SELECT COLUMN_NAME
     FROM INFORMATION_SCHEMA.COLUMNS
     WHERE TABLE_SCHEMA = ?
       AND TABLE_NAME = 'wheel_spins'
       AND COLUMN_NAME = 'consumed_at'`,
    [process.env.DB_NAME]
  );

  if (rows.length === 0) {
    await connection.query(
      'ALTER TABLE wheel_spins ADD COLUMN consumed_at DATETIME NULL AFTER spin_date'
    );
  }
};

const mapWheelSpinReward = (spin) => {
  const result = String(spin.result || '');
  const normalized = result.toLowerCase();

  if (spin.coins_won > 0) {
    return null;
  }

  let type = 'noReward';
  let value = 0;

  if (normalized.includes('discount')) {
    type = 'discount';
    const match = result.match(/(\d+)/);
    value = match ? Number(match[1]) : 0;
  } else if (normalized.includes('free ticket')) {
    type = 'free_ticket';
    value = 100;
  } else if (normalized.includes('vip')) {
    type = 'vip_pass';
    value = 100;
  }

  const expiresAt = new Date(spin.spin_date);
  expiresAt.setDate(expiresAt.getDate() + 30);

  return {
    id: spin.id,
    name: result,
    description: `Won from wheel spin on ${new Date(spin.spin_date).toISOString()}`,
    type,
    value,
    origin: 'wheel',
    expires_at: expiresAt.toISOString(),
  };
};

/// Get available wheel rewards (public endpoint)
exports.getAvailableRewards = async (req, res) => {
  try {
    const rewards = WHEEL_PRIZES.map(prize => ({
      id: prize.id,
      title: prize.prize,
      name: prize.prize,
      description:
        prize.coins > 0
          ? `Win ${prize.prize} coins from the wheel!`
          : 'No reward this time. Try again tomorrow.',
      type: prize.type,
      value: prize.coins || 0,
      discount_percent: 0,
      coins_required: 0
    }));

    return res.status(200).json({ 
      rewards,
      success: true 
    });
  } catch (error) {
    console.error('Get wheel rewards error:', error);
    return res.status(500).json({ 
      message: 'Server error',
      error: error.message,
      rewards: [] // Return empty array on error
    });
  }
};

exports.spinWheel = async (req, res) => {
  let connection;
  try {
    const userId = req.user.id;
    const { selectedReward } = req.body;
    connection = await db.getConnection();
    await connection.beginTransaction();

    const [users] = await connection.query(
      'SELECT coins, is_guest FROM users WHERE id = ? FOR UPDATE',
      [userId]
    );

    if (users.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'User not found' });
    }

    const isGuest = users[0].is_guest === 1 || req.user?.role === 'guest';

    const [existingSpin] = await connection.query(
      'SELECT id FROM wheel_spins WHERE user_id = ? AND DATE(spin_date) = CURDATE() LIMIT 1',
      [userId]
    );

    if (existingSpin.length > 0) {
      await connection.rollback();
      connection.release();
      return res.status(409).json({ message: 'Already spun today' });
    }
    
    let prize;
    if (isGuest) {
      prize = GUEST_PRIZE;
    } else if (selectedReward) {
      prize = findPrizeByName(selectedReward) || pickRandomPrize();
    } else {
      prize = pickRandomPrize();
    }
    
    let currentCoins = Number(users[0].coins) || 0;

    if (!isGuest && prize.coins > 0) {
      currentCoins += prize.coins;
      await connection.query(
        'UPDATE users SET coins = ? WHERE id = ?',
        [currentCoins, userId]
      );
      await connection.query(
        `INSERT INTO coin_transactions
         (user_id, amount, transaction_type, description, balance_after)
         VALUES (?, ?, ?, ?, ?)`,
        [
          userId,
          prize.coins,
          'credit',
          `Wheel spin: ${prize.prize}${prize.coins > 0 ? ' coins' : ''}`,
          currentCoins
        ]
      );
    }

    const [result] = await connection.query(
      'INSERT INTO wheel_spins (user_id, result, coins_won, prize_details) VALUES (?, ?, ?, ?)',
      [userId, prize.prize, prize.coins, JSON.stringify(prize)]
    );

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: 'Spin successful',
      spinId: result.insertId,
      prize: prize.prize,
      coinsWon: prize.coins,
      coins: currentCoins,
      rewardIndex: WHEEL_PRIZES.findIndex((candidate) => candidate.id === prize.id)
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Spin wheel error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getSpinHistory = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    const [spins] = await connection.query(
      'SELECT * FROM wheel_spins WHERE user_id = ? ORDER BY spin_date DESC LIMIT 20',
      [userId]
    );
    connection.release();
    return res.status(200).json({ spins });
  } catch (error) {
    console.error('Get spin history error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getWheelRewards = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    await ensureWheelRewardConsumedColumn(connection);
    const [spins] = await connection.query(
      `SELECT id, result, coins_won, spin_date
       FROM wheel_spins
       WHERE user_id = ?
         AND consumed_at IS NULL
       ORDER BY spin_date DESC`,
      [userId]
    );
    connection.release();

    const rewards = spins.map(mapWheelSpinReward).filter(Boolean);

    return res.status(200).json({ rewards });
  } catch (error) {
    console.error('Get wheel rewards error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.applyWheelReward = async (req, res) => {
  let connection;
  try {
    const { rewardId } = req.params;
    const userId = req.user.id;

    connection = await db.getConnection();
    await connection.beginTransaction();
    await ensureWheelRewardConsumedColumn(connection);

    const [rows] = await connection.query(
      `SELECT id, result, coins_won, spin_date, consumed_at
       FROM wheel_spins
       WHERE id = ? AND user_id = ?
       FOR UPDATE`,
      [rewardId, userId]
    );

    if (rows.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Wheel reward not found for this user' });
    }

    const reward = mapWheelSpinReward(rows[0]);
    if (!reward || reward.type !== 'discount' || reward.value <= 0) {
      await connection.rollback();
      connection.release();
      return res.status(400).json({ message: 'This wheel reward cannot be applied as a discount' });
    }

    await connection.query(
      `UPDATE users
       SET active_discount_percent = ?, discount_expires_at = DATE_ADD(NOW(), INTERVAL 24 HOUR)
       WHERE id = ?`,
      [reward.value, userId]
    );

    await connection.query(
      'UPDATE wheel_spins SET consumed_at = NOW() WHERE id = ? AND user_id = ?',
      [rewardId, userId]
    );

    await connection.commit();
    connection.release();

    return res.status(200).json({
      message: 'Wheel reward applied successfully',
      discountPercent: reward.value,
    });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Apply wheel reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.consumeWheelReward = async (req, res) => {
  try {
    const { rewardId } = req.params;
    const userId = req.user.id;
    const connection = await db.getConnection();
    await ensureWheelRewardConsumedColumn(connection);

    const [rows] = await connection.query(
      `SELECT id
       FROM wheel_spins
       WHERE id = ? AND user_id = ? AND consumed_at IS NULL`,
      [rewardId, userId]
    );

    if (rows.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Wheel reward not found for this user' });
    }

    await connection.query(
      'UPDATE wheel_spins SET consumed_at = NOW() WHERE id = ? AND user_id = ?',
      [rewardId, userId]
    );
    connection.release();

    return res.status(200).json({ message: 'Wheel reward consumed successfully' });
  } catch (error) {
    console.error('Consume wheel reward error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.canSpinWheel = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    const [spins] = await connection.query(
      'SELECT * FROM wheel_spins WHERE user_id = ? AND DATE(spin_date) = CURDATE() LIMIT 1',
      [userId]
    );
    connection.release();
    const canSpin = spins.length === 0;
    return res.status(200).json({
      can_spin: canSpin,
      message: canSpin ? 'Ready to spin' : 'Already spun today'
    });
  } catch (error) {
    console.error('Check spin error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getLastWheelSpin = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    const [spins] = await connection.query(
      'SELECT spin_date FROM wheel_spins WHERE user_id = ? ORDER BY spin_date DESC LIMIT 1',
      [userId]
    );
    connection.release();
    if (spins.length === 0) {
      return res.status(200).json({ last_spin: null });
    }
    return res.status(200).json({ last_spin: spins[0].spin_date });
  } catch (error) {
    console.error('Get last spin error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getNextSpinTime = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    const [spins] = await connection.query(
      'SELECT spin_date FROM wheel_spins WHERE user_id = ? AND DATE(spin_date) = CURDATE() ORDER BY spin_date DESC LIMIT 1',
      [userId]
    );
    connection.release();
    if (spins.length === 0) {
      return res.status(200).json({ next_spin: null });
    }
    const lastSpin = new Date(spins[0].spin_date);
    const nextSpin = new Date(lastSpin);
    nextSpin.setDate(nextSpin.getDate() + 1);
    return res.status(200).json({ next_spin: nextSpin });
  } catch (error) {
    console.error('Get next spin time error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getSpinStreak = async (req, res) => {
  try {
    const { userId } = req.params;
    const connection = await db.getConnection();
    const [result] = await connection.query(
      'SELECT COUNT(*) as streak FROM wheel_spins WHERE user_id = ? AND DATE(spin_date) >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)',
      [userId]
    );
    connection.release();
    return res.status(200).json({ streak: result[0].streak || 0 });
  } catch (error) {
    console.error('Get streak error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
