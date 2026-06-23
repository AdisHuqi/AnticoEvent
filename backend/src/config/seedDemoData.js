const bcrypt = require('bcryptjs');
const db = require('./database');

const demoEvents = [
  {
    title: 'Captain America: Brave New World',
    description:
      'Join us for an action-packed evening featuring the latest Captain America adventure. Experience stunning visuals and thrilling moments with fellow fans.',
    event_type: 'cinema',
    start_date: '2026-12-15 20:00:00',
    end_date: '2026-12-15 23:00:00',
    location: 'Metropolitan Theater, New York, NY',
    total_seats: 70,
    available_seats: 70,
    price_per_seat: 18.0,
    image_url: 'assets/images/Selection.jpg',
  },
  {
    title: 'Travis Scott: Coachella Valley Music Festival',
    description:
      'Experience an unforgettable weekend of music featuring world-class artists. Two days of non-stop entertainment in the desert.',
    event_type: 'festival',
    start_date: '2026-12-20 18:00:00',
    end_date: '2026-12-21 23:30:00',
    location: 'Coachella Valley, California',
    total_seats: 10000,
    available_seats: 10000,
    price_per_seat: 85.0,
    image_url: 'assets/images/travisScott.jpg',
  },
  {
    title: 'Color Day Festival 2026',
    description:
      'A vibrant celebration of colors! Paint the town with us in this unique festival experience.',
    event_type: 'festival',
    start_date: '2026-11-22 15:00:00',
    end_date: '2026-11-22 22:00:00',
    location: 'Central Park, New York',
    total_seats: 5000,
    available_seats: 5000,
    price_per_seat: 25.0,
    image_url: 'assets/images/ColorDay.jpg',
  },
  {
    title: 'UEFA Champions League Final',
    description:
      'Experience the pinnacle of European football. Watch the best teams compete for the coveted trophy.',
    event_type: 'sports',
    start_date: '2026-10-10 21:00:00',
    end_date: '2026-10-10 23:30:00',
    location: 'Estadio da Luz, Lisbon',
    total_seats: 640,
    available_seats: 640,
    price_per_seat: 100.0,
    image_url: 'assets/images/UCL.jpg',
  },
  {
    title: 'Tech Summit 2026 Conference',
    description:
      'Join industry leaders and innovators for discussions on the future of technology.',
    event_type: 'festival',
    start_date: '2026-09-01 09:00:00',
    end_date: '2026-09-01 19:00:00',
    location: 'San Francisco Convention Center',
    total_seats: 2000,
    available_seats: 2000,
    price_per_seat: 199.0,
    image_url: 'assets/images/techsummit.jpg',
  },
  {
    title: 'Cinematic Experiences: The Matrix',
    description:
      'Experience the iconic sci-fi thriller on the big screen. A classic that defined a generation.',
    event_type: 'cinema',
    start_date: '2026-08-28 19:30:00',
    end_date: '2026-08-28 22:00:00',
    location: 'Cineplex, London',
    total_seats: 63,
    available_seats: 63,
    price_per_seat: 16.0,
    image_url: 'assets/images/matrix.jpg',
  },
];

function buildSportsSectionBlueprints(pricePerSeat) {
  const configs = [
    { stand: 'N', firstPrice: pricePerSeat * 1.3, secondPrice: pricePerSeat * 1.1 },
    { stand: 'E', firstPrice: pricePerSeat * 1.9, secondPrice: pricePerSeat * 1.7 },
    { stand: 'S', firstPrice: pricePerSeat * 1.3, secondPrice: pricePerSeat * 1.1 },
    { stand: 'W', firstPrice: pricePerSeat * 0.9, secondPrice: pricePerSeat * 1.0 },
  ];

  const sections = [];
  for (const config of configs) {
    for (let index = 1; index <= 4; index += 1) {
      sections.push({
        section: `${config.stand}${100 + index}`,
        price: Number(config.firstPrice.toFixed(2)),
      });
    }
    for (let index = 1; index <= 4; index += 1) {
      sections.push({
        section: `${config.stand}${200 + index}`,
        price: Number(config.secondPrice.toFixed(2)),
      });
    }
  }

  return sections;
}

