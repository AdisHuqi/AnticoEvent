const jwt = require('jsonwebtoken');

const verifyToken = (req, res, next) => {
  const token = req.headers.authorization?.split(' ')[1];

  if (!token) {
    return res.status(401).json({ message: 'No token provided' });
  }

  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    req.user = decoded;
    next();
  } catch (error) {
    return res.status(401).json({ message: 'Invalid token' });
  }
};

const verifyAdminToken = (req, res, next) => {
  const token = req.headers.authorization?.split(' ')[1];

  if (!token) {
    return res.status(401).json({ message: 'No token provided' });
  }

  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    if (decoded.role !== 'admin') {
      return res.status(403).json({ message: 'Admin access required' });
    }
    req.admin = decoded;
    next();
  } catch (error) {
    return res.status(401).json({ message: 'Invalid token' });
  }
};

const GUEST_RESTRICTION_MESSAGE =
  'You must create an account or log in to perform this action.';

const verifyNonGuest = (req, res, next) => {
  if (req.user?.role === 'guest') {
    return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
  }
  next();
};

module.exports = {
  verifyToken,
  verifyAdminToken,
  verifyNonGuest,
  GUEST_RESTRICTION_MESSAGE,
};
