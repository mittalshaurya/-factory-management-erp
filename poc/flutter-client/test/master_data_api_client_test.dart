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
  group('Master data API contract', () {
    late HttpServer server;
    late ErpApiClient api;
    late _MemoryStore store;
    Map<String, dynamic>? lastBody;
    String? lastMethod;
    String? lastPath;

    const unitJson = <String, dynamic>{
      'id': 'unit-1',
      'code': 'KG',
      'name': 'Kilogram',
      'decimalPlaces': 3,
      'active': true,
      'createdAt': '2026-12-21T08:00:00Z',
      'updatedAt': '2026-12-21T08:00:00Z',
    };
    const itemJson = <String, dynamic>{
      'id': 'item-1',
      'code': 'RM-001',
      'name': 'Raw material sample',
      'category': 'Raw material',
      'baseUnitId': 'unit-1',
      'baseUnitCode': 'KG',
      'baseUnitName': 'Kilogram',
      'specificationNotes': 'Sample specification text',
      'active': true,
      'createdAt': '2026-12-21T08:00:00Z',
      'updatedAt': '2026-12-21T08:00:00Z',
    };
    const conversionJson = <String, dynamic>{
      'id': 'conversion-1',
      'itemId': 'item-1',
      'unitId': 'unit-2',
      'unitCode': 'BAG',
      'unitName': 'Bag',
      'factorToBase': 25.0,
      'baseUnit': false,
      'createdAt': '2026-12-21T08:00:00Z',
    };
    const locationJson = <String, dynamic>{
      'id': 'location-1',
      'code': 'WH-A',
      'name': 'Warehouse A',
      'locationType': 'AREA',
      'parentId': null,
      'parentCode': null,
      'description': 'General warehouse area',
      'active': true,
      'createdAt': '2026-12-21T08:00:00Z',
      'updatedAt': '2026-12-21T08:00:00Z',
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
            'employeeId': null,
            'username': 'admin',
            'role': 'ADMIN',
            'permissions': <String>['master:read', 'master:write'],
            'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/units') {
          response.write(jsonEncode(<Object?>[unitJson]));
        } else if (request.method == 'POST' && request.uri.path == '/api/masters/units') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(unitJson));
        } else if (request.method == 'PUT' && request.uri.path == '/api/masters/units/unit-1') {
          response.write(jsonEncode(unitJson));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/items') {
          response.write(jsonEncode(<Object?>[itemJson]));
        } else if (request.method == 'POST' && request.uri.path == '/api/masters/items') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(itemJson));
        } else if (request.method == 'PUT' && request.uri.path == '/api/masters/items/item-1') {
          response.write(jsonEncode(itemJson));
        } else if (request.uri.path == '/api/masters/items/item-1/conversions' && request.method == 'GET') {
          response.write(jsonEncode(<Object?>[conversionJson]));
        } else if (request.uri.path == '/api/masters/items/item-1/conversions' && request.method == 'POST') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(conversionJson));
        } else if (request.method == 'GET' && request.uri.path == '/api/masters/locations') {
          response.write(jsonEncode(<Object?>[locationJson]));
        } else if (request.method == 'POST' && request.uri.path == '/api/masters/locations') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(locationJson));
        } else if (request.method == 'PUT' && request.uri.path == '/api/masters/locations/location-1') {
          response.write(jsonEncode(locationJson));
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });

      api = ErpApiClient(secureStore: store);
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.setBaseUrl('http://127.0.0.1:${server.port}');
      await api.login(username: 'admin', password: 'not-a-real-password');
    });

    tearDown(() async {
      api.close();
      await server.close(force: true);
    });

    test('parses unit, item, conversion and location master records', () async {
      final units = await api.listUnits();
      final items = await api.listItems();
      final conversions = await api.listItemConversions('item-1');
      final locations = await api.listLocations();

      expect(units.single.code, 'KG');
      expect(units.single.decimalPlaces, 3);
      expect(items.single.baseUnitCode, 'KG');
      expect(items.single.specificationNotes, 'Sample specification text');
      expect(conversions.single.factorToBase, 25.0);
      expect(conversions.single.baseUnit, isFalse);
      expect(locations.single.locationType, 'AREA');
      expect(locations.single.parentId, isNull);
    });

    test('creates and updates units with CSRF-protected requests', () async {
      final created = await api.createUnit(code: 'kg', name: 'Kilogram', decimalPlaces: 3);
      expect(created.id, 'unit-1');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/masters/units');
      expect(lastBody, <String, dynamic>{'code': 'kg', 'name': 'Kilogram', 'decimalPlaces': 3});

      await api.updateUnit(id: 'unit-1', code: 'KG', name: 'Kilogram', decimalPlaces: 3, active: false);
      expect(lastMethod, 'PUT');
      expect(lastPath, '/api/masters/units/unit-1');
      expect(lastBody?['active'], isFalse);
    });

    test('creates items and adds item-specific conversions', () async {
      final created = await api.createItem(
        code: 'RM-001',
        name: 'Raw material sample',
        baseUnitId: 'unit-1',
        category: 'Raw material',
        specificationNotes: 'Sample specification text',
      );
      expect(created.baseUnitId, 'unit-1');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/masters/items');
      expect(lastBody?['baseUnitId'], 'unit-1');

      final conversion = await api.addItemConversion(
        itemId: 'item-1',
        unitId: 'unit-2',
        factorToBase: 25,
      );
      expect(conversion.factorToBase, 25.0);
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/masters/items/item-1/conversions');
      expect(lastBody?['factorToBase'], 25);
    });

    test('creates and updates hierarchical storage locations', () async {
      final created = await api.createLocation(
        code: 'WH-A',
        name: 'Warehouse A',
        locationType: 'AREA',
        description: 'General warehouse area',
      );
      expect(created.id, 'location-1');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/masters/locations');

      await api.updateLocation(
        id: 'location-1',
        code: 'WH-A',
        name: 'Warehouse A',
        locationType: 'AREA',
        parentId: null,
        description: 'General warehouse area',
        active: false,
      );
      expect(lastMethod, 'PUT');
      expect(lastPath, '/api/masters/locations/location-1');
      expect(lastBody?['active'], isFalse);
    });
  });
}
