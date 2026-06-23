const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const db = require('../config/database');
const validator = require('validator');

// User Signup
exports.userSignup = async (req, res) => {
  try {
    const { username, email, password, full_name, phone } = req.body;

    // Validation
    if (!username || !email || !password) {
      return res.status(400).json({ message: 'Username, email, and password are required' });
    }

    if (!validator.isEmail(email)) {
      return res.status(400).json({ message: 'Invalid email format' });
    }

    if (password.length < 6) {
      return res.status(400).json({ message: 'Password must be at least 6 characters' });
    }

    const connection = await db.getConnection();

    // Check if user exists
    const [existingUser] = await connection.query(
      'SELECT id FROM users WHERE email = ? OR username = ?',
      [email, username]
    );

    if (existingUser.length > 0) {
      connection.release();
      return res.status(400).json({ message: 'User already exists' });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // Create user
    await connection.query(
      'INSERT INTO users (username, email, password, full_name, phone, coins) VALUES (?, ?, ?, ?, ?, ?)',
      [username, email, hashedPassword, full_name || null, phone || null, 0]
    );

    connection.release();

    return res.status(201).json({ message: 'User created successfully' });
  } catch (error) {
    console.error('Signup error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// User Login
exports.userLogin = async (req, res) => {
  try {
    const { email, username, password } = req.body;
    const loginIdentifier = email || username;

    if (!loginIdentifier || !password) {
      return res.status(400).json({ message: 'Email or username and password are required' });
    }

    const connection = await db.getConnection();

    const [admins] = await connection.query(
      'SELECT id FROM admins WHERE email = ? OR username = ? LIMIT 1',
      [loginIdentifier, loginIdentifier]
    );

    if (admins.length > 0) {
      connection.release();
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const [users] = await connection.query(
      `SELECT id, username, email, password, full_name, phone, profile_picture, coins,
              active_discount_percent, discount_expires_at, created_at, is_guest
       FROM users
       WHERE (email = ? OR username = ?) AND is_guest = 0`,
      [loginIdentifier, loginIdentifier]
    );

    if (users.length === 0) {
      connection.release();
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const user = users[0];

    // Check password
    const isPasswordValid = await bcrypt.compare(password, user.password);

    if (!isPasswordValid) {
      connection.release();
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    connection.release();

    // Generate JWT
    const token = jwt.sign(
      {
        id: user.id,
        username: user.username,
        email: user.email,
        role: 'user'
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRE }
    );

    return res.status(200).json({
      message: 'Login successful',
      token,
      user: {
        id: user.id,
        username: user.username,
        email: user.email,
        full_name: user.full_name,
        phone: user.phone,
        profile_picture: user.profile_picture,
        coins: user.coins,
        active_discount_percent: user.active_discount_percent,
        discount_expires_at: user.discount_expires_at,
        created_at: user.created_at,
        role: 'user'
      }
    });
  } catch (error) {
    console.error('Login error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.guestLogin = async (req, res) => {
  let connection;
  try {
    connection = await db.getConnection();

    // Always create a brand-new guest account so guest state is never reused.
    const guestId = crypto.randomBytes(6).toString('hex');
    const username = `guest_${guestId}`;
    const email = `${username}@guest.anticoplatform.local`;
    const guestPassword = await bcrypt.hash(
      crypto.randomBytes(16).toString('hex'),
      10
    );

    const [result] = await connection.query(
      `INSERT INTO users
       (username, email, password, full_name, phone, coins, is_guest)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [username, email, guestPassword, 'Guest User', null, 0, 1]
    );

    connection.release();

    const token = jwt.sign(
      {
        id: result.insertId,
        username,
        email,
        role: 'guest'
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRE }
    );

    return res.status(201).json({
      message: 'Guest session created',
      token,
      user: {
        id: result.insertId,
        username,
        email,
        full_name: 'Guest User',
        phone: null,
        profile_picture: null,
        coins: 0,
        role: 'guest',
        is_guest: true
      }
    });
  } catch (error) {
    if (connection) {
      try {
        connection.release();
      } catch (_) {}
    }
    console.error('Guest login error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// Admin Signup
exports.adminSignup = async (req, res) => {
  try {
    const setupToken = process.env.ADMIN_SIGNUP_TOKEN;
    const providedToken = req.header('X-Admin-Setup-Token');

    if (!setupToken || providedToken !== setupToken) {
      return res.status(404).json({ message: 'Route not found' });
    }

    const { username, email, password, full_name } = req.body;

    if (!username || !email || !password) {
      return res.status(400).json({ message: 'Username, email, and password are required' });
    }

    if (!validator.isEmail(email)) {
      return res.status(400).json({ message: 'Invalid email format' });
    }

    const connection = await db.getConnection();

    const [existingAdmin] = await connection.query(
      'SELECT id FROM admins WHERE email = ? OR username = ?',
      [email, username]
    );

    if (existingAdmin.length > 0) {
      connection.release();
      return res.status(400).json({ message: 'Admin already exists' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    await connection.query(
      'INSERT INTO admins (username, email, password, full_name, role) VALUES (?, ?, ?, ?, ?)',
      [username, email, hashedPassword, full_name || null, 'admin']
    );

    connection.release();

    return res.status(201).json({ message: 'Admin created successfully' });
  } catch (error) {
    console.error('Admin signup error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// Admin Login
exports.adminLogin = async (req, res) => {
  try {
    const { email, username, password } = req.body;
    const loginIdentifier = email || username;

    if (!loginIdentifier || !password) {
      return res.status(400).json({ message: 'Email or username and password are required' });
    }

    const connection = await db.getConnection();

    const [admins] = await connection.query(
      'SELECT id, username, email, password, full_name, role FROM admins WHERE email = ? OR username = ?',
      [loginIdentifier, loginIdentifier]
    );

    if (admins.length === 0) {
      connection.release();
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const admin = admins[0];

    const isPasswordValid = await bcrypt.compare(password, admin.password);

    if (!isPasswordValid) {
      connection.release();
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    connection.release();

    const token = jwt.sign(
      {
        id: admin.id,
        username: admin.username,
        email: admin.email,
        role: 'admin'
      },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRE }
    );

    return res.status(200).json({
      message: 'Login successful',
      token,
      admin: {
        id: admin.id,
        username: admin.username,
        email: admin.email,
        full_name: admin.full_name
      }
    });
  } catch (error) {
    console.error('Admin login error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
