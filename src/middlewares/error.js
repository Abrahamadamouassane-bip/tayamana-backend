// Central error handler — must be last middleware in app.js
// eslint-disable-next-line no-unused-vars
module.exports = (err, req, res, next) => {
  console.error(`[${new Date().toISOString()}] ${err.stack || err.message}`);

  const status  = err.statusCode || err.status || 500;
  const message = status < 500 ? err.message : 'Une erreur interne est survenue.';

  res.status(status).json({ success: false, message });
};
