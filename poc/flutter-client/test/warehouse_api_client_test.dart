import 'dart:convert';
import 'dart:io';

import 'package:factory_employee_client_poc/api/erp_api_client.dart';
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
  group('Warehouse API contract', () {
    late HttpServer server;
    late ErpApiClient api;
    late _MemoryStore store;
    Map<String, dynamic>? lastBody;
    String? lastMethod;
    String? lastPath;
    String? csrfHeader;

    const stock = <String, dynamic>{
      'itemId': 'item-1', 'itemCode': 'RM-01', 'itemName': 'Raw material',
      'baseUnitCode': 'KG', 'locationId': 'location-1', 'locationCode': 'WH-A',
      'onHand': 100.0, 'reserved': 10.0, 'available': 90.0,
    };
    const transfer = <String, dynamic>{
      'transferGroupId': 'transfer-1', 'outgoingMovementId': 'movement-out',
      'incomingMovementId': 'movement-in', 'itemId': 'item-1', 'baseUnitCode': 'KG',
      'quantity': 25.0, 'sourceLocationId': 'location-1', 'destinationLocationId': 'location-2',
    };

    setUp(() async {
      lastBody = null; lastMethod = null; lastPath = null; csrfHeader = null;
      store = _MemoryStore();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final response = request.response;
        response.headers.contentType = ContentType.json;
        final rawBody = await utf8.decoder.bind(request).join();
        if (rawBody.isNotEmpty) lastBody = Map<String, dynamic>.from(jsonDecode(rawBody) as Map);
        lastMethod = request.method;
        lastPath = request.uri.toString();
        csrfHeader = request.headers.value('X-XSRF-TOKEN');

        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          response.cookies.add(Cookie('XSRF-TOKEN', 'csrf-cookie')..path = '/');
          response.write(jsonEncode(<String, Object?>{'token': 'csrf-token'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          response.cookies.add(Cookie('JSESSIONID', 'session-cookie')..path = '/');
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'account-1', 'employeeId': null, 'username': 'admin', 'role': 'ADMIN',
            'permissions': <String>['warehouse:read', 'warehouse:write'], 'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/warehouse/stock') {
          response.write(jsonEncode(stock));
        } else if (request.method == 'POST' && request.uri.path == '/api/warehouse/transfers') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(transfer));
        } else if (request.method == 'GET' && request.uri.path == '/api/warehouse/finished-boxes/pending-quality') {
          response.write(jsonEncode(<Object?>[
            <String, Object?>{
              'boxId': 'box-1', 'boxCode': 'BOX-001', 'status': 'PENDING_QUALITY',
              'batchId': 'batch-1', 'batchReference': 'BATCH-1',
              'productionJobCardReference': 'JOB-1', 'itemId': 'item-1',
              'itemCode': 'FG-01', 'itemName': 'Finished carton', 'baseUnitCode': 'BOX',
              'locationId': 'location-1', 'locationCode': 'FG-A1',
            }
          ]));
        } else if (request.method == 'POST' && request.uri.path == '/api/warehouse/finished-box-batches') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'batch-1', 'batchReference': 'BATCH-1', 'productionJobCardReference': 'JOB-1',
            'itemId': 'item-1', 'itemCode': 'FG-01', 'itemName': 'Finished carton',
            'baseUnitCode': 'BOX', 'locationId': 'location-1', 'locationCode': 'FG-A1',
            'boxCount': 2, 'availableCount': 0, 'rejectedCount': 0,
            'pendingQualityCount': 2, 'heldCount': 0, 'status': 'PENDING_QUALITY', 'boxes': <Object?>[],
          }));
        } else if (request.method == 'POST' && request.uri.path == '/api/warehouse/stocktakes') {
          response.statusCode = HttpStatus.created;
          response.write(jsonEncode(<String, Object?>{
            'id': 'stocktake-1', 'reference': 'ST-12345678', 'status': 'DRAFT', 'lines': <Object?>[],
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
      await api.login(username: 'admin', password: 'not-a-real-password');
    });

    tearDown(() async {
      api.close();
      await server.close(force: true);
    });

    test('parses on-hand, reserved and available stock in the base unit', () async {
      final result = await api.getWarehouseStock(itemId: 'item-1', locationId: 'location-1');
      expect(result.onHand, '100.0');
      expect(result.reserved, '10.0');
      expect(result.available, '90.0');
      expect(result.baseUnitCode, 'KG');
      expect(lastMethod, 'GET');
      expect(lastPath, '/api/warehouse/stock?itemId=item-1&locationId=location-1');
    });

    test('posts a transfer with CSRF protection and an idempotency key', () async {
      final result = await api.transferWarehouseStock(
        itemId: 'item-1',
        sourceLocationId: 'location-1',
        destinationLocationId: 'location-2',
        quantity: '25.000000',
        idempotencyKey: 'test-transfer-001',
        reason: 'Move to secondary area',
      );
      expect(result.transferGroupId, 'transfer-1');
      expect(result.quantity, '25.0');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/warehouse/transfers');
      expect(lastBody?['quantity'], 25);
      expect(lastBody?['idempotencyKey'], 'test-transfer-001');
      expect(csrfHeader, 'csrf-token');
    });

    test('loads the Quality-only pending finished-box queue', () async {
      final rows = await api.listPendingQualityFinishedBoxes();
      expect(rows, hasLength(1));
      expect(rows.single.boxCode, 'BOX-001');
      expect(rows.single.batchReference, 'BATCH-1');
      expect(rows.single.status, 'PENDING_QUALITY');
      expect(lastMethod, 'GET');
      expect(lastPath, '/api/warehouse/finished-boxes/pending-quality');
    });

    test('receives a finished-box batch with CSRF protection', () async {
      final result = await api.receiveWarehouseFinishedBoxBatch(
        batchReference: 'BATCH-1', productionJobCardReference: 'JOB-1',
        itemId: 'item-1', locationId: 'location-1', boxCount: 2,
      );
      expect(result.id, 'batch-1');
      expect(result.status, 'PENDING_QUALITY');
      expect(result.pendingQualityCount, 2);
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/warehouse/finished-box-batches');
      expect(lastBody?['batchReference'], 'BATCH-1');
      expect(lastBody?['boxCount'], 2);
      expect(csrfHeader, 'csrf-token');
    });

    test('creates a draft stocktake', () async {
      final result = await api.createWarehouseStocktake();
      expect(result.id, 'stocktake-1');
      expect(result.status, 'DRAFT');
      expect(lastMethod, 'POST');
      expect(lastPath, '/api/warehouse/stocktakes');
      expect(csrfHeader, 'csrf-token');
    });
  });
}
