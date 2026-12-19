import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements SecureValueStore {
  final Map<String, String> values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async { values[key] = value; }
  @override
  Future<void> delete(String key) async { values.remove(key); }
}

void main() {
  group('Employee management attendance and wage API', () {
    late HttpServer server;
    late ErpApiClient api;
    late _MemoryStore store;
    Map<String, dynamic>? lastBody;
    String? lastMethod;
    String? lastPath;

    const attendanceJson = <String, dynamic>{
      'id': 'attendance-1',
      'employeeId': 'employee-1',
      'employeeCode': 'EMP-0001',
      'employeeName': 'Test Employee',
      'attendanceDate': '2026-12-18',
      'status': 'PRESENT',
      'note': 'Shift complete',
      'recordedBy': 'admin',
      'updatedBy': 'admin',
    };

    setUp(() async {
      lastBody = null;
      lastMethod = null;
      lastPath = null;
      store = _MemoryStore();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final response = request.response;
        response.headers.contentType = ContentType.json;
        final rawBody = await utf8.decoder.bind(request).join();
        if (rawBody.isNotEmpty) lastBody = Map<String, dynamic>.from(jsonDecode(rawBody) as Map);
        lastMethod = request.method;
        lastPath = request.uri.toString();

        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          response.cookies.add(Cookie('XSRF-TOKEN', 'csrf-cookie')..path = '/');
          response.write(jsonEncode(<String, Object?>{'token': 'csrf-token'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          response.cookies.add(Cookie('JSESSIONID', 'session-cookie')..path = '/');
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'account-1',
            'employeeId': 'employee-1',
            'username': 'admin',
            'role': 'ADMIN',
            'permissions': <String>['employee:read', 'attendance:read', 'attendance:write', 'wage:preview'],
            'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/attendance') {
          response.write(jsonEncode(<Object?>[attendanceJson]));
        } else if (request.method == 'GET' && request.uri.path == '/api/attendance/me') {
          response.write(jsonEncode(<Object?>[attendanceJson]));
        } else if (request.method == 'POST' && request.uri.path == '/api/attendance') {
          response.write(jsonEncode(attendanceJson));
        } else if (request.method == 'PUT' && request.uri.path == '/api/attendance/attendance-1') {
          response.write(jsonEncode(<String, Object?>{...attendanceJson, 'status': lastBody?['status'], 'note': lastBody?['note']}));
        } else if (request.method == 'GET' && request.uri.path == '/api/wages/preview') {
          response.write(jsonEncode(<String, Object?>{
            'month': '2026-12',
            'presentDays': 20,
            'paidLeaveDays': 1,
            'halfDays': 2,
            'absentDays': 1,
            'totalAmount': 15225.00,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/admin/dashboard/summary') {
          response.write(jsonEncode(<String, Object?>{
            'asOfDate': '2026-12-19',
            'currentMonth': '2026-12',
            'activeEmployees': 42,
            'archivedEmployees': 3,
            'enabledAccounts': 38,
            'attendanceToday': <String, int>{
              'PRESENT': 30,
              'ABSENT': 4,
              'PAID_LEAVE': 2,
              'HALF_DAY': 1,
            },
          }));
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });

      api = ErpApiClient(secureStore: store);
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.setBaseUrl('http://127.0.0.1:${server.port}');
      await api.login(username: 'admin', password: 'a-not-real-password');
    });

    tearDown(() async {
      api.close();
      await server.close(force: true);
    });

    test('lists month attendance and employee self-history', () async {
      final month = DateTime(2026, 12);
      final register = await api.listAttendance(month);
      final own = await api.myAttendance(month);

      expect(register.single.employeeCode, 'EMP-0001');
      expect(register.single.status, AttendanceStatus.present);
      expect(own.single.note, 'Shift complete');
      expect(lastPath, '/api/attendance/me?month=2026-12');
    });

    test('records and corrects attendance using server enum values and CSRF', () async {
      final created = await api.recordAttendance(
        employeeId: 'employee-1',
        attendanceDate: DateTime(2026, 12, 18),
        status: AttendanceStatus.halfDay,
        note: 'Left after half shift',
      );
      expect(created.id, 'attendance-1');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/attendance');
      expect(lastBody?['attendanceDate'], '2026-12-18');
      expect(lastBody?['status'], 'HALF_DAY');
      expect(lastBody?['note'], 'Left after half shift');

      final corrected = await api.correctAttendance(
        recordId: 'attendance-1',
        status: AttendanceStatus.paidLeave,
        note: 'Approved leave',
      );
      expect(corrected.status, AttendanceStatus.paidLeave);
      expect(lastMethod, 'PUT');
      expect(lastPath, '/api/attendance/attendance-1');
      expect(lastBody?['status'], 'PAID_LEAVE');
    });

    test('parses wage preview and Admin summary', () async {
      final wage = await api.getWagePreview(employeeId: 'employee-1', month: DateTime(2026, 12));
      expect(wage.month, DateTime(2026, 12, 1));
      expect(wage.presentDays, 20);
      expect(wage.halfDays, 2);
      expect(wage.totalAmount, 15225);

      final summary = await api.getAdminDashboardSummary();
      expect(summary.activeEmployees, 42);
      expect(summary.attendanceToday[AttendanceStatus.present], 30);
      expect(summary.attendanceToday[AttendanceStatus.halfDay], 1);
      expect(lastPath, '/api/admin/dashboard/summary');
    });
  });
}
