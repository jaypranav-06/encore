const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { createAuthController } = require('../controllers/authController');
const { createResourceController } = require('../controllers/resourceController');
const { validateExperience, validatePlan } = require('../validators');

function asyncHandler(fn) {
  return (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
}

function resourceRouter(controller) {
  const r = express.Router();
  r.get('/', controller.list);
  r.get('/:id', controller.get);
  r.post('/', controller.create);
  r.put('/:id', controller.update);
  r.delete('/:id', controller.remove);
  return r;
}

function buildRoutes({ store, jwtSecret }) {
  const router = express.Router();
  const auth = createAuthController({ store, jwtSecret });
  const guard = requireAuth(jwtSecret);

  router.get('/health', (_req, res) => res.json({ status: 'ok', time: new Date().toISOString() }));

  router.post('/auth/register', asyncHandler(auth.register));
  router.post('/auth/login', asyncHandler(auth.login));
  router.get('/auth/me', guard, auth.me);
  router.put('/auth/me', guard, auth.updateMe);

  router.use('/experiences', guard, resourceRouter(createResourceController({
    store,
    collection: 'experiences',
    validate: validateExperience,
    fields: ['title', 'category', 'venue', 'date', 'rating', 'mood', 'spend', 'companions', 'notes'],
    dateField: 'date',
  })));

  router.use('/plans', guard, resourceRouter(createResourceController({
    store,
    collection: 'plans',
    validate: validatePlan,
    fields: ['title', 'category', 'venue', 'eventDate', 'budget', 'ticketStatus', 'notes'],
    dateField: 'eventDate',
  })));

  return router;
}

module.exports = { buildRoutes };
