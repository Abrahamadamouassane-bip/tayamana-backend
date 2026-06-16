import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final studentGradesProvider   = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudentGrades());
final studentHomeworkProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudentHomework());
final studentScheduleProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudentSchedule());
final studentAbsencesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudentAbsences());
final studentNoticesProvider  = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getStudentNotices());
