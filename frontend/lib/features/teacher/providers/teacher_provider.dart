import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final myClassesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) => ApiClient.getMyClasses());

final classStudentsProvider = FutureProvider.autoDispose.family<List<dynamic>, String>(
  (ref, classId) => ApiClient.getClassStudents(classId),
);

final classGradesProvider = FutureProvider.autoDispose.family<List<dynamic>, String>(
  (ref, classId) => ApiClient.getGradesByClass(classId),
);

final classHomeworkProvider = FutureProvider.autoDispose.family<List<dynamic>, String>(
  (ref, classId) => ApiClient.getHomework(classId),
);
