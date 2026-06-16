import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final myChildrenProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getMyChildren());
final parentNoticesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getParentNotices());

final childGradesProvider   = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, id) => ApiClient.getChildGrades(id));
final childAbsencesProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, id) => ApiClient.getChildAbsences(id));
final childHomeworkProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, id) => ApiClient.getChildHomework(id));
final childPaymentsProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, id) => ApiClient.getChildPayments(id));
final childScheduleProvider = FutureProvider.autoDispose.family<List<dynamic>, String>((ref, id) => ApiClient.getChildSchedule(id));
