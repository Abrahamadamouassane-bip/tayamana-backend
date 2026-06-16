class AppRoutes {
  AppRoutes._();

  static const splash          = '/';
  static const uniqueCode      = '/code';
  static const createPassword  = '/create-password';
  static const login           = '/login';

  static const adminDashboard  = '/admin';
  static const adminStudents   = '/admin/students';
  static const adminClasses    = '/admin/classes';
  static const adminTeachers   = '/admin/teachers';
  static const adminParents    = '/admin/parents';
  static const adminPayments   = '/admin/payments';
  static const adminAbsences   = '/admin/absences';
  static const adminNotices    = '/admin/notices';
  static const adminSchoolYears = '/admin/school-years';
  static const adminSettings   = '/admin/settings';

  static const teacherDashboard = '/teacher';
  static const teacherAttendance = '/teacher/attendance';
  static const teacherGrades    = '/teacher/grades';
  static const teacherHomework  = '/teacher/homework';

  static const parentDashboard  = '/parent';
  static const parentChild      = '/parent/child/:id';

  static const studentDashboard = '/student';
}
