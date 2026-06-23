const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
require('dotenv').config();

function buildSportsSectionBlueprints(pricePerSeat) {
  const configs = [
    { stand: 'N', firstPrice: pricePerSeat * 1.3, secondPrice: pricePerSeat * 1.1 },
    { stand: 'E', firstPrice: pricePerSeat * 1.9, secondPrice: pricePerSeat * 1.7 },
    { stand: 'S', firstPrice: pricePerSeat * 1.3, secondPrice: pricePerSeat * 1.1 },
    { stand: 'W', firstPrice: pricePerSeat * 0.9, secondPrice: pricePerSeat * 1.0 }
  ];

  const sections = [];
  for (const config of configs) {
    for (let index = 1; index <= 4; index += 1) {
      sections.push({
        section: `${config.stand}${100 + index}`,
        price: Number(config.firstPrice.toFixed(2))
      });
    }
    for (let index = 1; index <= 4; index += 1) {
      sections.push({
        section: `${config.stand}${200 + index}`,
        price: Number(config.secondPrice.toFixed(2))
      });
    }
  }

  return sections;
}

async function seedCinemaSeats(connection, eventId, totalSeats, pricePerSeat, vipPrice) {
  const safeTotalSeats = Math.max(Number(totalSeats) || 0, 1);
  const vipSeatCount = safeTotalSeats > 1
    ? Math.max(Math.round(safeTotalSeats * 0.2), 1)
    : 0;
  const standardSeatCount = Math.max(safeTotalSeats - vipSeatCount, 1);
  const sections = [{ section: 'Standard', total: standardSeatCount, price: pricePerSeat }];

  if (vipSeatCount > 0) {
    sections.push({
      section: 'VIP',
      total: vipSeatCount,
      price: vipPrice || (pricePerSeat * 1.5)
    });
  }

  for (const section of sections) {
    const columns = Math.min(10, section.total);
    for (let seatIndex = 0; seatIndex < section.total; seatIndex += 1) {
      const rowNumber = Math.floor(seatIndex / columns) + 1;
      const colNumber = (seatIndex % columns) + 1;
      const seatLabel = `${String.fromCharCode(64 + rowNumber)}${colNumber}`;

      await connection.query(
        `INSERT INTO event_seats
         (event_id, seat_number, section, \`row_number\`, \`col_number\`, is_available, price)
         VALUES (?, ?, ?, ?, ?, 1, ?)`,
        [eventId, seatLabel, section.section, rowNumber, colNumber, section.price]
      );
    }
  }
}

async function seedSportsSeats(connection, eventId, totalSeats, pricePerSeat) {
  const sections = buildSportsSectionBlueprints(Number(pricePerSeat) || 0);
  const safeTotalSeats = Math.max(Number(totalSeats) || 0, sections.length);
  const baseSeatsPerSection = Math.floor(safeTotalSeats / sections.length);
  let remainder = safeTotalSeats % sections.length;

  for (const section of sections) {
    const total = baseSeatsPerSection + (remainder > 0 ? 1 : 0);
    if (remainder > 0) {
      remainder -= 1;
    }

    for (let index = 1; index <= total; index += 1) {
      await connection.query(
        `INSERT INTO event_seats
         (event_id, seat_number, section, \`row_number\`, \`col_number\`, is_available, price)
         VALUES (?, ?, ?, ?, ?, 1, ?)`,
        [eventId, `${section.section}-${index}`, section.section, 1, index, section.price]
      );
    }
  }
}

