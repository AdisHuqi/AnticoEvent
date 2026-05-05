async function createUserNotification(connection, options) {
  const { userId, type, title, message, relatedOrderId = null } = options;

  await connection.query(
    `INSERT INTO user_notifications
     (user_id, type, title, message, related_order_id)
     VALUES (?, ?, ?, ?, ?)`,
    [userId, type || 'general', title, message, relatedOrderId]
  );
}

module.exports = {
  createUserNotification,
};
