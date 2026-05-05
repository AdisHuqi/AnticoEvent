const mysql = require('mysql2/promise');
require('dotenv').config();

async function verifyDatabase() {
  try {
    const connection = await mysql.createConnection({
      host: process.env.DB_HOST,
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD,
      database: process.env.DB_NAME
    });

    console.log('\n📊 Database Verification Report');
    console.log('='.repeat(50));

    // Count events
    const [events] = await connection.query('SELECT COUNT(*) as count FROM events');
    console.log(`\n✅ Events: ${events[0].count} records`);
    if (events[0].count > 0) {
      const [eventList] = await connection.query('SELECT id, title FROM events LIMIT 5');
      eventList.forEach(e => console.log(`   - ${e.title} (ID: ${e.id})`));
    }

    // Count products
    const [products] = await connection.query('SELECT COUNT(*) as count FROM products');
    console.log(`\n✅ Products: ${products[0].count} records`);
    if (products[0].count > 0) {
      const [productList] = await connection.query('SELECT id, title FROM products LIMIT 5');
      productList.forEach(p => console.log(`   - ${p.title} (ID: ${p.id})`));
    }

    // Count auctions
    const [auctions] = await connection.query('SELECT COUNT(*) as count FROM auctions');
    console.log(`\n✅ Auctions: ${auctions[0].count} records`);
    if (auctions[0].count > 0) {
      const [auctionList] = await connection.query('SELECT a.id, p.title, a.current_price FROM auctions a JOIN products p ON a.product_id = p.id LIMIT 5');
      auctionList.forEach(a => console.log(`   - ${a.title} (ID: ${a.id}, Current bid: $${a.current_price})`));
    }

    // Count rewards
    const [rewards] = await connection.query('SELECT COUNT(*) as count FROM rewards');
    console.log(`\n✅ Rewards: ${rewards[0].count} records`);
    if (rewards[0].count > 0) {
      const [rewardList] = await connection.query('SELECT id, title FROM rewards');
      rewardList.forEach(r => console.log(`   - ${r.title} (ID: ${r.id})`));
    }

    // Count users
    const [users] = await connection.query('SELECT COUNT(*) as count FROM users');
    console.log(`\n✅ Users: ${users[0].count} registered accounts`);

    // Count admins
    const [admins] = await connection.query('SELECT COUNT(*) as count FROM admins');
    console.log(`✅ Admins: ${admins[0].count} admin accounts`);

    console.log('\n' + '='.repeat(50));
    console.log('✨ Database is ready for the Flutter app!\n');

    await connection.end();
  } catch (error) {
    console.error('❌ Error verifying database:', error.message);
    process.exit(1);
  }
}

verifyDatabase();
