const db = require('../config/database');

exports.getMyNotifications = async (req, res) => {
  try {
    const userId = req.user.id;
    const connection = await db.getConnection();
    const [notifications] = await connection.query(
      `SELECT id, user_id, type, title, message, related_order_id, is_read, created_at
       FROM user_notifications
       WHERE user_id = ?
       ORDER BY created_at DESC, id DESC`,
      [userId]
    );
    connection.release();

    return res.status(200).json({ notifications });
  } catch (error) {
    console.error('Get notifications error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getUnreadNotificationCount = async (req, res) => {
  try {
    const userId = req.user.id;
    const connection = await db.getConnection();
    const [rows] = await connection.query(
      `SELECT COUNT(*) AS unread_count
       FROM user_notifications
       WHERE user_id = ? AND is_read = 0`,
      [userId]
    );
    connection.release();

    return res.status(200).json({ unreadCount: rows[0]?.unread_count ?? 0 });
  } catch (error) {
    console.error('Get unread notification count error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.markAllNotificationsRead = async (req, res) => {
  try {
    const userId = req.user.id;
    const connection = await db.getConnection();
    await connection.query(
      `UPDATE user_notifications
       SET is_read = 1
       WHERE user_id = ? AND is_read = 0`,
      [userId]
    );
    connection.release();

    return res.status(200).json({ message: 'Notifications marked as read' });
  } catch (error) {
    console.error('Mark notifications read error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
