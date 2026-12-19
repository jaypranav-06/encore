// Request-body validation. Returns an array of { field, message } errors.
const CATEGORIES = ['concert', 'movie', 'theatre', 'sports', 'festival', 'comedy', 'exhibition', 'other'];
const MOODS = ['ecstatic', 'happy', 'chill', 'meh', 'disappointed'];
const TICKET_STATUSES = ['wishlist', 'booked'];

const isIsoDate = (v) => typeof v === 'string' && !Number.isNaN(Date.parse(v));
const isNonEmpty = (v, max) => typeof v === 'string' && v.trim().length > 0 && v.trim().length <= max;
const isNumberInRange = (v, min, max) => typeof v === 'number' && Number.isFinite(v) && v >= min && v <= max;

function validateRegister(body) {
  const errors = [];
  if (!isNonEmpty(body.name, 60)) errors.push({ field: 'name', message: 'Name is required (max 60 chars)' });
  if (typeof body.email !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(body.email)) {
    errors.push({ field: 'email', message: 'A valid email is required' });
  }
  if (typeof body.password !== 'string' || body.password.length < 6) {
    errors.push({ field: 'password', message: 'Password must be at least 6 characters' });
  }
  return errors;
}

function validateExperience(body, { partial = false } = {}) {
  const errors = [];
  const need = (field) => !partial || body[field] !== undefined;
  if (need('title') && !isNonEmpty(body.title, 80)) errors.push({ field: 'title', message: 'Title is required (max 80 chars)' });
  if (need('category') && !CATEGORIES.includes(body.category)) errors.push({ field: 'category', message: `Category must be one of ${CATEGORIES.join(', ')}` });
  if (need('venue') && !isNonEmpty(body.venue, 80)) errors.push({ field: 'venue', message: 'Venue is required (max 80 chars)' });
  if (need('date') && !isIsoDate(body.date)) errors.push({ field: 'date', message: 'Date must be an ISO-8601 date' });
  if (need('rating') && !(Number.isInteger(body.rating) && body.rating >= 1 && body.rating <= 5)) errors.push({ field: 'rating', message: 'Rating must be an integer 1-5' });
  if (need('mood') && !MOODS.includes(body.mood)) errors.push({ field: 'mood', message: `Mood must be one of ${MOODS.join(', ')}` });
  if (body.spend !== undefined && !isNumberInRange(body.spend, 0, 10000000)) errors.push({ field: 'spend', message: 'Spend must be a positive number' });
  if (body.companions !== undefined && typeof body.companions !== 'string') errors.push({ field: 'companions', message: 'Companions must be text' });
  if (body.notes !== undefined && (typeof body.notes !== 'string' || body.notes.length > 1000)) errors.push({ field: 'notes', message: 'Notes must be text (max 1000 chars)' });
  return errors;
}

function validatePlan(body, { partial = false } = {}) {
  const errors = [];
  const need = (field) => !partial || body[field] !== undefined;
  if (need('title') && !isNonEmpty(body.title, 80)) errors.push({ field: 'title', message: 'Title is required (max 80 chars)' });
  if (need('category') && !CATEGORIES.includes(body.category)) errors.push({ field: 'category', message: `Category must be one of ${CATEGORIES.join(', ')}` });
  if (need('venue') && !isNonEmpty(body.venue, 80)) errors.push({ field: 'venue', message: 'Venue is required (max 80 chars)' });
  if (need('eventDate') && !isIsoDate(body.eventDate)) errors.push({ field: 'eventDate', message: 'Event date must be an ISO-8601 date' });
  if (body.budget !== undefined && !isNumberInRange(body.budget, 0, 10000000)) errors.push({ field: 'budget', message: 'Budget must be a positive number' });
  if (need('ticketStatus') && !TICKET_STATUSES.includes(body.ticketStatus)) errors.push({ field: 'ticketStatus', message: `Ticket status must be one of ${TICKET_STATUSES.join(', ')}` });
  if (body.notes !== undefined && (typeof body.notes !== 'string' || body.notes.length > 1000)) errors.push({ field: 'notes', message: 'Notes must be text (max 1000 chars)' });
  return errors;
}

module.exports = { validateRegister, validateExperience, validatePlan, CATEGORIES, MOODS, TICKET_STATUSES };
