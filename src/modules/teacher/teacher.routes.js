const router = require('express').Router();
const ctrl   = require('./teacher.controller');
const { authenticate, authorize } = require('../../middlewares/auth');

router.use(authenticate, authorize('teacher'));

router.get   ('/my-classes',                      ctrl.getMyClasses);
router.get   ('/classes/:classId/students',       ctrl.getClassStudents);
router.get   ('/attendance/:classId/:date',       ctrl.getAttendance);
router.post  ('/attendance',                      ctrl.markAttendance);
router.post  ('/grades',                          ctrl.addGrade);
router.get   ('/grades/:classId',                 ctrl.getGradesByClass);
router.delete('/grades/:id',                      ctrl.deleteGrade);
router.post  ('/homework',                        ctrl.publishHomework);
router.get   ('/homework/:classId',               ctrl.getHomework);
router.delete('/homework/:id',                    ctrl.deleteHomework);

module.exports = router;
