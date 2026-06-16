import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/constants/app_routes.dart';
import 'core/session/session_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/unique_code_screen.dart';
import 'features/auth/screens/create_password_screen.dart';
import 'features/admin/screens/admin_dashboard.dart';
import 'features/admin/screens/students/students_screen.dart';
import 'features/admin/screens/classes/classes_screen.dart';
import 'features/admin/screens/teachers/teachers_screen.dart';
import 'features/admin/screens/parents/parents_screen.dart';
import 'features/admin/screens/payments/payments_screen.dart';
import 'features/admin/screens/absences/absences_screen.dart';
import 'features/admin/screens/notices/notices_screen.dart';
import 'features/admin/screens/school_years/school_years_screen.dart';
import 'features/admin/screens/settings/settings_screen.dart';
import 'features/teacher/screens/teacher_dashboard.dart';
import 'features/teacher/screens/attendance/attendance_screen.dart';
import 'features/teacher/screens/grades/grades_screen.dart';
import 'features/teacher/screens/homework/homework_screen.dart';
import 'features/parent/screens/parent_dashboard.dart';
import 'features/parent/screens/child_detail_screen.dart';
import 'features/student/screens/student_dashboard.dart';

class SchoolApp extends ConsumerWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title:          'School App',
      theme:          AppTheme.light,
      debugShowCheckedModeBanner: false,
      routerConfig:   _router,
    );
  }
}

final _router = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) {
    final loggedIn = SessionService.isLoggedIn;
    final isAuth   = state.matchedLocation.startsWith('/login') ||
                     state.matchedLocation.startsWith('/code') ||
                     state.matchedLocation.startsWith('/create-password');

    if (!loggedIn && !isAuth) return AppRoutes.login;
    if (loggedIn && isAuth)   return _homeForRole(SessionService.role);
    return null;
  },
  routes: [
    GoRoute(path: AppRoutes.splash, redirect: (_, __) => SessionService.isLoggedIn ? _homeForRole(SessionService.role) : AppRoutes.login),
    GoRoute(path: AppRoutes.login,          builder: (_, __) => const LoginScreen()),
    GoRoute(path: AppRoutes.uniqueCode,     builder: (_, __) => const UniqueCodeScreen()),
    GoRoute(path: AppRoutes.createPassword, builder: (_, s) => CreatePasswordScreen(extra: s.extra as Map<String, String>)),

    // Admin
    GoRoute(path: AppRoutes.adminDashboard,   builder: (_, __) => const AdminDashboard()),
    GoRoute(path: AppRoutes.adminStudents,    builder: (_, __) => const StudentsScreen()),
    GoRoute(path: AppRoutes.adminClasses,     builder: (_, __) => const ClassesScreen()),
    GoRoute(path: AppRoutes.adminTeachers,    builder: (_, __) => const TeachersScreen()),
    GoRoute(path: AppRoutes.adminParents,     builder: (_, __) => const ParentsScreen()),
    GoRoute(path: AppRoutes.adminPayments,    builder: (_, __) => const PaymentsScreen()),
    GoRoute(path: AppRoutes.adminAbsences,    builder: (_, __) => const AbsencesScreen()),
    GoRoute(path: AppRoutes.adminNotices,     builder: (_, __) => const NoticesScreen()),
    GoRoute(path: AppRoutes.adminSchoolYears, builder: (_, __) => const SchoolYearsScreen()),
    GoRoute(path: AppRoutes.adminSettings,    builder: (_, __) => const SettingsScreen()),

    // Teacher
    GoRoute(path: AppRoutes.teacherDashboard,  builder: (_, __) => const TeacherDashboard()),
    GoRoute(path: AppRoutes.teacherAttendance, builder: (_, s)  => AttendanceScreen(classData: s.extra as Map<String, dynamic>)),
    GoRoute(path: AppRoutes.teacherGrades,     builder: (_, s)  => GradesScreen(classData: s.extra as Map<String, dynamic>)),
    GoRoute(path: AppRoutes.teacherHomework,   builder: (_, s)  => HomeworkScreen(classData: s.extra as Map<String, dynamic>)),

    // Parent
    GoRoute(path: AppRoutes.parentDashboard, builder: (_, __) => const ParentDashboard()),
    GoRoute(path: '/parent/child/:id',       builder: (_, s)  => ChildDetailScreen(childId: s.pathParameters['id']!, childName: s.extra as String? ?? '')),

    // Student
    GoRoute(path: AppRoutes.studentDashboard, builder: (_, __) => const StudentDashboard()),
  ],
);

String _homeForRole(String? role) => switch (role) {
  'admin'   => AppRoutes.adminDashboard,
  'teacher' => AppRoutes.teacherDashboard,
  'parent'  => AppRoutes.parentDashboard,
  'student' => AppRoutes.studentDashboard,
  _         => AppRoutes.login,
};
