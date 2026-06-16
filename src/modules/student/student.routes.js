const router = require('express').Router();
const ctrl   = require('./student.controller');
const { authenticate, authorize } = require('../../middlewares/auth');

router.use(authenticate, authorize('student'));

router.get('/grades',   ctrl.getGrades);
router.get('/homework', ctrl.getHomework);
router.get('/schedule', ctrl.getSchedule);
router.get('/absences', ctrl.getAbsences);
router.get('/notices',  ctrl.getNotices);

module.exports = router;
