import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/master_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  group('Master data screens', () {
    late HttpServer server;
    late ErpApiClient api;
    late AppLocaleController localeController;

    setUp(() async {
      localeController = AppLocaleController();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final response = request.response;
        response.headers.contentType = ContentType.json;
        await utf8.decoder.bind(request).join();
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
            'permissions': <String>['master:read'],
            'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path.startsWith('/api/masters/')) {
          response.write('[]');
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });

      api = ErpApiClient(secureStore: _MemoryStore());
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.setBaseUrl('http://127.0.0.1:${server.port}');
      await api.login(username: 'admin', password: 'not-a-real-password');
    });

    tearDown(() async {
      api.close();
      localeController.dispose();
      await server.close(force: true);
    });

    Future<void> pumpPage(WidgetTester tester, {required bool canWrite}) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
        home: AppLocaleScope(
          controller: localeController,
          child: MasterDataHomePage(api: api, canWrite: canWrite),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('shows all master tabs and hides write controls without write permission', (tester) async {
      await pumpPage(tester, canWrite: false);

      expect(find.text('Units'), findsOneWidget);
      expect(find.text('Items'), findsOneWidget);
      expect(find.text('Locations'), findsOneWidget);
      expect(find.text('No units have been added yet.'), findsOneWidget);
      expect(find.text('Add unit'), findsNothing);

      await tester.tap(find.text('Items'));
      await tester.pumpAndSettle();
      expect(find.text('No items have been added yet.'), findsOneWidget);
      expect(find.text('Add item'), findsNothing);

      await tester.tap(find.text('Locations'));
      await tester.pumpAndSettle();
      expect(find.text('No storage locations have been added yet.'), findsOneWidget);
      expect(find.text('Add location'), findsNothing);
    });

    testWidgets('shows add controls when the caller has master write permission', (tester) async {
      await pumpPage(tester, canWrite: true);
      expect(find.text('Add unit'), findsOneWidget);

      await tester.tap(find.text('Items'));
      await tester.pumpAndSettle();
      expect(find.text('Add item'), findsOneWidget);

      await tester.tap(find.text('Locations'));
      await tester.pumpAndSettle();
      expect(find.text('Add location'), findsOneWidget);
    });

    testWidgets('switches master-data labels to Hindi', (tester) async {
      await pumpPage(tester, canWrite: false);
      localeController.setLocale(const Locale('hi'));
      await tester.pumpAndSettle();

      expect(find.text('इकाइयाँ'), findsOneWidget);
      expect(find.text('मास्टर डेटा'), findsOneWidget);
      expect(find.text('अभी तक कोई इकाई नहीं जोड़ी गई है।'), findsOneWidget);
    });
  });
}
