import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:flutter_test/flutter_test.dart';

class MemorySecureValueStore implements SecureValueStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  group('ErpApiClient session handling', () {
    late HttpServer server;
    late MemorySecureValueStore storage;
    late ErpApiClient api;
    ErpApiClient? restartedApi;
    String? observedCookie;
    String? observedCsrfHeader;
    String? observedSalesQuery;
    String? observedSalesBody;
    String? observedSalesMethod;
    String? observedActivityLimit;
    Uri? observedAuditQuery;

    setUp(() async {
      storage = MemorySecureValueStore();
      restartedApi = null;
      observedCookie = null;
      observedCsrfHeader = null;
      observedSalesQuery = null;
      observedSalesBody = null;
      observedSalesMethod = null;
      observedActivityLimit = null;
      observedAuditQuery = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        final HttpResponse response = request.response;
        response.headers.contentType = ContentType.json;

        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          final Cookie csrfCookie = Cookie('XSRF-TOKEN', 'csrf-cookie-value')..path = '/';
          response.cookies.add(csrfCookie);
          response.write(jsonEncode(<String, Object?>{'token': 'csrf-header-value'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          observedCookie = request.headers.value(HttpHeaders.cookieHeader);
          observedCsrfHeader = request.headers.value('X-XSRF-TOKEN');
          final Cookie sessionCookie = Cookie('JSESSIONID', 'session-test-value')..path = '/';
          response.cookies.add(sessionCookie);
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'account-1',
            'employeeId': 'employee-1',
            'username': 'test.user',
            'role': 'EMPLOYEE',
            'permissions': <String>['employee:self'],
            'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/customers') {
          observedSalesQuery = request.uri.query;
          response.write(jsonEncode(<Map<String, Object?>>[
            <String, Object?>{
              'id': 'customer-1',
              'name': 'Firozabad Traders',
              'category': 'PARAS',
              'active': true,
              'version': 0,
            },
          ]));
        } else if (request.method == 'POST' && request.uri.path == '/api/sales/customers') {
          observedSalesMethod = request.method;
          observedSalesBody = await utf8.decoder.bind(request).join();
          response.write(jsonEncode(<String, Object?>{
            'id': 'customer-2',
            'name': 'New Sales Customer',
            'category': 'OTHERS',
            'active': true,
            'version': 0,
          }));
        } else if (request.method == 'PUT' && request.uri.path == '/api/sales/customers/customer-1') {
          observedSalesMethod = request.method;
          observedSalesBody = await utf8.decoder.bind(request).join();
          response.write(jsonEncode(<String, Object?>{
            'id': 'customer-1',
            'name': 'Updated Sales Customer',
            'category': 'PARAS',
            'active': true,
            'version': 1,
          }));
        } else if (request.method == 'PATCH' && request.uri.path == '/api/sales/customers/customer-1/active') {
          observedSalesMethod = request.method;
          observedSalesBody = await utf8.decoder.bind(request).join();
          response.write(jsonEncode(<String, Object?>{
            'id': 'customer-1',
            'name': 'Updated Sales Customer',
            'category': 'PARAS',
            'active': false,
            'version': 2,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/admin/dashboard/activity') {
          observedActivityLimit = request.uri.queryParameters['limit'];
          response.write(jsonEncode(<String, Object?>{
            'limit': 50,
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'event-1',
                'action': 'EMPLOYEE_UPDATED',
                'entityType': 'EMPLOYEE',
                'entityId': 'entity-1',
                'actor': 'admin.user',
                'reason': 'Correction recorded',
                'occurredAt': '2026-12-21T08:30:00Z',
              },
            ],
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/admin/audit/events') {
          observedAuditQuery = request.uri;
          response.write(jsonEncode(<String, Object?>{
            'page': 2,
            'size': 100,
            'totalElements': 1,
            'totalPages': 1,
            'hasNext': false,
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'event-audit-1',
                'action': 'EMPLOYEE_UPDATED',
                'entityType': 'EMPLOYEE',
                'entityId': 'employee-1',
                'actor': 'admin.user',
                'reason': 'Audit explorer test',
                'occurredAt': '2026-12-21T08:30:00Z',
              },
            ],
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/auth/me') {
          observedCookie = request.headers.value(HttpHeaders.cookieHeader);
          if (observedCookie?.contains('JSESSIONID=session-test-value') != true) {
            response.statusCode = HttpStatus.unauthorized;
            response.write('{}');
          } else {
            response.write(jsonEncode(<String, Object?>{
              'accountId': 'account-1',
              'employeeId': 'employee-1',
              'username': 'test.user',
              'role': 'EMPLOYEE',
              'permissions': <String>['employee:self'],
              'passwordChangeRequired': false,
            }));
          }
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });
      api = ErpApiClient(secureStore: storage);
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.setBaseUrl('http://127.0.0.1:${server.port}');
    });

    tearDown(() async {
      api.close();
      restartedApi?.close();
      await server.close(force: true);
    });

    test('fetches CSRF, signs in, persists session and restores current user', () async {
      final account = await api.login(username: ' test.user ', password: 'never-log-this-password');
      expect(account.username, 'test.user');
      expect(observedCookie, contains('XSRF-TOKEN=csrf-cookie-value'));
      expect(observedCsrfHeader, 'csrf-header-value');
      expect(api.hasSession, isTrue);

      restartedApi = ErpApiClient(secureStore: storage);
      await restartedApi!.initialize(
        fallbackBaseUrl: 'http://127.0.0.1:${server.port}',
      );
      expect(restartedApi!.hasSession, isTrue);
      final restored = await restartedApi!.currentUser();
      expect(restored.accountId, 'account-1');
      expect(restored.username, 'test.user');
      expect(storage.values.keys, contains('factory_erp_poc_api_session_v1'));
      expect(storage.values.values.join(), isNot(contains('never-log-this-password')));
    });

    test('Sales customer list and writes follow the backend contract', () async {
      await api.login(username: 'test.user', password: 'test-password');

      final customers = await api.listSalesCustomers(
        category: 'PARAS',
        active: true,
        query: 'Firozabad Traders',
      );
      expect(customers.single.name, 'Firozabad Traders');
      expect(observedSalesQuery, contains('category=PARAS'));
      expect(observedSalesQuery, contains('active=true'));
      expect(observedSalesQuery, contains('q=Firozabad'));

      final created = await api.createSalesCustomer(name: ' New Sales Customer ', category: 'OTHERS');
      expect(created.category, 'OTHERS');
      expect(observedSalesMethod, 'POST');
      expect(observedSalesBody, contains('"name":"New Sales Customer"'));
      expect(observedSalesBody, contains('"category":"OTHERS"'));

      final updated = await api.updateSalesCustomer(
        customerId: 'customer-1',
        name: 'Updated Sales Customer',
        category: 'PARAS',
        version: 0,
      );
      expect(updated.name, 'Updated Sales Customer');
      expect(observedSalesMethod, 'PUT');
      expect(observedSalesBody, contains('"version":0'));

      final inactive = await api.setSalesCustomerActive(
        customerId: 'customer-1',
        active: false,
        version: 1,
        reason: 'Confirmed by Admin',
      );
      expect(inactive.active, isFalse);
      expect(observedSalesMethod, 'PATCH');
      expect(observedSalesBody, contains('"reason":"Confirmed by Admin"'));
    });

    test('loads the bounded Admin dashboard activity feed', () async {
      await api.login(username: 'test.user', password: 'test-password');
      final feed = await api.getAdminDashboardActivity(limit: 500);
      expect(observedActivityLimit, '50');
      expect(feed.limit, 50);
      expect(feed.items, hasLength(1));
      expect(feed.items.single.action, 'EMPLOYEE_UPDATED');
      expect(feed.items.single.actor, 'admin.user');
    });

    test('searches Admin audit with URL-encoded filters and bounded pagination', () async {
      await api.login(username: 'test.user', password: 'test-password');
      final result = await api.searchAdminAuditEvents(
        action: 'EMPLOYEE_UPDATED',
        entityType: 'EMPLOYEE',
        actor: 'admin.user',
        page: 2,
        size: 500,
      );
      expect(observedAuditQuery?.path, '/api/admin/audit/events');
      expect(observedAuditQuery?.queryParameters['action'], 'EMPLOYEE_UPDATED');
      expect(observedAuditQuery?.queryParameters['entityType'], 'EMPLOYEE');
      expect(observedAuditQuery?.queryParameters['actor'], 'admin.user');
      expect(observedAuditQuery?.queryParameters['page'], '2');
      expect(observedAuditQuery?.queryParameters['size'], '100');
      expect(result.totalElements, 1);
      expect(result.items.single.reason, 'Audit explorer test');
    });

    test('requires HTTPS for non-loopback API addresses', () async {
      await expectLater(
        api.setBaseUrl('http://192.168.1.10:8080'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
