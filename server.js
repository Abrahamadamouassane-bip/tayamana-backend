const app = require('./app');
const db  = require('./src/config/db');

const PORT = process.env.PORT || 3000;

(async () => {
  try {
    await db.query('SELECT 1');
    console.log('✅ Database connected');
    app.listen(PORT, () => console.log(`🚀 School App API running on port ${PORT}`));
  } catch (err) {
    console.error('❌ Database connection failed:', err.message);
    process.exit(1);
  }
})();
