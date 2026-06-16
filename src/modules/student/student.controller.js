const svc = require('./student.service');
const { ok } = require('../../utils/response');

const wrap = (fn) => async (req, res, next) => {
  try { await fn(req, res); } catch (e) { next(e); }
};

exports.getGrades   = wrap(async (req, res) => ok(res, await svc.getGrades(req.user.id)));
exports.getHomework = wrap(async (req, res) => ok(res, await svc.getHomework(req.user.id)));
exports.getSchedule = wrap(async (req, res) => ok(res, await svc.getSchedule(req.user.id)));
exports.getAbsences = wrap(async (req, res) => ok(res, await svc.getAbsences(req.user.id)));
exports.getNotices  = wrap(async (req, res) => ok(res, await svc.getNotices()));
