// Lightweight persistent document store backed by a JSON file.
// Each "collection" is an array of plain objects. Writes are atomic
// (write to temp file, then rename) so a crash never corrupts the data file.
const fs = require('fs');
const path = require('path');

class JsonStore {
  constructor(filePath) {
    this.filePath = filePath;
    this.data = { users: [], experiences: [], plans: [] };
    this._load();
  }

  _load() {
    if (!this.filePath) return; // in-memory mode (used by tests)
    try {
      if (fs.existsSync(this.filePath)) {
        const raw = fs.readFileSync(this.filePath, 'utf8');
        this.data = { ...this.data, ...JSON.parse(raw) };
      } else {
        fs.mkdirSync(path.dirname(this.filePath), { recursive: true });
        this._save();
      }
    } catch (err) {
      console.error('[store] Could not read data file, starting empty:', err.message);
    }
  }

  _save() {
    if (!this.filePath) return;
    const tmp = `${this.filePath}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(this.data, null, 2));
    fs.renameSync(tmp, this.filePath);
  }

  all(collection, predicate = () => true) {
    return this.data[collection].filter(predicate);
  }

  find(collection, predicate) {
    return this.data[collection].find(predicate);
  }

  insert(collection, doc) {
    this.data[collection].push(doc);
    this._save();
    return doc;
  }

  update(collection, id, changes) {
    const idx = this.data[collection].findIndex((d) => d.id === id);
    if (idx === -1) return null;
    this.data[collection][idx] = { ...this.data[collection][idx], ...changes };
    this._save();
    return this.data[collection][idx];
  }

  remove(collection, id) {
    const before = this.data[collection].length;
    this.data[collection] = this.data[collection].filter((d) => d.id !== id);
    const removed = this.data[collection].length !== before;
    if (removed) this._save();
    return removed;
  }
}

module.exports = { JsonStore };
