import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemorySecureValueStore implements SecureValueStore {
  final Map<String, String> values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async { values[key] = value; }
  @override
  Future<void> delete(String key) async { values.remove(key); }
}

void main() {
  test('completes a Production Job Card through the Quality-gated endpoint', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final storage = _MemorySecureValueStore();
    final api = ErpApiClient(secureStore: storage);
    String? completionPath;
    String? completionMethod;
    String? csrfHeader;
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
        response.cookies.add(Cookie('XSRF-TOKEN', 'csrf-cookie-value')..path = '/');
        response.write(jsonEncode(<String, Object?>{'token': 'csrf-header-value'}));
      } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
        response.cookies.add(Cookie('JSESSIONID', 'session-test-value')..path = '/');
        response.write(jsonEncode(<String, Object?>{
          'accountId': 'account-1', 'employeeId': 'employee-1', 'username': 'production.manager',
          'role': 'ADMIN', 'permissions': <String>['production:job-cards:manage'],
          'passwordChangeRequired': false,
        }));
      } else if (request.method == 'POST' && request.uri.path == '/api/production/job-cards/job-1/complete') {
        completionPath = request.uri.path;
        completionMethod = request.method;
        csrfHeader = request.headers.value('X-XSRF-TOKEN');
        response.write(jsonEncode(<String, Object?>{
          'id': 'job-1', 'jobCardNumber': 'JC-1', 'salesOrderId': null,
          'salesOrderReference': 'SO-1', 'salesBoxSpecificationVersionId': null,
          'specificationVersion': 'SPEC-1', 'salesOrderRevisionAtCreation': 1,
          'salesOrderReviewedRevision': 1, 'salesOrderRevisionPending': null,
          'salesOrderReviewRequired': false, 'salesOrderReviewedAt': null,
          'salesOrderReviewedBy': null, 'salesOrderReviewNote': null,
          'plannedQuantity': 100, 'plannedQuantityUnit': 'BOX', 'quantityUnit': 'SHEETS', 'materialReady': true,
          'status': 'COMPLETED',
        }));
      } else {
        response.statusCode = HttpStatus.notFound;
        response.write('{}');
      }
      await response.close();
    });

    try {
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.setBaseUrl('http://127.0.0.1:${server.port}');
      await api.login(username: 'production.manager', password: 'test-password');

      final result = await api.completeProductionJobCard('job-1');

      expect(result.id, 'job-1');
      expect(result.status, 'COMPLETED');
      expect(completionPath, '/api/production/job-cards/job-1/complete');
      expect(completionMethod, 'POST');
      expect(csrfHeader, 'csrf-header-value');
    } finally {
      api.close();
      await server.close(force: true);
    }
  });
}