const db = require('../config/database');
const { generateReviewVerificationCode } = require('../utils/reviewVerification');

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

async function seedCinemaSeats(connection, eventId, totalSeats, pricePerSeat, vipPrice) {
  const safeTotalSeats = Math.max(Number(totalSeats) || 0, 1);
  const vipSeatCount = safeTotalSeats > 1
    ? Math.max(Math.round(safeTotalSeats * 0.2), 1)
    : 0;
  const standardSeatCount = Math.max(safeTotalSeats - vipSeatCount, 1);
  const sections = [
    { section: 'Standard', total: standardSeatCount, price: pricePerSeat },
  ];

  if (vipSeatCount > 0) {
    sections.push({
      section: 'VIP',
      total: vipSeatCount,
      price: vipPrice || (pricePerSeat * 1.5),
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
  const blueprints = buildSportsSectionBlueprints(Number(pricePerSeat) || 0);
  const safeTotalSeats = Math.max(Number(totalSeats) || 0, blueprints.length);
  const baseSeatsPerSection = Math.floor(safeTotalSeats / blueprints.length);
  let remainder = safeTotalSeats % blueprints.length;

  for (const blueprint of blueprints) {
    const sectionSeatCount = baseSeatsPerSection + (remainder > 0 ? 1 : 0);
    if (remainder > 0) {
      remainder -= 1;
    }

    for (let seatIndex = 1; seatIndex <= sectionSeatCount; seatIndex += 1) {
      await connection.query(
        `INSERT INTO event_seats
         (event_id, seat_number, section, \`row_number\`, \`col_number\`, is_available, price)
         VALUES (?, ?, ?, ?, ?, 1, ?)`,
        [eventId, `${blueprint.section}-${seatIndex}`, blueprint.section, 1, seatIndex, blueprint.price]
      );
    }
  }
}

async function seedEventSeats(connection, event) {
  if (event.event_type === 'festival') {
    return;
  }

  if (event.event_type === 'cinema') {
    await seedCinemaSeats(
      connection,
      event.id,
      event.total_seats,
      Number(event.price_per_seat) || 0,
      event.vip_price == null ? null : Number(event.vip_price)
    );
    return;
  }

  if (event.event_type === 'sports') {
    await seedSportsSeats(
      connection,
      event.id,
      event.total_seats,
      Number(event.price_per_seat) || 0
    );
  }
}

exports.getAllEvents = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [events] = await connection.query(
      `SELECT *
       FROM events
       ORDER BY
         CASE WHEN start_date >= NOW() THEN 0 ELSE 1 END,
         start_date ASC`
    );
    connection.release();
    
    return res.status(200).json({ events });
  } catch (error) {
    console.error('Get events error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getEventById = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();
    
    const [events] = await connection.query('SELECT * FROM events WHERE id = ?', [id]);
    
    if (events.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Event not found' });
    }
    
    connection.release();
    return res.status(200).json({ event: events[0] });
  } catch (error) {
    console.error('Get event error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getEventSeats = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();
    
    const [seats] = await connection.query(
      'SELECT * FROM event_seats WHERE event_id = ? ORDER BY section, `row_number`, `col_number`',
      [id]
    );
    
    connection.release();
    return res.status(200).json({ seats });
  } catch (error) {
    console.error('Get seats error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getAttendedEvents = async (req, res) => {
  try {
    const { userId } = req.params;
    if (req.user?.role !== 'admin' && String(req.user?.id) !== String(userId)) {
      return res.status(403).json({ message: 'Forbidden' });
    }

    const connection = await db.getConnection();

    const [rows] = await connection.query(
      `SELECT
         r.id AS reservation_id,
         e.id,
         e.title,
         e.description,
         e.event_type,
         e.start_date AS date_time,
         e.location,
         e.image_url,
         e.price_per_seat AS price,
         e.total_seats AS total_tickets,
         e.available_seats AS available_tickets
       FROM reservations r
       JOIN events e ON r.event_id = e.id
       WHERE r.user_id = ?
         AND COALESCE(r.status, 'confirmed') = 'completed'
       ORDER BY e.start_date DESC`,
      [userId]
    );

    connection.release();

    const events = [];
    const seenEventIds = new Set();

    for (const row of rows) {
      if (seenEventIds.has(row.id)) {
        continue;
      }

      seenEventIds.add(row.id);
      events.push({
        ...row,
        review_verification_code: generateReviewVerificationCode({
          userId,
          type: 'event',
          itemId: row.id,
          sourceId: row.reservation_id,
        }),
      });
    }

    return res.status(200).json({ events });
  } catch (error) {
    console.error('Get attended events error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.createEvent = async (req, res) => {
  try {
    const {
      title,
      description,
      event_type,
      start_date,
      end_date,
      location,
      total_seats,
      price_per_seat,
      currency,
      vip_price,
      image_url,
      student_price,
      requires_student_id,
      event_scope
    } = req.body;
    const adminId = req.admin.id;

    if (!title || !start_date || !end_date) {
      return res.status(400).json({ message: 'Title, start_date, and end_date are required' });
    }

    const connection = await db.getConnection();
    
    const [result] = await connection.query(
      `INSERT INTO events (title, description, event_type, start_date, end_date, location, total_seats, available_seats, price_per_seat, currency, vip_price, student_price, requires_student_id, image_url, event_scope, created_by)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        title,
        description,
        event_type,
        start_date,
        end_date,
        location,
        total_seats,
        total_seats,
        price_per_seat,
        currency || 'ALL',
        vip_price ?? null,
        student_price ?? null,
        requires_student_id ? 1 : 0,
        image_url,
        event_scope || 'national',
        adminId
      ]
    );

    await seedEventSeats(connection, {
      id: result.insertId,
      event_type,
      total_seats,
      price_per_seat,
      vip_price,
    });

    connection.release();
    return res.status(201).json({ message: 'Event created successfully', eventId: result.insertId });
  } catch (error) {
    console.error('Create event error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateEvent = async (req, res) => {
  try {
    const { id } = req.params;
    const {
      title,
      description,
      event_type,
      start_date,
      end_date,
      location,
      total_seats,
      price_per_seat,
      currency,
      vip_price,
      image_url,
      student_price,
      requires_student_id,
      event_scope
    } = req.body;

    const connection = await db.getConnection();
    
    await connection.query(
      `UPDATE events
       SET title = ?, description = ?, event_type = ?, start_date = ?, end_date = ?, location = ?, total_seats = ?, price_per_seat = ?, currency = ?, vip_price = ?, student_price = ?, requires_student_id = ?, image_url = ?, event_scope = ?
       WHERE id = ?`,
      [
        title,
        description,
        event_type,
        start_date,
        end_date,
        location,
        total_seats,
        price_per_seat,
        currency || 'ALL',
        vip_price ?? null,
        student_price ?? null,
        requires_student_id ? 1 : 0,
        image_url,
        event_scope || 'national',
        id
      ]
    );

    connection.release();
    return res.status(200).json({ message: 'Event updated successfully' });
  } catch (error) {
    console.error('Update event error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteEvent = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();
    
    await connection.query('DELETE FROM events WHERE id = ?', [id]);
    
    connection.release();
    return res.status(200).json({ message: 'Event deleted successfully' });
  } catch (error) {
    console.error('Delete event error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
