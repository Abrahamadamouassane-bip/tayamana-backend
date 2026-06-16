const bcrypt   = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');
const db       = require('../../config/db');
const { sign, signRefresh, verifyRefresh } = require('../../utils/jwt');

class AppError extends Error {
  constructor(message, statusCode = 400) {
    super(message);
    this.statusCode = statusCode;
  }
}

async function validateCode(code) {
  const [[user]] = await db.query(
    'SELECT id, full_name, role, is_first_login FROM users WHERE unique_code = ? AND is_active = 1',
    [code.trim().toUpperCase()],
  );
  if (!user) throw new AppError('Code invalide ou déjà utilisé.', 404);
  return user;
}

async function createPassword(userId, code, password) {
  const [[user]] = await db.query(
    'SELECT id, is_first_login FROM users WHERE id = ? AND unique_code = ? AND is_active = 1',
    [userId, code.trim().toUpperCase()],
  );
  if (!user)           throw new AppError('Utilisateur introuvable.', 404);
  if (!user.is_first_login) throw new AppError('Mot de passe déjà configuré.', 409);

  const hash = await bcrypt.hash(password, 12);
  await db.query(
    'UPDATE users SET password_hash = ?, is_first_login = 0, unique_code = NULL WHERE id = ?',
    [hash, userId],
  );
}

async function login(phone, password, fcmToken) {
  const [[user]] = await db.query(
    'SELECT id, full_name, role, password_hash, is_first_login FROM users WHERE phone = ? AND is_active = 1',
    [phone],
  );
  if (!user) throw new AppError('Identifiants incorrects.', 401);
  if (user.is_first_login) throw new AppError('Veuillez d\'abord configurer votre mot de passe.', 403);

  const ok = await bcrypt.compare(password, user.password_hash);
  if (!ok) throw new AppError('Identifiants incorrects.', 401);

  const payload      = { id: user.id, role: user.role };
  const accessToken  = sign(payload);
  const refreshToken = signRefresh(payload);
  const tokenId      = uuidv4();

  const updates = ['refresh_token = ?', 'last_login = NOW()'];
  const params  = [tokenId + ':' + refreshToken];
  if (fcmToken) { updates.push('fcm_token = ?'); params.push(fcmToken); }
  params.push(user.id);

  await db.query(`UPDATE users SET ${updates.join(', ')} WHERE id = ?`, params);

  return {
    accessToken,
    refreshToken,
    user: { id: user.id, fullName: user.full_name, role: user.role },
  };
}

async function refreshTokens(token) {
  let payload;
  try { payload = verifyRefresh(token); } catch { throw new AppError('Refresh token invalide.', 401); }

  const [[user]] = await db.query(
    'SELECT id, role, refresh_token FROM users WHERE id = ? AND is_active = 1',
    [payload.id],
  );
  if (!user || !user.refresh_token?.endsWith(':' + token)) {
    throw new AppError('Refresh token révoqué.', 401);
  }

  const newPayload   = { id: user.id, role: user.role };
  const accessToken  = sign(newPayload);
  const refreshToken = signRefresh(newPayload);
  const tokenId      = uuidv4();

  await db.query('UPDATE users SET refresh_token = ? WHERE id = ?', [tokenId + ':' + refreshToken, user.id]);
  return { accessToken, refreshToken };
}

async function logout(userId) {
  await db.query('UPDATE users SET refresh_token = NULL, fcm_token = NULL WHERE id = ?', [userId]);
}

async function changePassword(userId, currentPassword, newPassword) {
  const [[user]] = await db.query('SELECT password_hash FROM users WHERE id = ?', [userId]);
  if (!user) throw new AppError('Utilisateur introuvable.', 404);

  const ok = await bcrypt.compare(currentPassword, user.password_hash);
  if (!ok) throw new AppError('Mot de passe actuel incorrect.', 401);

  const hash = await bcrypt.hash(newPassword, 12);
  await db.query('UPDATE users SET password_hash = ? WHERE id = ?', [hash, userId]);
}

module.exports = { validateCode, createPassword, login, refreshTokens, logout, changePassword, AppError };
