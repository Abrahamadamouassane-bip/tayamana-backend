const svc = require('./parent.service');
const { ok } = require('../../utils/response');

const wrap = (fn) => async (req, res, next) => {
  try { await fn(req, res); } catch (e) { next(e); }
};

exports.getMyChildren    = wrap(async (req, res) => ok(res, await svc.getMyChildren(req.user.id)));
exports.getChildGrades   = wrap(async (req, res) => ok(res, await svc.getChildGrades(req.user.id, req.params.id)));
exports.getChildAbsences = wrap(async (req, res) => ok(res, await svc.getChildAbsences(req.user.id, req.params.id)));
exports.getChildHomework = wrap(async (req, res) => ok(res, await svc.getChildHomework(req.user.id, req.params.id)));
exports.getChildPayments = wrap(async (req, res) => ok(res, await svc.getChildPayments(req.user.id, req.params.id)));
exports.getChildSchedule = wrap(async (req, res) => ok(res, await svc.getChildSchedule(req.user.id, req.params.id)));
exports.getNotices       = wrap(async (req, res) => ok(res, await svc.getNotices(req.user.id)));
