const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { v4: uuidv4 } = require('uuid');
const { HttpError } = require('../middleware/errorHandler');
const { validateRegister } = require('../validators');

const publicUser = (u) => ({ id: u.id, name: u.name, email: u.email, createdAt: u.createdAt });

function createAuthController({ store, jwtSecret, tokenTtl = '7d' }) {
  const sign = (user) => jwt.sign({ sub: user.id }, jwtSecret, { expiresIn: tokenTtl });

  return {
    // POST /api/auth/register
    async register(req, res, next) {
      const errors = validateRegister(req.body);
      if (errors.length) return next(new HttpError(422, 'Validation failed', errors));
      const email = req.body.email.trim().toLowerCase();
      if (store.find('users', (u) => u.email === email)) {
        return next(new HttpError(409, 'An account with this email already exists'));
      }
      const user = {
        id: uuidv4(),
        name: req.body.name.trim(),
        email,
        passwordHash: await bcrypt.hash(req.body.password, 10),
        createdAt: new Date().toISOString(),
      };
      store.insert('users', user);
      return res.status(201).json({ token: sign(user), user: publicUser(user) });
    },

    // POST /api/auth/login
    async login(req, res, next) {
      const email = String(req.body.email || '').trim().toLowerCase();
      const user = store.find('users', (u) => u.email === email);
      if (!user || !(await bcrypt.compare(String(req.body.password || ''), user.passwordHash))) {
        return next(new HttpError(401, 'Incorrect email or password'));
      }
      return res.json({ token: sign(user), user: publicUser(user) });
    },

    // GET /api/auth/me
    me(req, res, next) {
      const user = store.find('users', (u) => u.id === req.userId);
      if (!user) return next(new HttpError(404, 'User not found'));
      return res.json({ user: publicUser(user) });
    },

    // PUT /api/auth/me  (update display name)
    updateMe(req, res, next) {
      const name = typeof req.body.name === 'string' ? req.body.name.trim() : '';
      if (!name || name.length > 60) {
        return next(new HttpError(422, 'Validation failed', [{ field: 'name', message: 'Name is required (max 60 chars)' }]));
      }
      const user = store.update('users', req.userId, { name });
      if (!user) return next(new HttpError(404, 'User not found'));
      return res.json({ user: publicUser(user) });
    },
  };
}

module.exports = { createAuthController };
