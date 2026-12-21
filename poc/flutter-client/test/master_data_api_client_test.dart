import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryMasterDataStore implements SecureValueStore {
  final Map<String, String> values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async { values[key] = value; }
  @override
  Future<void> delete(String key) async { values.remove(key); }
}

void main() {
  group('ErpApiClient master data', () {
    late HttpServer server;
    late ErpApiClient api;
    late MemoryMasterDataStore storage;
    final List<Map<String, Object?>> requests = <Map<String, Object?>>[];

    setUp(() async {
      requests.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        final String bodyText = await utf8.decoder.bind(request).join();
        final Object? body = bodyText.isEmpty ? null : jsonDecode(bodyText);
        requests.add(<String, Object?>{
          'method': request.method,
          'path': request.uri.path,
          'body': body,
          'csrf': request.headers.value('X-XSRF-TOKEN'),
        });
        final HttpResponse response = request.response;
        response.headers.contentType = ContentType.json;
        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          response.cookies.add(Cookie('XSRF-TOKEN', 'csrf-cookie-value')..path = '/');
          response.write(jsonEncode(<String, Object?>{'token': 'csrf-header-value'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          response.cookies.add(Cookie('JSESSIONID', 'session-value')..path = '/');
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'account-1', 'username': 'admin', 'role': 'ADMIN',
            'permissions': <String>['master:read', 'master:write'],
            'passwordChangeRequired': false,
          }));
        } else if (request.uri.path == '/api/masters/units' && request.method == 'GET') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'unit-1', 'code': 'KG', 'name': 'Kilogram', 'decimalPlaces': 3, 'active': true},
          ]));
        } else if (request.uri.path == '/api/masters/units' && request.method == 'POST') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'unit-1', 'code': 'KG', 'name': 'Kilogram', 'decimalPlaces': 3, 'active': true,
          }));
        } else if (request.uri.path == '/api/masters/units/unit-1' && request.method == 'PUT') {
          response.write(jsonEncode(<String, Object?>{
            'id': 'unit-1', 'code': 'KG', 'name': 'Kilogram', 'decimalPlaces': 3, 'active': false,
          }));
        } else if (request.uri.path == '/api/masters/items' && request.method == 'GET') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'item-1', 'code': 'RESIN-01', 'name': 'Resin',
              'category': 'Raw material', 'baseUnitId': 'unit-1', 'active': true},
          ]));
        } else if (request.uri.path == '/api/masters/items' && request.method == 'POST') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'item-1', 'code': 'RESIN-01', 'name': 'Resin',
            'category': 'Raw material', 'baseUnitId': 'unit-1', 'active': true,
          }));
        } else if (request.uri.path == '/api/masters/items/item-1' && request.method == 'PUT') {
          response.write(jsonEncode(<String, Object?>{
            'id': 'item-1', 'code': 'RESIN-01', 'name': 'Resin',
            'category': 'Raw material', 'baseUnitId': 'unit-1', 'active': false,
          }));
        } else if (request.uri.path == '/api/masters/items/item-1/conversions' && request.method == 'GET') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'conversion-1', 'itemId': 'item-1', 'unitId': 'unit-1',
              'unitCode': 'KG', 'baseUnit': true, 'factorToBase': 1.0},
          ]));
        } else if (request.uri.path == '/api/masters/items/item-1/conversions' && request.method == 'POST') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'conversion-2', 'itemId': 'item-1', 'unitId': 'bag-1',
            'unitCode': 'BAG', 'baseUnit': false, 'factorToBase': 25.5,
          }));
        } else if (request.uri.path == '/api/masters/locations' && request.method == 'GET') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{'id': 'location-1', 'code': 'RM-AREA', 'name': 'Raw material area',
              'locationType': 'AREA', 'active': true},
          ]));
        } else if (request.uri.path == '/api/masters/locations' && request.method == 'POST') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'location-2', 'code': 'RACK-01', 'name': 'Rack 01',
            'locationType': 'RACK', 'parentId': 'location-1', 'active': true,
          }));
        } else if (request.uri.path == '/api/masters/locations/location-2' && request.method == 'PUT') {
          response.write(jsonEncode(<String, Object?>{
            'id': 'location-2', 'code': 'RACK-01', 'name': 'Rack 01',
            'locationType': 'RACK', 'parentId': 'location-1', 'active': false,
          }));
        } else {
          response.statusCode = HttpStatus.notFound;
          response.write('{}');
        }
        await response.close();
      });
      storage = MemoryMasterDataStore();
      api = ErpApiClient(secureStore: storage);
      await api.initialize(fallbackBaseUrl: 'http://127.0.0.1:${server.port}');
      await api.login(username: 'admin', password: 'test-only-password');
    });

    tearDown(() async {
      api.close();
      await server.close(force: true);
    });

    test('lists, creates and updates units, items, conversions and locations', () async {
      expect((await api.listUnits()).single.code, 'KG');
      expect((await api.createUnit(code: ' kg ', name: 'Kilogram', decimalPlaces: 3)).id, 'unit-1');
      expect((await api.updateUnit(unitId: 'unit-1', code: 'KG', name: 'Kilogram', decimalPlaces: 3, active: false)).active, isFalse);

      expect((await api.listItems()).single.baseUnitId, 'unit-1');
      expect((await api.createItem(code: 'RESIN-01', name: 'Resin', category: 'Raw material', baseUnitId: 'unit-1')).id, 'item-1');
      expect((await api.updateItem(itemId: 'item-1', code: 'RESIN-01', name: 'Resin', category: 'Raw material', baseUnitId: 'unit-1', active: false)).active, isFalse);

      expect((await api.listItemConversions('item-1')).single.baseUnit, isTrue);
      expect((await api.addItemConversion(itemId: 'item-1', unitId: 'bag-1', factorToBase: '25.5')).factorToBase, 25.5);

      expect((await api.listLocations()).single.code, 'RM-AREA');
      expect((await api.createLocation(code: 'RACK-01', name: 'Rack 01', locationType: 'RACK', parentId: 'location-1')).id, 'location-2');
      expect((await api.updateLocation(locationId: 'location-2', code: 'RACK-01', name: 'Rack 01', locationType: 'RACK', parentId: 'location-1', active: false)).active, isFalse);

      final writes = requests.where((request) => request['method'] == 'POST' || request['method'] == 'PUT').toList();
      expect(writes, isNotEmpty);
      expect(writes.every((request) => request['csrf'] == 'csrf-header-value'), isTrue);
      expect((requests.firstWhere((request) => request['path'] == '/api/masters/units' && request['method'] == 'POST')['body'] as Map)['code'], 'KG');
    });
  });
}
