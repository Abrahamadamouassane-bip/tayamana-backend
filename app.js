require('dotenv').config();

const express     = require('express');
const helmet      = require('helmet');
const cors        = require('cors');
const rateLimit   = require('express-rate-limit');
const errorHandler = require('./src/middlewares/error');

const app = express();

// ── Security ──────────────────────────────────────────────
app.use(helmet());
app.use(cors({ origin: process.env.ALLOWED_ORIGINS?.split(',') || '*' }));
app.use(express.json({ limit: '2mb' }));
app.set('trust proxy', 1);

// ── Rate limiting ─────────────────────────────────────────
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max:      200,
  standardHeaders: true,
  legacyHeaders:   false,
});
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max:      20,
  message:  { success: false, message: 'Trop de tentatives. Réessayez dans 15 minutes.' },
});
app.use(limiter);

// ── Health ────────────────────────────────────────────────
app.get('/health', (req, res) => res.json({ status: 'ok', ts: new Date().toISOString() }));

// ── Routes ────────────────────────────────────────────────
app.use('/api/auth',    authLimiter, require('./src/modules/auth/auth.routes'));
app.use('/api/admin',   require('./src/modules/admin/admin.routes'));
app.use('/api/teacher', require('./src/modules/teacher/teacher.routes'));
app.use('/api/parent',  require('./src/modules/parent/parent.routes'));
app.use('/api/student', require('./src/modules/student/student.routes'));

// ── 404 ───────────────────────────────────────────────────
app.use((req, res) => res.status(404).json({ success: false, message: 'Route introuvable.' }));

// ── Error handler ─────────────────────────────────────────
app.use(errorHandler);

module.exports = app;
