const mysql = require('mysql2/promise');
require('dotenv').config();

async function setupDatabase() {
  try {
    // Connect to MySQL without database
    const connection = await mysql.createConnection({
      host: process.env.DB_HOST,
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD
    });

    console.log('Creating database...');
    await connection.query(`CREATE DATABASE IF NOT EXISTS ${process.env.DB_NAME}`);
    console.log(`Database '${process.env.DB_NAME}' created/verified`);

    // Connect to the database
    await connection.changeUser({ database: process.env.DB_NAME });

    console.log('Creating tables...');

    // Users table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS users (
        id INT PRIMARY KEY AUTO_INCREMENT,
        username VARCHAR(50) UNIQUE NOT NULL,
        email VARCHAR(100) UNIQUE NOT NULL,
        password VARCHAR(255) NOT NULL,
        full_name VARCHAR(100),
        phone VARCHAR(20),
        profile_picture VARCHAR(255),
        coins INT DEFAULT 0,
        is_guest BOOLEAN DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
      )
    `);
    console.log('✓ Users table created');

    // Admins table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS admins (
        id INT PRIMARY KEY AUTO_INCREMENT,
        username VARCHAR(50) UNIQUE NOT NULL,
        email VARCHAR(100) UNIQUE NOT NULL,
        password VARCHAR(255) NOT NULL,
        full_name VARCHAR(100),
        role VARCHAR(50) DEFAULT 'admin',
        permissions JSON,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
      )
    `);
    console.log('✓ Admins table created');

    // Events table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS events (
        id INT PRIMARY KEY AUTO_INCREMENT,
        title VARCHAR(200) NOT NULL,
        description LONGTEXT,
        event_type VARCHAR(50),
        start_date DATETIME NOT NULL,
        end_date DATETIME NOT NULL,
        location VARCHAR(255),
        total_seats INT,
        available_seats INT,
        price_per_seat DECIMAL(10, 2),
        currency VARCHAR(10) DEFAULT 'ALL',
        vip_price DECIMAL(10, 2),
        student_price DECIMAL(10, 2),
        requires_student_id BOOLEAN DEFAULT 0,
        image_url VARCHAR(255),
        created_by INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (created_by) REFERENCES admins(id)
      )
    `);
    console.log('✓ Events table created');

    const [currencyColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'events'
         AND COLUMN_NAME = 'currency'`,
      [process.env.DB_NAME]
    );

    if (currencyColumn.length === 0) {
      await connection.query(
        "ALTER TABLE events ADD COLUMN currency VARCHAR(10) DEFAULT 'ALL' AFTER price_per_seat"
      );
      console.log('Events table updated with currency column');
    }

    const [vipPriceColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'events'
         AND COLUMN_NAME = 'vip_price'`,
      [process.env.DB_NAME]
    );

    if (vipPriceColumn.length === 0) {
      await connection.query(
        'ALTER TABLE events ADD COLUMN vip_price DECIMAL(10, 2) NULL AFTER price_per_seat'
      );
      console.log('Events table updated with vip_price column');
    }

    const [studentPriceColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'events'
         AND COLUMN_NAME = 'student_price'`,
      [process.env.DB_NAME]
    );

    if (studentPriceColumn.length === 0) {
      await connection.query(
        'ALTER TABLE events ADD COLUMN student_price DECIMAL(10, 2) NULL AFTER vip_price'
      );
      console.log('Events table updated with student_price column');
    }

    const [requiresStudentIdColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'events'
         AND COLUMN_NAME = 'requires_student_id'`,
      [process.env.DB_NAME]
    );

    if (requiresStudentIdColumn.length === 0) {
      await connection.query(
        'ALTER TABLE events ADD COLUMN requires_student_id BOOLEAN DEFAULT 0 AFTER student_price'
      );
      console.log('Events table updated with requires_student_id column');
    }

    const [eventScopeColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'events'
         AND COLUMN_NAME = 'event_scope'`,
      [process.env.DB_NAME]
    );

    if (eventScopeColumn.length === 0) {
      await connection.query(
        'ALTER TABLE events ADD COLUMN event_scope VARCHAR(50) DEFAULT "national" AFTER requires_student_id'
      );
      console.log('Events table updated with event_scope column');
    }

    const [isGuestColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'users'
         AND COLUMN_NAME = 'is_guest'`,
      [process.env.DB_NAME]
    );

    if (isGuestColumn.length === 0) {
      await connection.query(
        'ALTER TABLE users ADD COLUMN is_guest BOOLEAN DEFAULT 0 AFTER coins'
      );
      console.log('Users table updated with is_guest column');
    }

    const [activeDiscountColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'users'
         AND COLUMN_NAME = 'active_discount_percent'`,
      [process.env.DB_NAME]
    );

    if (activeDiscountColumn.length === 0) {
      await connection.query(
        'ALTER TABLE users ADD COLUMN active_discount_percent DECIMAL(5, 2) DEFAULT 0 AFTER is_guest'
      );
      console.log('Users table updated with active_discount_percent column');
    }

    const [discountExpiresColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'users'
         AND COLUMN_NAME = 'discount_expires_at'`,
      [process.env.DB_NAME]
    );

    if (discountExpiresColumn.length === 0) {
      await connection.query(
        'ALTER TABLE users ADD COLUMN discount_expires_at DATETIME NULL AFTER active_discount_percent'
      );
      console.log('Users table updated with discount_expires_at column');
    }

    // Seat Selection for Events/Stadium/Cinema
    await connection.query(`
      CREATE TABLE IF NOT EXISTS event_seats (
        id INT PRIMARY KEY AUTO_INCREMENT,
        event_id INT NOT NULL,
        seat_number VARCHAR(10),
        section VARCHAR(50),
        \`row_number\` INT,
        \`col_number\` INT,
        is_available BOOLEAN DEFAULT 1,
        price DECIMAL(10, 2),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ Event Seats table created');

    // Reservations table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS reservations (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        event_id INT NOT NULL,
        seat_ids JSON,
        total_price DECIMAL(10, 2),
        status VARCHAR(50) DEFAULT 'confirmed',
        reservation_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ Reservations table created');

    // Products table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS products (
        id INT PRIMARY KEY AUTO_INCREMENT,
        title VARCHAR(200) NOT NULL,
        description LONGTEXT,
        price DECIMAL(10, 2) NOT NULL,
        coin_price INT,
        category VARCHAR(100),
        image_url VARCHAR(255),
        stock INT DEFAULT 0,
        created_by INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (created_by) REFERENCES admins(id)
      )
    `);
    console.log('✓ Products table created');

    // Auctions table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS auctions (
        id INT PRIMARY KEY AUTO_INCREMENT,
        product_id INT NOT NULL,
        starting_price DECIMAL(10, 2) NOT NULL,
        current_price DECIMAL(10, 2),
        start_date DATETIME NOT NULL,
        end_date DATETIME NOT NULL,
        highest_bidder_id INT,
        status VARCHAR(50) DEFAULT 'active',
        created_by INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY (highest_bidder_id) REFERENCES users(id) ON DELETE SET NULL,
        FOREIGN KEY (created_by) REFERENCES admins(id)
      )
    `);
    console.log('✓ Auctions table created');

    // Bids table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS bids (
        id INT PRIMARY KEY AUTO_INCREMENT,
        auction_id INT NOT NULL,
        user_id INT NOT NULL,
        country_code VARCHAR(2),
        bid_amount DECIMAL(10, 2) NOT NULL,
        bid_time DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (auction_id) REFERENCES auctions(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        INDEX (auction_id, bid_time DESC)
      )
    `);
    console.log('✓ Bids table created');

    // Reviews table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS reviews (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        product_id INT,
        auction_id INT,
        event_id INT,
        rating INT CHECK (rating >= 1 AND rating <= 5),
        comment LONGTEXT,
        is_anonymous BOOLEAN DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY (auction_id) REFERENCES auctions(id) ON DELETE CASCADE,
        FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ Reviews table created');

    const [reviewAnonymousColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'reviews'
         AND COLUMN_NAME = 'is_anonymous'`,
      [process.env.DB_NAME]
    );

    if (reviewAnonymousColumn.length === 0) {
      await connection.query(
        'ALTER TABLE reviews ADD COLUMN is_anonymous BOOLEAN DEFAULT 0 AFTER comment'
      );
      console.log('Reviews table updated with is_anonymous column');
    }

    const [reviewHiddenColumn] = await connection.query(
      `SELECT COLUMN_NAME
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA = ?
         AND TABLE_NAME = 'reviews'
         AND COLUMN_NAME = 'is_hidden'`,
      [process.env.DB_NAME]
    );

    if (reviewHiddenColumn.length === 0) {
      await connection.query(
        'ALTER TABLE reviews ADD COLUMN is_hidden BOOLEAN DEFAULT 0 AFTER is_anonymous'
      );
      console.log('Reviews table updated with is_hidden column');
    }

    // Wheel Spins table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS wheel_spins (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        result VARCHAR(100),
        coins_won INT DEFAULT 0,
        prize_details JSON,
        spin_date DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ Wheel Spins table created');

    // Rewards table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS rewards (
        id INT PRIMARY KEY AUTO_INCREMENT,
        title VARCHAR(200) NOT NULL,
        description LONGTEXT,
        coins_required INT NOT NULL,
        image_url VARCHAR(255),
        discount_percent INT,
        product_id INT,
        created_by INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY (created_by) REFERENCES admins(id)
      )
    `);
    console.log('✓ Rewards table created');

    // User Rewards table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS user_rewards (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        reward_id INT NOT NULL,
        redeemed BOOLEAN DEFAULT 0,
        redeemed_at DATETIME,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (reward_id) REFERENCES rewards(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ User Rewards table created');

    // Coin Transactions table
    await connection.query(`
      CREATE TABLE IF NOT EXISTS coin_transactions (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        amount INT,
        transaction_type VARCHAR(50),
        description VARCHAR(255),
        balance_after INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);
    console.log('✓ Coin Transactions table created');

    await connection.query(`
      CREATE TABLE IF NOT EXISTS cart_items (
        id INT PRIMARY KEY AUTO_INCREMENT,
        user_id INT NOT NULL,
        product_id INT NOT NULL,
        quantity INT NOT NULL DEFAULT 1,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY unique_user_product (user_id, product_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    `);
    console.log('Cart Items table created');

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
    console.log('Product Orders table created');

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
    console.log('Product Order Items table created');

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
    console.log('Stripe Checkout Sessions table created');

    await connection.end();
    console.log('\n✓ Database setup completed successfully!');
  } catch (error) {
    console.error('Error setting up database:', error);
    process.exit(1);
  }
}

setupDatabase();
