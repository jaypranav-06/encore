const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const { buildRoutes } = require('./routes');
const { notFound, errorHandler } = require('./middleware/errorHandler');

// App factory: lets tests create an app with an in-memory store.
function createApp({ store, jwtSecret, logging = true }) {
  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '100kb' }));
  if (logging) app.use(morgan('dev'));
  app.use('/api', buildRoutes({ store, jwtSecret }));
  app.use(notFound);
  app.use(errorHandler);
  return app;
}

module.exports = { createApp };
