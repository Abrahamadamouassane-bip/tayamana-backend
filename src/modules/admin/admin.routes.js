const router = require('express').Router();
const ctrl   = require('./admin.controller');
const { authenticate, authorize } = require('../../middlewares/auth');

router.use(authenticate, authorize('admin'));

// Settings
router.get   ('/settings',      ctrl.getSettings);
router.put   ('/settings',      ctrl.updateSettings);

// School years
router.get   ('/school-years',          ctrl.getSchoolYears);
router.post  ('/school-years',          ctrl.createSchoolYear);
router.post  ('/school-years/promote',  ctrl.promoteStudents);

// Students
router.get   ('/students',                      ctrl.getStudents);
router.post  ('/students',                      ctrl.createStudent);
router.get   ('/students/:id',                  ctrl.getStudent);
router.put   ('/students/:id',                  ctrl.updateStudent);
router.delete('/students/:id',                  ctrl.deleteStudent);
router.patch ('/students/:id/assign-parent',    ctrl.assignParent);
router.get   ('/students/:id/grades',           ctrl.getStudentGrades);
router.get   ('/students/:id/absences',         ctrl.getStudentAbsences);
router.get   ('/students/:id/payments',         ctrl.getStudentPayments);

// Classes
router.get   ('/classes',       ctrl.getClasses);
router.post  ('/classes',       ctrl.createClass);
router.delete('/classes/:id',   ctrl.deleteClass);

// Teachers
router.get   ('/teachers',                                    ctrl.getTeachers);
router.post  ('/teachers',                                    ctrl.createTeacher);
router.put   ('/teachers/:id',                                ctrl.updateTeacher);
router.delete('/teachers/:id',                                ctrl.deleteTeacher);
router.post  ('/teacher-assignments',                         ctrl.assignTeacherToClass);
router.delete('/teacher-assignments/:classId/:teacherId',     ctrl.removeTeacherFromClass);

// Parents
router.get   ('/parents',           ctrl.getParents);
router.post  ('/generate-code',     ctrl.generateParentCode);

// Payments
router.get   ('/payments',      ctrl.getPayments);
router.post  ('/payments',      ctrl.recordPayment);
router.delete('/payments/:id',  ctrl.deletePayment);

// Attendance (admin read + justify)
router.get   ('/attendance/:classId/:date',   ctrl.getAttendance);
router.patch ('/attendance/justify',           ctrl.justifyAbsence);

// Notices
router.get   ('/notices',              ctrl.getNotices);
router.post  ('/notices',              ctrl.createNotice);
router.put   ('/notices/:id',          ctrl.updateNotice);
router.delete('/notices/:id',          ctrl.deleteNotice);
router.patch ('/notices/:id/toggle',   ctrl.toggleNotice);

module.exports = router;
