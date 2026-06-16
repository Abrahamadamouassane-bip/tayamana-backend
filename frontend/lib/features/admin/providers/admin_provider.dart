import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

// ── Students ──────────────────────────────────────────────
final studentsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudents());

// ── Classes ───────────────────────────────────────────────
final classesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getClasses());

// ── Teachers ──────────────────────────────────────────────
final teachersProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getTeachers());

// ── Parents ───────────────────────────────────────────────
final parentsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getParents());

// ── Payments ──────────────────────────────────────────────
final paymentsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getPayments());

// ── Notices ───────────────────────────────────────────────
final noticesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getNotices());

// ── School years ──────────────────────────────────────────
final schoolYearsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getSchoolYears());

// ── Settings ──────────────────────────────────────────────
final settingsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ApiClient.getSettings());
