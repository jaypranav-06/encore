const { test, describe, before } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const { v4: uuidv4 } = require('uuid');
const { createApp } = require('../src/app');
const { JsonStore } = require('../src/db/store');

const app = createApp({ store: new JsonStore(null), jwtSecret: 'test-secret', logging: false });
let token;

const sampleExperience = (overrides = {}) => ({
  id: uuidv4(),
  title: 'Bathiya & Santhush Live',
  category: 'concert',
  venue: 'Nelum Pokuna, Colombo',
  date: '2026-11-20T19:00:00.000Z',
  rating: 5,
  mood: 'ecstatic',
  spend: 7500,
  companions: 'Nimal, Sajini',
  notes: 'Encore was amazing',
  ...overrides,
});

describe('Encore API', () => {
  before(async () => {
    const res = await request(app).post('/api/auth/register')
      .send({ name: 'Test User', email: 'test@encore.lk', password: 'secret123' });
    assert.equal(res.status, 201);
    token = res.body.token;
  });

  test('health check responds', async () => {
    const res = await request(app).get('/api/health');
    assert.equal(res.status, 200);
    assert.equal(res.body.status, 'ok');
  });

  test('register rejects invalid input with 422 and field errors', async () => {
    const res = await request(app).post('/api/auth/register').send({ name: '', email: 'bad', password: '1' });
    assert.equal(res.status, 422);
    assert.equal(res.body.error.details.length, 3);
  });

  test('duplicate email returns 409', async () => {
    const res = await request(app).post('/api/auth/register')
      .send({ name: 'Again', email: 'TEST@encore.lk', password: 'secret123' });
    assert.equal(res.status, 409);
  });

  test('login with wrong password returns 401', async () => {
    const res = await request(app).post('/api/auth/login').send({ email: 'test@encore.lk', password: 'nope' });
    assert.equal(res.status, 401);
  });

  test('protected routes require a token', async () => {
    const res = await request(app).get('/api/experiences');
    assert.equal(res.status, 401);
  });

  test('full CRUD cycle on experiences', async () => {
    const exp = sampleExperience();
    const auth = { Authorization: `Bearer ${token}` };

    const created = await request(app).post('/api/experiences').set(auth).send(exp);
    assert.equal(created.status, 201);
    assert.equal(created.body.data.id, exp.id);

    const retried = await request(app).post('/api/experiences').set(auth).send(exp);
    assert.equal(retried.status, 200, 'retrying the same POST must be idempotent');

    const list = await request(app).get('/api/experiences?search=nelum').set(auth);
    assert.equal(list.body.count, 1);

    const updated = await request(app).put(`/api/experiences/${exp.id}`).set(auth)
      .send({ rating: 4, updatedAt: new Date(Date.now() + 1000).toISOString() });
    assert.equal(updated.status, 200);
    assert.equal(updated.body.data.rating, 4);

    const stale = await request(app).put(`/api/experiences/${exp.id}`).set(auth)
      .send({ rating: 1, updatedAt: '2020-01-01T00:00:00.000Z' });
    assert.equal(stale.status, 409, 'older client edit must lose (last write wins)');
    assert.equal(stale.body.data.rating, 4);

    const del = await request(app).delete(`/api/experiences/${exp.id}`).set(auth);
    assert.equal(del.status, 204);
    const gone = await request(app).get(`/api/experiences/${exp.id}`).set(auth);
    assert.equal(gone.status, 404);
  });

  test('experience validation rejects bad rating and category', async () => {
    const res = await request(app).post('/api/experiences').set({ Authorization: `Bearer ${token}` })
      .send(sampleExperience({ rating: 9, category: 'karaoke' }));
    assert.equal(res.status, 422);
    const fields = res.body.error.details.map((d) => d.field);
    assert.deepEqual(fields.sort(), ['category', 'rating']);
  });

  test('plans CRUD and category filter', async () => {
    const auth = { Authorization: `Bearer ${token}` };
    const plan = { id: uuidv4(), title: 'Colombo Comedy Night', category: 'comedy', venue: 'Lionel Wendt', eventDate: '2027-01-15T18:30:00.000Z', budget: 3000, ticketStatus: 'wishlist' };
    assert.equal((await request(app).post('/api/plans').set(auth).send(plan)).status, 201);
    const filtered = await request(app).get('/api/plans?category=comedy').set(auth);
    assert.equal(filtered.body.count, 1);
    const booked = await request(app).put(`/api/plans/${plan.id}`).set(auth).send({ ticketStatus: 'booked' });
    assert.equal(booked.body.data.ticketStatus, 'booked');
    assert.equal((await request(app).delete(`/api/plans/${plan.id}`).set(auth)).status, 204);
  });

  test('users cannot read each other\'s records', async () => {
    const other = await request(app).post('/api/auth/register')
      .send({ name: 'Other', email: 'other@encore.lk', password: 'secret123' });
    const exp = sampleExperience();
    await request(app).post('/api/experiences').set({ Authorization: `Bearer ${token}` }).send(exp);
    const res = await request(app).get(`/api/experiences/${exp.id}`).set({ Authorization: `Bearer ${other.body.token}` });
    assert.equal(res.status, 404);
  });

  test('malformed JSON returns 400 and unknown route returns 404', async () => {
    const bad = await request(app).post('/api/auth/login').set('Content-Type', 'application/json').send('{"email":');
    assert.equal(bad.status, 400);
    const missing = await request(app).get('/api/nothing-here');
    assert.equal(missing.status, 404);
  });
});
