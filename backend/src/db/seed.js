// Creates a demo account with sample data: jayapranawan@encore.lk / E026673
require('dotenv').config();
const path = require('path');
const bcrypt = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');
const { JsonStore } = require('./store');

const store = new JsonStore(process.env.DATA_FILE || path.join(__dirname, '..', '..', 'data', 'db.json'));
const email = 'jayapranawan@encore.lk';
if (store.find('users', (u) => u.email === email)) {
  console.log('Demo user already exists - nothing to do.');
  process.exit(0);
}

const userId = uuidv4();
const now = new Date();
const daysAgo = (n) => new Date(now.getTime() - n * 86400000).toISOString();
const daysAhead = (n) => new Date(now.getTime() + n * 86400000).toISOString();

store.insert('users', { id: userId, name: 'jayapranawan', email, passwordHash: bcrypt.hashSync('E026673', 10), createdAt: now.toISOString() });

const experiences = [
  ['Symphony Under the Stars', 'concert', 'Viharamahadevi Park, Colombo', 12, 5, 'ecstatic', 4500, 'Kasun', 'Unreal string section.'],
  ['Dune: Part Three (IMAX)', 'movie', 'Scope Cinemas, Colombo City Centre', 20, 4, 'happy', 2200, 'Dilini', 'Sound design shook the seats.'],
  ['Sri Lanka vs England - ODI', 'sports', 'R. Premadasa Stadium', 34, 4, 'happy', 3000, 'Office crew', 'Close finish under lights.'],
  ['Kala Pola Art Fair', 'exhibition', 'Green Path, Colombo 7', 47, 3, 'chill', 6500, '', 'Bought a small painting.'],
  ['Stand-up Saturday', 'comedy', 'Barefoot Garden Cafe', 60, 2, 'meh', 1500, 'Ravi', 'Opener was better than headliner.'],
  ['Galle Literary & Music Fest', 'festival', 'Galle Fort', 75, 5, 'ecstatic', 12000, 'Family', 'Best weekend of the year.'],
];
for (const [title, category, venue, ago, rating, mood, spend, companions, notes] of experiences) {
  const ts = daysAgo(ago);
  store.insert('experiences', { id: uuidv4(), userId, title, category, venue, date: ts, rating, mood, spend, companions, notes, createdAt: ts, updatedAt: ts });
}

const plans = [
  ['Colombo Jazz Festival', 'concert', 'Colombo Racecourse', 9, 8000, 'booked', 'Gates open 4pm'],
  ['Hamlet - Workshop Players', 'theatre', 'Lionel Wendt Theatre', 23, 2500, 'wishlist', ''],
  ['Lanka Premier League Final', 'sports', 'R. Premadasa Stadium', 41, 3500, 'wishlist', 'Tickets release next week'],
];
for (const [title, category, venue, ahead, budget, ticketStatus, notes] of plans) {
  const ts = now.toISOString();
  store.insert('plans', { id: uuidv4(), userId, title, category, venue, eventDate: daysAhead(ahead), budget, ticketStatus, notes, createdAt: ts, updatedAt: ts });
}
console.log('Seeded demo account: jayapranawan@encore.lk / E026673');