const demoProducts = [
  {
    title: 'AC/DC Hoodie',
    description: 'Black hoodie featuring AC/DC classic logo. Perfect for any rock fan.',
    price: 49.99,
    coin_price: 500,
    category: 'Apparel',
    image_url: 'assets/images/acdc.jpg',
    stock: 150,
  },
  {
    title: 'Astroworld Hoodie',
    description: 'Official Astroworld hoodie premium fleece, limited run.',
    price: 59.99,
    coin_price: 600,
    category: 'Apparel',
    image_url: 'assets/images/astroworld.jpg',
    stock: 120,
  },
  {
    title: 'Plis',
    description: 'Limited edition Plis accessory. Lightweight and durable.',
    price: 14.99,
    coin_price: 150,
    category: 'Accessories',
    image_url: 'assets/images/plis.jpg',
    stock: 400,
  },
  {
    title: 'Limited Edition Vinyl Record',
    description: "Exclusive vinyl record signed by the artist. Collector's item.",
    price: 89.99,
    coin_price: 900,
    category: 'Music',
    image_url: 'assets/images/vinly.jpg',
    stock: 50,
  },
  {
    title: 'World Cup Trophy Memorabilia',
    description: 'Authentic-style World Cup trophy replica great for collectors.',
    price: 249.99,
    coin_price: 2500,
    category: 'Memorabilia',
    image_url: 'assets/images/worldcup.jpg',
    stock: 25,
  },
  {
    title: 'Rafael Leao 1/1 Football Card',
    description: 'One-of-one Rafael Leao trading card ultra-rare collectible.',
    price: 999.99,
    coin_price: 5000,
    category: 'Collectibles',
    image_url: 'assets/images/leao.jpg',
    stock: 1,
  },
  {
    title: 'Cole Palmer Signed Boots',
    description: 'Authentic signed football boots worn and signed by Cole Palmer.',
    price: 5000,
    coin_price: null,
    category: 'Sports Memorabilia',
    image_url: 'assets/images/colepalmer.jpg',
    stock: 1,
  },
  {
    title: 'Coyote Cafe Book - Mark Miller',
    description: 'Signed vintage Coyote Cafe book by Mark Miller.',
    price: 800,
    coin_price: null,
    category: 'Books & Memorabilia',
    image_url: 'assets/images/markmiller.jpg',
    stock: 1,
  },
  {
    title: 'Oliver Tree Art Card CD',
    description: 'Limited edition CD with original artwork design. Signed by the artist.',
    price: 400,
    coin_price: null,
    category: 'Music Collectibles',
    image_url: 'assets/images/tree.jpg',
    stock: 1,
  },
  {
    title: 'Super Bowl LIX Official Ball',
    description: 'Official game ball from Super Bowl LIX championship match.',
    price: 990,
    coin_price: null,
    category: 'Sports Memorabilia',
    image_url: 'assets/images/ball.jpg',
    stock: 1,
  },
];

const demoRewards = [
  {
    title: 'Free Event Ticket',
    description: 'Redeem a free ticket for any event.',
    coins_required: 1000,
    image_url: 'assets/images/Selection.jpg',
    discount_percent: null,
  },
  {
    title: '10% Merchandise Discount',
    description: 'Get 10% off any merchandise purchase.',
    coins_required: 300,
    image_url: 'assets/images/acdc.jpg',
    discount_percent: 10,
  },
  {
    title: '5% Ticket Voucher',
    description: 'Save 5% on any ticket purchase.',
    coins_required: 200,
    image_url: 'assets/images/UCL.jpg',
    discount_percent: 5,
  },
  {
    title: '40% Ticket Discount',
    description: 'Get 40% off any ticket.',
    coins_required: 850,
    image_url: 'assets/images/ColorDay.jpg',
    discount_percent: 40,
  },
  {
    title: 'Antico Shop Mystery Box',
    description: 'Mystery box from the Antico shop.',
    coins_required: 700,
    image_url: 'assets/images/worldcup.jpg',
    discount_percent: null,
  },
];

