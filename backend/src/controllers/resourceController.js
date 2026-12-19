// Generic, user-scoped CRUD controller used for both "experiences" and "plans".
// Designed for an offline-first client:
//  * the client generates the UUID, so a retried POST is idempotent;
//  * PUT carries the client's updatedAt and the server applies last-write-wins,
//    returning 409 + the newer server copy when the client is stale.
const { v4: uuidv4, validate: isUuid } = require('uuid');
const { HttpError } = require('../middleware/errorHandler');

function createResourceController({ store, collection, validate, fields, dateField }) {
  const pick = (body) => {
    const out = {};
    for (const f of fields) if (body[f] !== undefined) out[f] = typeof body[f] === 'string' ? body[f].trim() : body[f];
    return out;
  };
  const owned = (req) => (doc) => doc.userId === req.userId;

  return {
    // GET /api/<collection>?search=&category=
    list(req, res) {
      const { search, category } = req.query;
      let items = store.all(collection, owned(req));
      if (category) items = items.filter((i) => i.category === category);
      if (search) {
        const q = String(search).toLowerCase();
        items = items.filter((i) => `${i.title} ${i.venue} ${i.notes || ''}`.toLowerCase().includes(q));
      }
      items.sort((a, b) => Date.parse(b[dateField]) - Date.parse(a[dateField]));
      res.json({ data: items, count: items.length });
    },

    // GET /api/<collection>/:id
    get(req, res, next) {
      const item = store.find(collection, (d) => d.id === req.params.id && d.userId === req.userId);
      if (!item) return next(new HttpError(404, 'Record not found'));
      return res.json({ data: item });
    },

    // POST /api/<collection>
    create(req, res, next) {
      const errors = validate(req.body);
      if (errors.length) return next(new HttpError(422, 'Validation failed', errors));

      const id = req.body.id || uuidv4();
      if (!isUuid(id)) return next(new HttpError(422, 'Validation failed', [{ field: 'id', message: 'id must be a UUID' }]));

      const existing = store.find(collection, (d) => d.id === id);
      if (existing) {
        if (existing.userId !== req.userId) return next(new HttpError(409, 'Id already in use'));
        return res.status(200).json({ data: existing }); // idempotent retry from the sync queue
      }
      const now = new Date().toISOString();
      const doc = {
        id,
        userId: req.userId,
        ...pick(req.body),
        createdAt: req.body.createdAt || now,
        updatedAt: req.body.updatedAt || now,
      };
      store.insert(collection, doc);
      return res.status(201).json({ data: doc });
    },

    // PUT /api/<collection>/:id
    update(req, res, next) {
      const existing = store.find(collection, (d) => d.id === req.params.id && d.userId === req.userId);
      if (!existing) return next(new HttpError(404, 'Record not found'));

      const errors = validate(req.body, { partial: true });
      if (errors.length) return next(new HttpError(422, 'Validation failed', errors));

      const clientUpdatedAt = req.body.updatedAt ? Date.parse(req.body.updatedAt) : Date.now();
      if (Date.parse(existing.updatedAt) > clientUpdatedAt) {
        // Server already has a newer edit (e.g. from another device): last write wins.
        return res.status(409).json({ error: { status: 409, message: 'Server has a newer version' }, data: existing });
      }
      const updated = store.update(collection, existing.id, {
        ...pick(req.body),
        updatedAt: new Date(clientUpdatedAt).toISOString(),
      });
      return res.json({ data: updated });
    },

    // DELETE /api/<collection>/:id
    remove(req, res, next) {
      const existing = store.find(collection, (d) => d.id === req.params.id && d.userId === req.userId);
      if (!existing) return next(new HttpError(404, 'Record not found'));
      store.remove(collection, existing.id);
      return res.status(204).send();
    },
  };
}

module.exports = { createResourceController };
