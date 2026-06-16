import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../session/session_service.dart';

class ApiException implements Exception {
  final String message;
  final int?   statusCode;
  const ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  // Change this to your deployed backend URL
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://tayamana-backend-production.up.railway.app/api',
  );
  static const _timeout = Duration(seconds: 20);

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept':       'application/json',
  };

  static Map<String, String> get _authHeaders => {
    ..._headers,
    if (SessionService.token != null)
      'Authorization': 'Bearer ${SessionService.token}',
  };

  // ── HTTP verbs ────────────────────────────────────────────

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool auth = false}) =>
      _request('POST', path, body: body, auth: auth);

  static Future<Map<String, dynamic>> get(String path) =>
      _request('GET', path, auth: true);

  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body: body, auth: true);

  static Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      _request('PATCH', path, body: body, auth: true);

  static Future<Map<String, dynamic>> delete(String path) =>
      _request('DELETE', path, auth: true);

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    final uri     = Uri.parse('$baseUrl$path');
    final headers = auth ? _authHeaders : _headers;
    final encoded = body != null ? jsonEncode(body) : null;

    try {
      final http.Response res;
      switch (method) {
        case 'POST':   res = await http.post(uri,   headers: headers, body: encoded).timeout(_timeout);
        case 'GET':    res = await http.get(uri,    headers: headers).timeout(_timeout);
        case 'PUT':    res = await http.put(uri,    headers: headers, body: encoded).timeout(_timeout);
        case 'PATCH':  res = await http.patch(uri,  headers: headers, body: encoded).timeout(_timeout);
        case 'DELETE': res = await http.delete(uri, headers: headers).timeout(_timeout);
        default: throw ApiException('Méthode HTTP inconnue.');
      }
      return _handle(res);
    } on SocketException {
      throw const ApiException('Impossible de joindre le serveur. Vérifiez votre connexion.');
    } on TimeoutException {
      throw const ApiException('Le serveur ne répond pas. Réessayez.');
    }
  }

  static Map<String, dynamic> _handle(http.Response res) {
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode == 401) {
      SessionService.clear();
      throw const ApiException('Session expirée. Veuillez vous reconnecter.', 401);
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    throw ApiException(
      body['message'] as String? ?? 'Erreur ${res.statusCode}',
      res.statusCode,
    );
  }

  // ── Auth ──────────────────────────────────────────────────
  static Future<Map<String, dynamic>> validateCode(String code) =>
      post('/auth/validate-code', {'code': code});

  static Future<void> createPassword({required String userId, required String code, required String password}) =>
      post('/auth/create-password', {'userId': userId, 'code': code, 'password': password});

  static Future<Map<String, dynamic>> login({required String phone, required String password, String? fcmToken}) =>
      post('/auth/login', {'phone': phone, 'password': password, if (fcmToken != null) 'fcmToken': fcmToken});

  static Future<void> logout() async {
    try { await post('/auth/logout', {}, auth: true); } catch (_) {}
    await SessionService.clear();
  }

  static Future<void> changePassword({required String current, required String newPass}) =>
      post('/auth/change-password', {'currentPassword': current, 'newPassword': newPass}, auth: true);

  // ── Admin — Students ──────────────────────────────────────
  static Future<List<dynamic>> getStudents() async => (await get('/admin/students'))['data'] as List;
  static Future<Map<String, dynamic>> getStudent(String id) async => (await get('/admin/students/$id'))['data'] as Map<String, dynamic>;
  static Future<void> createStudent(Map<String, dynamic> d) => post('/admin/students', d, auth: true);
  static Future<void> updateStudent(String id, Map<String, dynamic> d) => put('/admin/students/$id', d);
  static Future<void> deleteStudent(String id) => delete('/admin/students/$id');
  static Future<void> assignParent(String studentId, String parentId) =>
      patch('/admin/students/$studentId/assign-parent', {'parentId': parentId});
  static Future<List<dynamic>> getStudentGrades(String id) async => (await get('/admin/students/$id/grades'))['data'] as List;
  static Future<List<dynamic>> getStudentAbsences(String id) async => (await get('/admin/students/$id/absences'))['data'] as List;
  static Future<List<dynamic>> getStudentPayments(String id) async => (await get('/admin/students/$id/payments'))['data'] as List;

  // ── Admin — Classes ───────────────────────────────────────
  static Future<List<dynamic>> getClasses() async => (await get('/admin/classes'))['data'] as List;
  static Future<void> createClass(Map<String, dynamic> d) => post('/admin/classes', d, auth: true);
  static Future<void> deleteClass(String id) => delete('/admin/classes/$id');

  // ── Admin — Teachers ──────────────────────────────────────
  static Future<List<dynamic>> getTeachers() async => (await get('/admin/teachers'))['data'] as List;
  static Future<Map<String, dynamic>> createTeacher(Map<String, dynamic> d) async => (await post('/admin/teachers', d, auth: true))['data'] as Map<String, dynamic>;
  static Future<void> updateTeacher(String id, Map<String, dynamic> d) => put('/admin/teachers/$id', d);
  static Future<void> deleteTeacher(String id) => delete('/admin/teachers/$id');
  static Future<void> assignTeacherToClass(Map<String, dynamic> d) => post('/admin/teacher-assignments', d, auth: true);
  static Future<void> removeTeacherFromClass(String classId, String teacherId) =>
      delete('/admin/teacher-assignments/$classId/$teacherId');

  // ── Admin — Parents ───────────────────────────────────────
  static Future<List<dynamic>> getParents() async => (await get('/admin/parents'))['data'] as List;
  static Future<Map<String, dynamic>> generateParentCode(Map<String, dynamic> d) async =>
      (await post('/admin/generate-code', d, auth: true))['data'] as Map<String, dynamic>;

  // ── Admin — Payments ──────────────────────────────────────
  static Future<List<dynamic>> getPayments() async => (await get('/admin/payments'))['data'] as List;
  static Future<void> recordPayment(Map<String, dynamic> d) => post('/admin/payments', d, auth: true);
  static Future<void> deletePayment(String id) => delete('/admin/payments/$id');

  // ── Admin — Attendance ────────────────────────────────────
  static Future<List<dynamic>> getAttendance(String classId, String date) async =>
      (await get('/admin/attendance/$classId/$date'))['data'] as List;
  static Future<void> justifyAbsence(Map<String, dynamic> d) => patch('/admin/attendance/justify', d);

  // ── Admin — Notices ───────────────────────────────────────
  static Future<List<dynamic>> getNotices() async => (await get('/admin/notices'))['data'] as List;
  static Future<void> createNotice(Map<String, dynamic> d) => post('/admin/notices', d, auth: true);
  static Future<void> updateNotice(String id, Map<String, dynamic> d) => put('/admin/notices/$id', d);
  static Future<void> deleteNotice(String id) => delete('/admin/notices/$id');
  static Future<void> toggleNotice(String id, bool active) =>
      patch('/admin/notices/$id/toggle', {'isActive': active});

  // ── Admin — School years ──────────────────────────────────
  static Future<List<dynamic>> getSchoolYears() async => (await get('/admin/school-years'))['data'] as List;
  static Future<void> createSchoolYear(Map<String, dynamic> d) => post('/admin/school-years', d, auth: true);
  static Future<void> promoteStudents(Map<String, dynamic> d) => post('/admin/school-years/promote', d, auth: true);

  // ── Admin — Settings ──────────────────────────────────────
  static Future<Map<String, dynamic>> getSettings() async => (await get('/admin/settings'))['data'] as Map<String, dynamic>;
  static Future<void> updateSettings(Map<String, dynamic> d) => put('/admin/settings', d);

  // ── Teacher ───────────────────────────────────────────────
  static Future<List<dynamic>> getMyClasses() async => (await get('/teacher/my-classes'))['data'] as List;
  static Future<List<dynamic>> getClassStudents(String classId) async => (await get('/teacher/classes/$classId/students'))['data'] as List;
  static Future<List<dynamic>> getAttendanceTeacher(String classId, String date) async =>
      (await get('/teacher/attendance/$classId/$date'))['data'] as List;
  static Future<void> markAttendance(Map<String, dynamic> d) => post('/teacher/attendance', d, auth: true);
  static Future<void> addGrade(Map<String, dynamic> d) => post('/teacher/grades', d, auth: true);
  static Future<List<dynamic>> getGradesByClass(String classId) async => (await get('/teacher/grades/$classId'))['data'] as List;
  static Future<void> deleteGrade(String id) => delete('/teacher/grades/$id');
  static Future<void> publishHomework(Map<String, dynamic> d) => post('/teacher/homework', d, auth: true);
  static Future<List<dynamic>> getHomework(String classId) async => (await get('/teacher/homework/$classId'))['data'] as List;
  static Future<void> deleteHomework(String id) => delete('/teacher/homework/$id');

  // ── Parent ────────────────────────────────────────────────
  static Future<List<dynamic>> getMyChildren() async => (await get('/parent/my-children'))['data'] as List;
  static Future<List<dynamic>> getChildGrades(String id) async => (await get('/parent/children/$id/grades'))['data'] as List;
  static Future<List<dynamic>> getChildAbsences(String id) async => (await get('/parent/children/$id/absences'))['data'] as List;
  static Future<List<dynamic>> getChildHomework(String id) async => (await get('/parent/children/$id/homework'))['data'] as List;
  static Future<List<dynamic>> getChildPayments(String id) async => (await get('/parent/children/$id/payments'))['data'] as List;
  static Future<List<dynamic>> getChildSchedule(String id) async => (await get('/parent/children/$id/schedule'))['data'] as List;
  static Future<List<dynamic>> getParentNotices() async => (await get('/parent/notices'))['data'] as List;

  // ── Student ───────────────────────────────────────────────
  static Future<List<dynamic>> getStudentGrades() async => (await get('/student/grades'))['data'] as List;
  static Future<List<dynamic>> getStudentHomework() async => (await get('/student/homework'))['data'] as List;
  static Future<List<dynamic>> getStudentSchedule() async => (await get('/student/schedule'))['data'] as List;
  static Future<List<dynamic>> getStudentAbsences() async => (await get('/student/absences'))['data'] as List;
  static Future<List<dynamic>> getStudentNotices() async => (await get('/student/notices'))['data'] as List;
}