const demoReviews = [
  {
    productTitle: 'AC/DC Hoodie',
    rating: 5,
    comment: 'Great quality hoodie and the print looks sharp.',
    is_anonymous: 0,
  },
  {
    productTitle: 'Limited Edition Vinyl Record',
    rating: 5,
    comment: 'Packaging and sound quality are excellent.',
    is_anonymous: 1,
  },
];

async function ensureUser(connection, table, payload) {
  const [rows] = await connection.query(
    `SELECT id FROM ${table} WHERE email = ? LIMIT 1`,
    [payload.email]
  );

  if (rows.length > 0) {
    return rows[0].id;
  }

  const hashedPassword = await bcrypt.hash(payload.password, 10);

  if (table === 'admins') {
    const [result] = await connection.query(
      'INSERT INTO admins (username, email, password, full_name, role) VALUES (?, ?, ?, ?, ?)',
      [payload.username, payload.email, hashedPassword, payload.full_name, 'admin']
    );
    return result.insertId;
  }

  const [result] = await connection.query(
    'INSERT INTO users (username, email, password, full_name, phone, coins) VALUES (?, ?, ?, ?, ?, ?)',
    [payload.username, payload.email, hashedPassword, payload.full_name, payload.phone, payload.coins]
  );
  return result.insertId;
}

async function seedEvents(connection, adminId) {
  for (const event of demoEvents) {
    const [rows] = await connection.query('SELECT id FROM events WHERE title = ? LIMIT 1', [event.title]);
    let eventId;

    if (rows.length > 0) {
      eventId = rows[0].id;
      await connection.query(
        `UPDATE events
         SET description = ?, event_type = ?, start_date = ?, end_date = ?, location = ?,
             total_seats = ?, available_seats = ?, price_per_seat = ?, image_url = ?, created_by = ?
         WHERE id = ?`,
        [
          event.description,
          event.event_type,
          event.start_date,
          event.end_date,
          event.location,
          event.total_seats,
          event.available_seats,
          event.price_per_seat,
          event.image_url,
          adminId,
          eventId,
        ]
      );
    } else {
      const [result] = await connection.query(
        `INSERT INTO events
         (title, description, event_type, start_date, end_date, location, total_seats, available_seats, price_per_seat, image_url, created_by)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          event.title,
          event.description,
          event.event_type,
          event.start_date,
          event.end_date,
          event.location,
          event.total_seats,
          event.available_seats,
          event.price_per_seat,
          event.image_url,
          adminId,
        ]
      );
      eventId = result.insertId;
    }

    const [seatCountRows] = await connection.query(
      'SELECT COUNT(*) AS count FROM event_seats WHERE event_id = ?',
      [eventId]
    );

    if (event.event_type === 'festival') {
      continue;
    }

    if (event.event_type === 'cinema' && seatCountRows[0].count > 0) {
      continue;
    }

    if (event.event_type === 'sports' && seatCountRows[0].count > 0) {
      await connection.query('DELETE FROM event_seats WHERE event_id = ?', [eventId]);
    }

    if (event.event_type === 'cinema') {
      const sections = [
        { section: 'Standard', rows: 7, cols: 7, price: event.price_per_seat },
        { section: 'VIP', rows: 3, cols: 7, price: event.price_per_seat * 2 },
      ];

      for (const section of sections) {
        for (let row = 1; row <= section.rows; row += 1) {
          for (let col = 1; col <= section.cols; col += 1) {
            await connection.query(
              `INSERT INTO event_seats
               (event_id, seat_number, section, \`row_number\`, \`col_number\`, is_available, price)
               VALUES (?, ?, ?, ?, ?, 1, ?)`,
              [eventId, `${String.fromCharCode(64 + row)}${col}`, section.section, row, col, section.price]
            );
          }
        }
      }
    }

    if (event.event_type === 'sports') {
      const sections = buildSportsSectionBlueprints(event.price_per_seat);
      const baseSeatsPerSection = Math.floor(event.total_seats / sections.length);
      let remainder = event.total_seats % sections.length;

      for (const section of sections) {
        const total = baseSeatsPerSection + (remainder > 0 ? 1 : 0);
        if (remainder > 0) {
          remainder -= 1;
        }

        for (let i = 1; i <= total; i += 1) {
          await connection.query(
            `INSERT INTO event_seats
             (event_id, seat_number, section, \`row_number\`, \`col_number\`, is_available, price)
             VALUES (?, ?, ?, ?, ?, 1, ?)`,
            [eventId, `${section.section}-${i}`, section.section, 1, i, section.price]
          );
        }
      }
    }
  }
}

