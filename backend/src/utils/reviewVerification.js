const crypto = require('crypto');

function normalizeReviewType(type) {
  const normalized = type?.toString().trim().toLowerCase();
  if (normalized === 'product' || normalized === 'event' || normalized === 'auction') {
    return normalized;
  }
  return null;
}

function normalizeVerificationCode(value) {
  return value?.toString().trim().toUpperCase() ?? '';
}

function generateReviewVerificationCode({ userId, type, itemId, sourceId }) {
  const normalizedType = normalizeReviewType(type) || 'review';
  const secret =
    process.env.REVIEW_CODE_SECRET ||
    process.env.JWT_SECRET ||
    'anticoevent-review-verification';
  const digest = crypto
    .createHmac('sha256', secret)
    .update(`${userId}:${normalizedType}:${itemId}:${sourceId}`)
    .digest('hex')
    .slice(0, 8)
    .toUpperCase();

  const prefixMap = {
    product: 'PRD',
    event: 'EVT',
    auction: 'AUC',
    review: 'RVW',
  };

  return `${prefixMap[normalizedType] || 'RVW'}-${String(sourceId).padStart(4, '0')}-${digest}`;
}

module.exports = {
  generateReviewVerificationCode,
  normalizeReviewType,
  normalizeVerificationCode,
};
