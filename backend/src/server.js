require('dotenv').config();
const path = require('path');
const os = require('os');
const { createApp } = require('./app');
const { JsonStore } = require('./db/store');

const PORT = Number(process.env.PORT) || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'encore-dev-secret-change-me';
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, '..', 'data', 'db.json');

const store = new JsonStore(DATA_FILE);
const app = createApp({ store, jwtSecret: JWT_SECRET });

app.listen(PORT, '0.0.0.0', () => {
  const lan = Object.values(os.networkInterfaces())
    .flat()
    .filter((i) => i && i.family === 'IPv4' && !i.internal)
    .map((i) => i.address);
  console.log(`Encore API running on port ${PORT}`);
  console.log(`  Local:            http://localhost:${PORT}/api/health`);
  console.log(`  Android emulator: http://10.0.2.2:${PORT}/api`);
  lan.forEach((ip) => console.log(`  Physical device:  http://${ip}:${PORT}/api`));
});