async function seedProducts(connection, adminId) {
  const productIds = {};

  for (const product of demoProducts) {
    const [rows] = await connection.query('SELECT id FROM products WHERE title = ? LIMIT 1', [product.title]);
    let productId;

    if (rows.length > 0) {
      productId = rows[0].id;
      await connection.query(
        `UPDATE products
         SET description = ?, price = ?, coin_price = ?, category = ?, image_url = ?, stock = ?, created_by = ?
         WHERE id = ?`,
        [
          product.description,
          product.price,
          product.coin_price,
          product.category,
          product.image_url,
          product.stock,
          adminId,
          productId,
        ]
      );
    } else {
      const [result] = await connection.query(
        `INSERT INTO products
         (title, description, price, coin_price, category, image_url, stock, created_by)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          product.title,
          product.description,
          product.price,
          product.coin_price,
          product.category,
          product.image_url,
          product.stock,
          adminId,
        ]
      );
      productId = result.insertId;
    }

    productIds[product.title] = productId;
  }

  return productIds;
}

async function seedAuctions(connection, adminId, productIds) {
  const auctions = [
    {
      productTitle: 'Cole Palmer Signed Boots',
      starting_price: 5000,
      current_price: 5000,
      start_date: '2026-03-15 10:00:00',
      end_date: '2026-12-31 23:59:59',
      status: 'active',
    },
    {
      productTitle: 'Coyote Cafe Book - Mark Miller',
      starting_price: 800,
      current_price: 1200,
      start_date: '2026-03-15 10:00:00',
      end_date: '2026-12-28 23:59:59',
      status: 'active',
    },
    {
      productTitle: 'Oliver Tree Art Card CD',
      starting_price: 400,
      current_price: 400,
      start_date: '2026-03-15 10:00:00',
      end_date: '2027-01-05 23:59:59',
      status: 'active',
    },
    {
      productTitle: 'Super Bowl LIX Official Ball',
      starting_price: 990,
      current_price: 990,
      start_date: '2026-03-15 10:00:00',
      end_date: '2027-01-10 23:59:59',
      status: 'active',
    },
  ];

  for (const auction of auctions) {
    const productId = productIds[auction.productTitle];
    if (!productId) continue;

    const [rows] = await connection.query(
      'SELECT id FROM auctions WHERE product_id = ? LIMIT 1',
      [productId]
    );

    if (rows.length > 0) {
      await connection.query(
        `UPDATE auctions
         SET starting_price = ?, current_price = ?, start_date = ?, end_date = ?, status = ?, created_by = ?
         WHERE id = ?`,
        [
          auction.starting_price,
          auction.current_price,
          auction.start_date,
          auction.end_date,
          auction.status,
          adminId,
          rows[0].id,
        ]
      );
      continue;
    }

    await connection.query(
      `INSERT INTO auctions
       (product_id, starting_price, current_price, start_date, end_date, status, created_by)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        productId,
        auction.starting_price,
        auction.current_price,
        auction.start_date,
        auction.end_date,
        auction.status,
        adminId,
      ]
    );
  }
}

