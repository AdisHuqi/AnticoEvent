const db = require('./database');

async function ensureColumn(connection, options) {
  const { tableName, columnName, columnDefinition } = options;

  const [rows] = await connection.query(
    `SELECT COLUMN_NAME
     FROM INFORMATION_SCHEMA.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = ?
       AND COLUMN_NAME = ?`,
    [tableName, columnName]
  );

  if (rows.length > 0) {
    return false;
  }

  await connection.query(
    `ALTER TABLE \`${tableName}\` ADD COLUMN ${columnDefinition}`
  );
  return true;
}

async function ensureRuntimeSchema() {
  const connection = await db.getConnection();

  try {
    const addedActiveDiscount = await ensureColumn(connection, {
      tableName: 'users',
      columnName: 'active_discount_percent',
      columnDefinition:
        '`active_discount_percent` DECIMAL(5, 2) DEFAULT 0 AFTER `is_guest`',
    });

    const addedDiscountExpires = await ensureColumn(connection, {
      tableName: 'users',
      columnName: 'discount_expires_at',
      columnDefinition:
        '`discount_expires_at` DATETIME NULL AFTER `active_discount_percent`',
    });

    if (addedActiveDiscount || addedDiscountExpires) {
      console.log('Database schema updated for reward discount support');
    }

    await connection.query(`
      CREATE TABLE IF NOT EXISTS product_orders (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        payment_method VARCHAR(50) NOT NULL,
        status VARCHAR(50) DEFAULT 'processing',
        shipping_method VARCHAR(100),
        shipping_country VARCHAR(100),
        subtotal_amount DECIMAL(10, 2) NOT NULL DEFAULT 0,
        discount_percent DECIMAL(5, 2) DEFAULT 0,
        discount_amount DECIMAL(10, 2) NOT NULL DEFAULT 0,
        total_amount DECIMAL(10, 2) NOT NULL DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await connection.query(`
      CREATE TABLE IF NOT EXISTS product_order_items (
        id INT PRIMARY KEY AUTO_INCREMENT,
        order_id INT NOT NULL,
        product_id INT NOT NULL,
        product_title VARCHAR(200) NOT NULL,
        unit_price DECIMAL(10, 2) NOT NULL,
        quantity INT NOT NULL,
        line_total DECIMAL(10, 2) NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (order_id) REFERENCES product_orders(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    `);

    await connection.query(
      "UPDATE product_orders SET status = 'processing' WHERE status = 'pending'"
    );

    const addedConfirmedAt = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'confirmed_received_at',
      columnDefinition:
        '`confirmed_received_at` DATETIME NULL AFTER `status`',
    });

    const addedIssueMessage = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'issue_message',
      columnDefinition:
        '`issue_message` LONGTEXT NULL AFTER `confirmed_received_at`',
    });

    const addedIssueReportedAt = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'issue_reported_at',
      columnDefinition:
        '`issue_reported_at` DATETIME NULL AFTER `issue_message`',
    });

    const addedTicketStatus = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'ticket_status',
      columnDefinition:
        "`ticket_status` VARCHAR(30) NOT NULL DEFAULT 'open' AFTER `issue_reported_at`",
    });

    const addedTicketAdminReply = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'ticket_admin_reply',
      columnDefinition:
        '`ticket_admin_reply` LONGTEXT NULL AFTER `ticket_status`',
    });

    const addedTicketAdminRepliedAt = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'ticket_admin_replied_at',
      columnDefinition:
        '`ticket_admin_replied_at` DATETIME NULL AFTER `ticket_admin_reply`',
    });

    const addedTicketClosedAt = await ensureColumn(connection, {
      tableName: 'product_orders',
      columnName: 'ticket_closed_at',
      columnDefinition:
        '`ticket_closed_at` DATETIME NULL AFTER `ticket_admin_replied_at`',
    });

    if (
      addedConfirmedAt ||
      addedIssueMessage ||
      addedIssueReportedAt ||
      addedTicketStatus ||
      addedTicketAdminReply ||
      addedTicketAdminRepliedAt ||
      addedTicketClosedAt
    ) {
      console.log('Database schema updated for product order confirmation support');
    }

    await connection.query(`
      CREATE TABLE IF NOT EXISTS stripe_checkout_sessions (
        id INT PRIMARY KEY AUTO_INCREMENT,
        stripe_session_id VARCHAR(255) NULL UNIQUE,
        user_id INT NOT NULL,
        checkout_type VARCHAR(30) NOT NULL,
        payload JSON NOT NULL,
        status VARCHAR(30) NOT NULL DEFAULT 'created',
        related_id INT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);

    await connection.query(`
      CREATE TABLE IF NOT EXISTS user_notifications (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        type VARCHAR(50) NOT NULL DEFAULT 'general',
        title VARCHAR(200) NOT NULL,
        message LONGTEXT NOT NULL,
        related_order_id INT NULL,
        is_read TINYINT(1) NOT NULL DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (related_order_id) REFERENCES product_orders(id) ON DELETE SET NULL
      )
    `);

    const addedBidCountryCode = await ensureColumn(connection, {
      tableName: 'bids',
      columnName: 'country_code',
      columnDefinition:
        '`country_code` VARCHAR(2) NULL AFTER `user_id`',
    });

    if (addedBidCountryCode) {
      console.log('Database schema updated for auction bid country support');
    }
  } finally {
    connection.release();
  }
}

module.exports = {
  ensureRuntimeSchema,
};
