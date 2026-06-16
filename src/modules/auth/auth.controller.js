const { body } = require('express-validator');
const svc      = require('./auth.service');
const { ok, created, fail } = require('../../utils/response');

const passwordRules = body('password')
  .isLength({ min: 8 }).withMessage('Mot de passe trop court (8 caractères min).')
  .matches(/[A-Z]/).withMessage('Le mot de passe doit contenir une majuscule.')
  .matches(/[0-9]/).withMessage('Le mot de passe doit contenir un chiffre.');

exports.validators = {
  validateCode:    [body('code').notEmpty().withMessage('Code requis.')],
  createPassword:  [
    body('userId').notEmpty(),
    body('code').notEmpty(),
    passwordRules,
  ],
  login: [
    body('phone').notEmpty().withMessage('Téléphone requis.'),
    body('password').notEmpty().withMessage('Mot de passe requis.'),
  ],
  changePassword: [
    body('currentPassword').notEmpty(),
    body('newPassword')
      .isLength({ min: 8 }).withMessage('Nouveau mot de passe trop court.')
      .matches(/[A-Z]/).withMessage('Le nouveau mot de passe doit contenir une majuscule.')
      .matches(/[0-9]/).withMessage('Le nouveau mot de passe doit contenir un chiffre.'),
  ],
};

exports.validateCode = async (req, res, next) => {
  try {
    const user = await svc.validateCode(req.body.code);
    ok(res, user, 'Code valide.');
  } catch (e) { next(e); }
};

exports.createPassword = async (req, res, next) => {
  try {
    const { userId, code, password } = req.body;
    await svc.createPassword(userId, code, password);
    created(res, null, 'Mot de passe créé.');
  } catch (e) { next(e); }
};

exports.login = async (req, res, next) => {
  try {
    const { phone, password, fcmToken } = req.body;
    const data = await svc.login(phone, password, fcmToken);
    ok(res, data, 'Connexion réussie.');
  } catch (e) { next(e); }
};

exports.refresh = async (req, res, next) => {
  try {
    const token = req.body.refreshToken;
    if (!token) return fail(res, 'Refresh token requis.', 400);
    const tokens = await svc.refreshTokens(token);
    ok(res, tokens);
  } catch (e) { next(e); }
};

exports.logout = async (req, res, next) => {
  try {
    await svc.logout(req.user.id);
    ok(res, null, 'Déconnecté.');
  } catch (e) { next(e); }
};

exports.changePassword = async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body;
    await svc.changePassword(req.user.id, currentPassword, newPassword);
    ok(res, null, 'Mot de passe modifié.');
  } catch (e) { next(e); }
};