async function seedRewards(connection, adminId) {
  for (const reward of demoRewards) {
    const [rows] = await connection.query('SELECT id FROM rewards WHERE title = ? LIMIT 1', [reward.title]);

    if (rows.length > 0) {
      await connection.query(
        `UPDATE rewards
         SET description = ?, coins_required = ?, image_url = ?, discount_percent = ?, created_by = ?
         WHERE id = ?`,
        [
          reward.description,
          reward.coins_required,
          reward.image_url,
          reward.discount_percent,
          adminId,
          rows[0].id,
        ]
      );
      continue;
    }

    await connection.query(
      `INSERT INTO rewards
       (title, description, coins_required, image_url, discount_percent, product_id, created_by)
       VALUES (?, ?, ?, ?, ?, NULL, ?)`,
      [
        reward.title,
        reward.description,
        reward.coins_required,
        reward.image_url,
        reward.discount_percent,
        adminId,
      ]
    );
  }
}

async function seedReviews(connection, userId, productIds) {
  for (const review of demoReviews) {
    const productId = productIds[review.productTitle];
    if (!productId) continue;

    const [rows] = await connection.query(
      'SELECT id FROM reviews WHERE user_id = ? AND product_id = ? LIMIT 1',
      [userId, productId]
    );

    if (rows.length > 0) {
      await connection.query(
        'UPDATE reviews SET rating = ?, comment = ?, is_anonymous = ? WHERE id = ?',
        [review.rating, review.comment, review.is_anonymous, rows[0].id]
      );
      continue;
    }

    await connection.query(
      'INSERT INTO reviews (user_id, product_id, rating, comment, is_anonymous) VALUES (?, ?, ?, ?, ?)',
      [userId, productId, review.rating, review.comment, review.is_anonymous]
    );
  }
}

async function main() {
  const connection = await db.getConnection();

  try {
    if (!process.env.ADMIN_EMAIL || !process.env.ADMIN_PASSWORD) {
      throw new Error('ADMIN_EMAIL and ADMIN_PASSWORD must be set in backend/.env before seeding demo admin data.');
    }

    const legacyAdminEmail = ['admin', 'example.com'].join('@');
    const hashedAdminPassword = await bcrypt.hash(process.env.ADMIN_PASSWORD, 10);
    await connection.query(
      `UPDATE admins
       SET username = ?, email = ?, password = ?, full_name = ?
       WHERE email = ?`,
      [
        process.env.ADMIN_USERNAME || 'admin',
        process.env.ADMIN_EMAIL,
        hashedAdminPassword,
        process.env.ADMIN_FULL_NAME || 'Antico Admin',
        legacyAdminEmail,
      ]
    );
    await connection.query(
      `UPDATE admins
       SET password = ?
       WHERE email = ?`,
      [hashedAdminPassword, process.env.ADMIN_EMAIL]
    );

    const adminId = await ensureUser(connection, 'admins', {
      username: process.env.ADMIN_USERNAME || 'admin',
      email: process.env.ADMIN_EMAIL,
      password: process.env.ADMIN_PASSWORD,
      full_name: process.env.ADMIN_FULL_NAME || 'Antico Admin',
    });

    const userId = await ensureUser(connection, 'users', {
      username: 'demo',
      email: 'demo@anticoplatform.com',
      password: 'password123',
      full_name: 'Demo User',
      phone: '+355690000000',
      coins: 2500,
    });

    await connection.query('UPDATE users SET coins = ?, full_name = ?, phone = ? WHERE id = ?', [
      2500,
      'Demo User',
      '+355690000000',
      userId,
    ]);

    await seedEvents(connection, adminId);
    const productIds = await seedProducts(connection, adminId);
    await seedAuctions(connection, adminId, productIds);
    await seedRewards(connection, adminId);
    await seedReviews(connection, userId, productIds);

    console.log('Demo accounts ready:');
    console.log('User: demo@anticoplatform.com / password123');
    console.log('Admin account seeded from private environment variables.');
    console.log('Demo data seeded successfully.');
  } catch (error) {
    console.error('Error seeding demo data:', error);
    process.exitCode = 1;
  } finally {
    connection.release();
    await db.end();
  }
}

main();