async function seedDatabase() {
  try {
    const connection = await mysql.createConnection({
      host: process.env.DB_HOST,
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD,
      database: process.env.DB_NAME
    });

    console.log('Starting database seeding...\n');

    // Clear existing data (optional - comment out if you want to preserve data)
    // await connection.query('DELETE FROM auctions');
    // await connection.query('DELETE FROM bids');
    // await connection.query('DELETE FROM products');
    // await connection.query('DELETE FROM events');
    // await connection.query('DELETE FROM rewards');

    // Check if data already exists
    const [existingEvents] = await connection.query('SELECT COUNT(*) as count FROM events');
    if (existingEvents[0].count > 0) {
      console.log('✓ Events already exist, skipping seed data');
      await connection.end();
      return;
    }

    // Insert Admin User
    console.log('Seeding admin user...');
    if (!process.env.ADMIN_EMAIL || !process.env.ADMIN_PASSWORD) {
      throw new Error('ADMIN_EMAIL and ADMIN_PASSWORD must be set in backend/.env before seeding admin data.');
    }
    const adminPassword = await bcrypt.hash(process.env.ADMIN_PASSWORD, 10);
    await connection.query(
      'INSERT INTO admins (username, email, password, full_name, role) VALUES (?, ?, ?, ?, ?)',
      [
        process.env.ADMIN_USERNAME || 'admin',
        process.env.ADMIN_EMAIL,
        adminPassword,
        process.env.ADMIN_FULL_NAME || 'Admin User',
        'admin'
      ]
    );
    console.log('✓ Admin user created\n');

    // Get admin ID
    const [adminResult] = await connection.query('SELECT id FROM admins LIMIT 1');
    const adminId = adminResult[0].id;

    // Insert Events
    console.log('Seeding events...');
    const events = [
      {
        title: 'Captain America: Brave New World',
        description: 'Experience the thrilling new adventure of America\'s greatest hero. Join us for an exclusive premiere screening.',
        event_type: 'Cinema',
        start_date: new Date('2026-04-15 19:00:00'),
        end_date: new Date('2026-04-15 21:30:00'),
        location: 'CinemaMax Palace, Al-Shorta St.',
        total_seats: 500,
        available_seats: 450,
        price_per_seat: 150,
        vip_price: 250,
        student_price: 100,
        image_url: 'https://via.placeholder.com/500x300?text=Captain+America',
        currency: 'ALL'
      },
      {
        title: 'Travis Scott: Coachella Valley Music Festival',
        description: 'One of the biggest music events of the year. Travis Scott headlines Coachella with an unforgettable performance.',
        event_type: 'Music',
        start_date: new Date('2026-05-10 20:00:00'),
        end_date: new Date('2026-05-10 23:00:00'),
        location: 'Coachella Valley, California',
        total_seats: 10000,
        available_seats: 8500,
        price_per_seat: 200,
        vip_price: 500,
        student_price: 150,
        image_url: 'https://via.placeholder.com/500x300?text=Travis+Scott',
        currency: 'ALL'
      },
      {
        title: 'Color Day Festival 2026',
        description: 'A vibrant celebration of art, music, and color. Join thousands of artists and performers for a magical day.',
        event_type: 'Festival',
        start_date: new Date('2026-06-01 10:00:00'),
        end_date: new Date('2026-06-01 22:00:00'),
        location: 'Central Park, Downtown District',
        total_seats: 5000,
        available_seats: 4200,
        price_per_seat: 75,
        vip_price: 150,
        student_price: 50,
        image_url: 'https://via.placeholder.com/500x300?text=Color+Day+Festival',
        currency: 'ALL'
      },
      {
        title: 'UEFA Champions League Final',
        description: 'The most prestigious club football tournament culminates in this spectacular final. Watch two legendary teams battle for glory.',
        event_type: 'Sports',
        start_date: new Date('2026-06-15 20:00:00'),
        end_date: new Date('2026-06-15 22:30:00'),
        location: 'Olympic Stadium, Stadium District',
        total_seats: 80000,
        available_seats: 65000,
        price_per_seat: 300,
        vip_price: 800,
        student_price: 200,
        image_url: 'https://via.placeholder.com/500x300?text=UEFA+Champions+League',
        currency: 'ALL'
      },
      {
        title: 'Tech Summit 2026 Conference',
        description: 'Leading tech innovators and entrepreneurs gather to discuss the future. 3-day conference with keynotes, workshops, and networking.',
        event_type: 'Conference',
        start_date: new Date('2026-07-20 09:00:00'),
        end_date: new Date('2026-07-22 17:00:00'),
        location: 'Convention Center, Business District',
        total_seats: 2000,
        available_seats: 1500,
        price_per_seat: 500,
        vip_price: 1500,
        student_price: 250,
        image_url: 'https://via.placeholder.com/500x300?text=Tech+Summit',
        currency: 'ALL'
      },
      {
        title: 'Cinematic Experiences: The Matrix',
        description: 'A special screening and analysis of the iconic film that revolutionized cinema. Followed by a panel discussion with filmmakers.',
        event_type: 'Cinema',
        start_date: new Date('2026-08-05 18:00:00'),
        end_date: new Date('2026-08-05 21:00:00'),
        location: 'ArtHouse Cinema, Cultural Quarter',
        total_seats: 300,
        available_seats: 250,
        price_per_seat: 50,
        vip_price: 100,
        student_price: 30,
        image_url: 'https://via.placeholder.com/500x300?text=The+Matrix',
        currency: 'ALL'
      }
    ];

    const createdEvents = [];
    for (const event of events) {
      const [result] = await connection.query(
        `INSERT INTO events 
         (title, description, event_type, start_date, end_date, location, total_seats, available_seats, 
          price_per_seat, vip_price, student_price, image_url, currency, created_by) 
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          event.title, event.description, event.event_type, event.start_date, event.end_date,
          event.location, event.total_seats, event.available_seats, event.price_per_seat,
          event.vip_price, event.student_price, event.image_url, event.currency, adminId
        ]
      );
      createdEvents.push({ id: result.insertId, ...event });
    }
    console.log(`✓ ${events.length} events created\n`);

    for (const event of createdEvents) {
      if (event.event_type.toLowerCase() === 'cinema') {
        await seedCinemaSeats(
          connection,
          event.id,
          event.total_seats,
          event.price_per_seat,
          event.vip_price
        );
      } else if (event.event_type.toLowerCase() === 'sports') {
        await seedSportsSeats(
          connection,
          event.id,
          event.total_seats,
          event.price_per_seat
        );
      }
    }
    console.log('Event seats created\n');

    // Insert Products
    console.log('Seeding products...');
    const products = [
      {
        title: 'AC/DC Hoodie',
        description: 'Official AC/DC merchandise hoodie with classic band artwork. Premium quality, comfortable fit.',
        price: 45.99,
        coin_price: 500,
        category: 'Merchandise',
        image_url: 'https://via.placeholder.com/300x300?text=AC/DC+Hoodie',
        stock: 100
      },
      {
        title: 'Astroworld Hoodie',
        description: 'Limited edition Travis Scott Astroworld hoodie. Collectible piece of music history.',
        price: 65.99,
        coin_price: 800,
        category: 'Merchandise',
        image_url: 'https://via.placeholder.com/300x300?text=Astroworld+Hoodie',
        stock: 50
      },
      {
        title: 'Premium Concert Plis',
        description: 'High-quality comfortable plis for any concert. One size fits all.',
        price: 25.99,
        coin_price: 300,
        category: 'Apparel',
        image_url: 'https://via.placeholder.com/300x300?text=Concert+Plis',
        stock: 200
      },
      {
        title: 'Limited Edition Vinyl Record',
        description: 'Collectible vinyl record from legendary artist. Mint condition, original packaging.',
        price: 89.99,
        coin_price: 1200,
        category: 'Collectibles',
        image_url: 'https://via.placeholder.com/300x300?text=Vinyl+Record',
        stock: 30
      },
      {
        title: 'World Cup Trophy Memorabilia',
        description: 'Official World Cup trophy replica and signed memorabilia from champions.',
        price: 150.00,
        coin_price: 2000,
        category: 'Collectibles',
        image_url: 'https://via.placeholder.com/300x300?text=World+Cup+Trophy',
        stock: 15
      },
      {
        title: 'Rafael Leão Football Card',
        description: 'Rare signed football card of Rafael Leão. Perfect for sports card collectors.',
        price: 120.00,
        coin_price: 1500,
        category: 'Sports Cards',
        image_url: 'https://via.placeholder.com/300x300?text=Rafael+Leao+Card',
        stock: 25
      }
    ];

    const productIds = [];
    for (const product of products) {
      const [result] = await connection.query(
        `INSERT INTO products 
         (title, description, price, coin_price, category, image_url, stock, created_by) 
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [product.title, product.description, product.price, product.coin_price, 
         product.category, product.image_url, product.stock, adminId]
      );
      productIds.push(result.insertId);
    }
    console.log(`✓ ${products.length} products created\n`);

    // Insert Auctions
    console.log('Seeding auctions...');
    const auctions = [
      {
        product_id: productIds[4], // World Cup Trophy
        starting_price: 500,
        current_price: 750,
        start_date: new Date('2026-04-10 10:00:00'),
        end_date: new Date('2026-04-17 18:00:00'),
        title: 'World Cup Trophy Memorabilia - Auction'
      },
      {
        product_id: productIds[5], // Rafael Leão Card
        starting_price: 300,
        current_price: 450,
        start_date: new Date('2026-04-12 12:00:00'),
        end_date: new Date('2026-04-19 20:00:00'),
        title: 'Rafael Leão Signed Football Card - Auction'
      },
      {
        product_id: productIds[3], // Vinyl Record
        starting_price: 200,
        current_price: 320,
        start_date: new Date('2026-04-08 14:00:00'),
        end_date: new Date('2026-04-15 22:00:00'),
        title: 'Limited Edition Vinyl Record - Auction'
      },
      {
        product_id: productIds[1], // Astroworld Hoodie
        starting_price: 100,
        current_price: 180,
        start_date: new Date('2026-04-09 16:00:00'),
        end_date: new Date('2026-04-16 19:00:00'),
        title: 'Astroworld Hoodie - Auction'
      }
    ];

    for (const auction of auctions) {
      await connection.query(
        `INSERT INTO auctions 
         (product_id, starting_price, current_price, start_date, end_date, status, created_by) 
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [auction.product_id, auction.starting_price, auction.current_price, 
         auction.start_date, auction.end_date, 'active', adminId]
      );
    }
    console.log(`✓ ${auctions.length} auctions created\n`);

    // Insert Wheel Rewards
    console.log('Seeding wheel rewards...');
    const rewards = [
      {
        title: '10 Coins',
        description: 'Win 10 coins from the lucky wheel!',
        coins_required: 0,
        discount_percent: 0,
        image_url: 'https://via.placeholder.com/100x100?text=10+Coins',
        product_id: null
      },
      {
        title: '15 Coins',
        description: 'Win 15 coins from the lucky wheel!',
        coins_required: 0,
        discount_percent: 0,
        image_url: 'https://via.placeholder.com/100x100?text=15+Coins',
        product_id: null
      },
      {
        title: '20 Coins',
        description: 'Win 20 coins from the lucky wheel!',
        coins_required: 0,
        discount_percent: 0,
        image_url: 'https://via.placeholder.com/100x100?text=20+Coins',
        product_id: null
      },
      {
        title: '50 Coins',
        description: 'Win 50 coins from the lucky wheel!',
        coins_required: 0,
        discount_percent: 0,
        image_url: 'https://via.placeholder.com/100x100?text=50+Coins',
        product_id: null
      },
      {
        title: 'Try Again Tomorrow',
        description: 'Better luck next time! Spin again tomorrow.',
        coins_required: 0,
        discount_percent: 0,
        image_url: 'https://via.placeholder.com/100x100?text=Try+Again',
        product_id: null
      },
      {
        title: '15% Discount - All Products',
        description: 'Get 15% off on any product from the shop.',
        coins_required: 0,
        discount_percent: 15,
        image_url: 'https://via.placeholder.com/100x100?text=15%+Discount',
        product_id: null
      },
      {
        title: '25% Discount - Collectibles',
        description: 'Get 25% off on limited edition collectibles.',
        coins_required: 0,
        discount_percent: 25,
        image_url: 'https://via.placeholder.com/100x100?text=25%+Discount',
        product_id: null
      }
    ];

    for (const reward of rewards) {
      await connection.query(
        `INSERT INTO rewards 
         (title, description, coins_required, discount_percent, image_url, product_id, created_by) 
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [reward.title, reward.description, reward.coins_required, reward.discount_percent, 
         reward.image_url, reward.product_id, adminId]
      );
    }
    console.log(`✓ ${rewards.length} wheel rewards created\n`);

    await connection.end();
    console.log('✅ Database seeding completed successfully!\n');
    console.log('Summary:');
    console.log(`  - ${events.length} events`);
    console.log(`  - ${products.length} products`);
    console.log(`  - ${auctions.length} auctions`);
    console.log(`  - ${rewards.length} rewards`);
  } catch (error) {
    console.error('❌ Error seeding database:', error);
    process.exit(1);
  }
}

// Run seeding
if (require.main === module) {
  seedDatabase();
}

module.exports = seedDatabase;
