const jwt = require('jsonwebtoken');
const { HttpError } = require('./errorHandler');

// Verifies the "Authorization: Bearer <token>" header and attaches req.userId.
function requireAuth(secret) {
  return (req, _res, next) => {
    const header = req.headers.authorization || '';
    const [scheme, token] = header.split(' ');
    if (scheme !== 'Bearer' || !token) {
      return next(new HttpError(401, 'Missing or malformed Authorization header'));
    }
    try {
      const payload = jwt.verify(token, secret);
      req.userId = payload.sub;
      return next();
    } catch (_err) {
      return next(new HttpError(401, 'Invalid or expired token'));
    }
  };
}

module.exports = { requireAuth };
