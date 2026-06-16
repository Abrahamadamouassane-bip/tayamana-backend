const svc = require('./admin.service');
const { ok, created } = require('../../utils/response');

const wrap = (fn) => async (req, res, next) => {
  try { await fn(req, res); } catch (e) { next(e); }
};

// Settings
exports.getSettings    = wrap(async (req, res) => ok(res, await svc.getSettings()));
exports.updateSettings = wrap(async (req, res) => { await svc.updateSettings(req.body); ok(res, null, 'Paramètres mis à jour.'); });

// School years
exports.getSchoolYears  = wrap(async (req, res) => ok(res, await svc.getSchoolYears()));
exports.createSchoolYear = wrap(async (req, res) => created(res, { id: await svc.createSchoolYear(req.body) }, 'Année créée.'));
exports.promoteStudents  = wrap(async (req, res) => { await svc.promoteStudents(req.body); ok(res, null, 'Élèves promus.'); });

// Students
exports.getStudents    = wrap(async (req, res) => ok(res, await svc.getStudents()));
exports.getStudent     = wrap(async (req, res) => ok(res, await svc.getStudentById(req.params.id)));
exports.createStudent  = wrap(async (req, res) => created(res, { id: await svc.createStudent(req.body) }, 'Élève ajouté.'));
exports.updateStudent  = wrap(async (req, res) => { await svc.updateStudent(req.params.id, req.body); ok(res, null, 'Élève mis à jour.'); });
exports.deleteStudent  = wrap(async (req, res) => { await svc.deleteStudent(req.params.id); ok(res, null, 'Élève supprimé.'); });
exports.assignParent   = wrap(async (req, res) => { await svc.assignParent(req.params.id, req.body.parentId); ok(res, null, 'Parent assigné.'); });
exports.getStudentGrades   = wrap(async (req, res) => ok(res, await svc.getStudentGrades(req.params.id)));
exports.getStudentAbsences = wrap(async (req, res) => ok(res, await svc.getStudentAbsences(req.params.id)));
exports.getStudentPayments = wrap(async (req, res) => ok(res, await svc.getStudentPayments(req.params.id)));

// Classes
exports.getClasses    = wrap(async (req, res) => ok(res, await svc.getClasses()));
exports.createClass   = wrap(async (req, res) => created(res, { id: await svc.createClass(req.body) }, 'Classe créée.'));
exports.deleteClass   = wrap(async (req, res) => { await svc.deleteClass(req.params.id); ok(res, null, 'Classe supprimée.'); });

// Teachers
exports.getTeachers           = wrap(async (req, res) => ok(res, await svc.getTeachers()));
exports.createTeacher         = wrap(async (req, res) => created(res, await svc.createTeacher(req.body), 'Enseignant ajouté.'));
exports.updateTeacher         = wrap(async (req, res) => { await svc.updateTeacher(req.params.id, req.body); ok(res, null, 'Enseignant mis à jour.'); });
exports.deleteTeacher         = wrap(async (req, res) => { await svc.deleteTeacher(req.params.id); ok(res, null, 'Enseignant supprimé.'); });
exports.assignTeacherToClass  = wrap(async (req, res) => { await svc.assignTeacherToClass(req.body); ok(res, null, 'Enseignant assigné.'); });
exports.removeTeacherFromClass = wrap(async (req, res) => { await svc.removeTeacherFromClass(req.params.classId, req.params.teacherId); ok(res, null, 'Affectation supprimée.'); });

// Parents
exports.getParents         = wrap(async (req, res) => ok(res, await svc.getParents()));
exports.generateParentCode = wrap(async (req, res) => created(res, await svc.generateParentCode(req.body), 'Code généré.'));

// Payments
exports.getPayments    = wrap(async (req, res) => ok(res, await svc.getPayments()));
exports.recordPayment  = wrap(async (req, res) => created(res, { id: await svc.recordPayment(req.body, req.user.id) }, 'Paiement enregistré.'));
exports.deletePayment  = wrap(async (req, res) => { await svc.deletePayment(req.params.id); ok(res, null, 'Paiement supprimé.'); });

// Attendance (admin read + justify)
exports.getAttendance = wrap(async (req, res) => ok(res, await svc.getAttendanceByClass(req.params.classId, req.params.date)));
exports.justifyAbsence = wrap(async (req, res) => { await svc.justifyAbsence(req.body); ok(res, null, 'Absence justifiée.'); });

// Notices
exports.getNotices    = wrap(async (req, res) => ok(res, await svc.getNotices()));
exports.createNotice  = wrap(async (req, res) => created(res, { id: await svc.createNotice(req.body, req.user.id) }, 'Annonce publiée.'));
exports.updateNotice  = wrap(async (req, res) => { await svc.updateNotice(req.params.id, req.body); ok(res, null, 'Annonce mise à jour.'); });
exports.deleteNotice  = wrap(async (req, res) => { await svc.deleteNotice(req.params.id); ok(res, null, 'Annonce supprimée.'); });
exports.toggleNotice  = wrap(async (req, res) => { await svc.toggleNotice(req.params.id, req.body.isActive); ok(res, null, 'Statut mis à jour.'); });
