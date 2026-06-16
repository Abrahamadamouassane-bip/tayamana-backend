const router     = require('express').Router();
const ctrl       = require('./auth.controller');
const validate   = require('../../middlewares/validate');
const { authenticate } = require('../../middlewares/auth');

router.post('/validate-code',    ctrl.validators.validateCode,   validate, ctrl.validateCode);
router.post('/create-password',  ctrl.validators.createPassword, validate, ctrl.createPassword);
router.post('/login',            ctrl.validators.login,          validate, ctrl.login);
router.post('/refresh',          ctrl.refresh);
router.post('/logout',           authenticate, ctrl.logout);
router.post('/change-password',  authenticate, ctrl.validators.changePassword, validate, ctrl.changePassword);

module.exports = router;
