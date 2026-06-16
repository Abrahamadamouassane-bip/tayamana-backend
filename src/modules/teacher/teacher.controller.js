const svc = require('./teacher.service');
const { ok, created } = require('../../utils/response');

const wrap = (fn) => async (req, res, next) => {
  try { await fn(req, res); } catch (e) { next(e); }
};

exports.getMyClasses     = wrap(async (req, res) => ok(res, await svc.getMyClasses(req.user.id)));
exports.getClassStudents = wrap(async (req, res) => ok(res, await svc.getClassStudents(req.params.classId, req.user.id)));
exports.getAttendance    = wrap(async (req, res) => ok(res, await svc.getAttendanceForClass(req.params.classId, req.params.date, req.user.id)));
exports.markAttendance   = wrap(async (req, res) => { await svc.markAttendance(req.body, req.user.id); ok(res, null, 'Présences enregistrées.'); });
exports.addGrade         = wrap(async (req, res) => created(res, { id: await svc.addGrade(req.body, req.user.id) }, 'Note ajoutée.'));
exports.getGradesByClass = wrap(async (req, res) => ok(res, await svc.getGradesByClass(req.params.classId, req.user.id)));
exports.deleteGrade      = wrap(async (req, res) => { await svc.deleteGrade(req.params.id, req.user.id); ok(res, null, 'Note supprimée.'); });
exports.publishHomework  = wrap(async (req, res) => created(res, { id: await svc.publishHomework(req.body, req.user.id) }, 'Devoir publié.'));
exports.getHomework      = wrap(async (req, res) => ok(res, await svc.getHomework(req.params.classId, req.user.id)));
exports.deleteHomework   = wrap(async (req, res) => { await svc.deleteHomework(req.params.id, req.user.id); ok(res, null, 'Devoir supprimé.'); });
