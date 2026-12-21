import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/master_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryMasterDataWidgetStore implements SecureValueStore {
  final Map<String, String> values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async { values[key] = value; }
  @override
  Future<void> delete(String key) async { values.remove(key); }
}

void main() {
  group('MasterDataPage', () {
    late HttpServer server;
    late ErpApiClient api;
    late AppLocaleController localeController;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        final HttpResponse response = request.response;
        response.headers.contentType = ContentType.json;
        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          response.cookies.add(Cookie('XSRF-TOKEN', 'csrf-value')..path = '/');
          response.write(jsonEncode(<String, Object?>{'token': 'csrf-value'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          response.cookies.add(Cookie('JSESSIONID', 'session-value')..path = '/');
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'admin-1', 'username': 'admin', 'role': 'ADMIN',
            'permissions': <String>['master:read', 'master:write'],
            'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/units') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'unit-1', 'code': 'KG', 'name': 'Kilogram', 'decimalPlaces': 3, 'active': true, 'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z'},
          ]));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/items') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'item-1', 'code': 'RESIN-01', 'name': 'Resin',
              'category': 'Raw material', 'baseUnitId': 'unit-1', 'baseUnitCode': 'KG', 'baseUnitName': 'Kilogram', 'active': true, 'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z'},
          ]));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/locations') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'location-1', 'code': 'RM-AREA', 'name': 'Raw material area',
              'locationType': 'AREA', 'active': true, 'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z'},
          ]));
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });
      localeController = AppLocaleController();
      api = ErpApiClient(secureStore: MemoryMasterDataWidgetStore());
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.login(username: 'admin', password: 'test-only-password');
    });

    tearDown(() async {
      api.close();
      localeController.dispose();
      await server.close(force: true);
    });

    testWidgets('shows the three master-data areas and hides editing for read-only users', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: AppLocaleScope(
          controller: localeController,
          child: MasterDataPage(api: api, canWrite: false),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Kilogram'), findsOneWidget);
      expect(find.byTooltip('Add unit'), findsNothing);

      await tester.tap(find.text('Items'));
      await tester.pumpAndSettle();
      expect(find.text('Resin'), findsOneWidget);

      await tester.tap(find.text('Locations'));
      await tester.pumpAndSettle();
      expect(find.text('Raw material area'), findsOneWidget);
    });
  });
}
