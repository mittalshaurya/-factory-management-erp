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
  group('Sales Order and Box Specification API contract', () {
    late HttpServer server;
    late ErpApiClient api;
    String? method;
    String? path;
    Map<String, dynamic>? body;

    const specification = <String, Object?>{
      'id': 'spec-1', 'specificationCode': 'BX-01', 'name': 'Standard box',
      'active': true, 'latestVersionId': 'spec-version-1', 'latestVersionNumber': 1,
      'attributes': <String, Object?>{'length': 12}, 'version': 0,
      'createdAt': '2026-12-25T08:00:00Z', 'updatedAt': '2026-12-25T08:00:00Z',
    };
    const delivery = <String, Object?>{
      'id': 'delivery-1', 'salesOrderId': 'order-1', 'salesDispatchRequestId': 'request-1',
      'dispatchShipmentId': 'shipment-1', 'revisionNumber': 1, 'outcome': 'PARTIAL_DELIVERY',
      'deliveredQuantity': 750, 'customerConfirmer': 'Customer receiver',
      'evidenceReference': 'CUSTOMER-DELIVERY-1', 'customerFindings': '50 units short',
      'recordedBy': 'account-1', 'confirmedAt': '2026-12-25T08:00:00Z',
      'resolution': <String, Object?>{
        'id': 'resolution-1', 'revisionNumber': 1,
        'disposition': 'CUSTOMER_ACCEPTED_SHORTFALL', 'accountedQuantity': 50,
        'reason': 'Admin reviewed evidence', 'reviewedEvidenceReference': 'DOC-1',
        'resolvedBy': 'account-1', 'resolvedAt': '2026-12-25T09:00:00Z',
      },
    };
    const customerReturn = <String, Object?>{
      'id': 'return-1', 'returnReference': 'RET-1', 'salesOrderId': 'order-1',
      'salesDispatchRequestId': 'request-1', 'dispatchShipmentId': 'shipment-1',
      'requestedQuantity': 1, 'customerFindings': 'Customer reported one damaged box',
      'evidenceReference': 'RETURN-PHOTO-1', 'reportedBy': 'account-1',
      'reportedAt': '2026-12-25T10:00:00Z', 'status': 'REPORTED',
      'receivedBoxCount': 0, 'pendingQualityCount': 0, 'qualityApprovedCount': 0,
      'qualityRejectedCount': 0, 'resolution': null,
    };
    const resolvedReturn = <String, Object?>{
      'id': 'return-1', 'returnReference': 'RET-1', 'salesOrderId': 'order-1',
      'salesDispatchRequestId': 'request-1', 'dispatchShipmentId': 'shipment-1',
      'requestedQuantity': 1, 'customerFindings': 'Customer reported one damaged box',
      'evidenceReference': 'RETURN-PHOTO-1', 'reportedBy': 'account-1',
      'reportedAt': '2026-12-25T10:00:00Z', 'status': 'RESOLVED_CREDIT',
      'receivedBoxCount': 1, 'pendingQualityCount': 0, 'qualityApprovedCount': 1,
      'qualityRejectedCount': 0,
      'resolution': <String, Object?>{
        'id': 'return-resolution-1', 'disposition': 'CREDIT',
        'accountedQuantity': 1, 'reason': 'Credit approved', 'resolvedBy': 'account-1',
        'resolvedAt': '2026-12-25T11:00:00Z',
      },
    };
    const receipt = <String, Object?>{
      'id': 'receipt-1', 'salesCustomerReturnId': 'return-1',
      'dispatchShipmentId': 'shipment-1', 'originalFinishedBoxId': 'box-1',
      'originalBoxCode': 'QR-BOX-1', 'itemId': 'item-1', 'locationId': 'location-1',
      'receiptStatus': 'PENDING_QUALITY', 'stockMovementId': null,
    };
    const qualityItem = <String, Object?>{
      'id': 'receipt-1', 'salesCustomerReturnId': 'return-1',
      'dispatchShipmentId': 'shipment-1', 'originalFinishedBoxId': 'box-1',
      'originalBoxCode': 'QR-BOX-1', 'itemId': 'item-1', 'itemCode': 'BX-01',
      'itemName': 'Standard box', 'locationId': 'location-1', 'locationCode': 'FG-01',
      'receiptStatus': 'PENDING_QUALITY',
    };
    const qualityInspection = <String, Object?>{
      'id': 'quality-return-1', 'warehouseCustomerReturnReceiptId': 'receipt-1',
      'salesCustomerReturnId': 'return-1', 'originalFinishedBoxId': 'box-1',
      'originalBoxCode': 'QR-BOX-1', 'itemId': 'item-1', 'itemCode': 'BX-01',
      'itemName': 'Standard box', 'disposition': 'APPROVED',
      'inspectionNotes': 'Outer damage inspected; contents passed',
      'inspectorAccountId': 'account-1', 'inspectedAt': '2026-12-25T10:30:00Z',
    };
    const returnQueue = <String, Object?>{
      'id': 'return-1', 'returnReference': 'RET-1', 'dispatchShipmentId': 'shipment-1', 'requestedQuantity': 1,
      'receivedBoxCount': 0, 'pendingQualityCount': 0,
      'qualityApprovedCount': 0, 'qualityRejectedCount': 0,
    };
    const order = <String, Object?>{
      'id': 'order-1', 'salesOrderNumber': 'SO-100', 'customerId': 'customer-1',
      'salesGroup': 'PARAS', 'boxSpecificationVersionId': 'spec-version-1',
      'quantity': 1200, 'quantityUnitId': 'unit-1', 'dueDate': '2027-01-10',
      'status': 'DRAFT', 'notes': 'Initial order', 'revisionNumber': 1, 'version': 0,
      'createdAt': '2026-12-25T08:00:00Z', 'updatedAt': '2026-12-25T08:00:00Z',
    };

    setUp(() async {
      method = null; path = null; body = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final response = request.response;
        response.headers.contentType = ContentType.json;
        final raw = await utf8.decoder.bind(request).join();
        if (raw.isNotEmpty) body = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        method = request.method;
        path = request.uri.toString();

        if (request.method == 'GET' && request.uri.path == '/api/auth/csrf') {
          response.cookies.add(Cookie('XSRF-TOKEN', 'sales-csrf')..path = '/');
          response.write(jsonEncode(<String, Object?>{'token': 'sales-token'}));
        } else if (request.method == 'POST' && request.uri.path == '/api/auth/login') {
          response.cookies.add(Cookie('JSESSIONID', 'sales-session')..path = '/');
          response.write(jsonEncode(<String, Object?>{
            'accountId': 'account-1', 'employeeId': null, 'username': 'admin',
            'role': 'ADMIN', 'permissions': <String>[
              'sales:orders:read', 'sales:orders:write',
              'sales:specifications:read', 'sales:specifications:write',
            ], 'passwordChangeRequired': false,
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/box-specifications') {
          response.write(jsonEncode(<Object?>[specification]));
        } else if (request.method == 'POST' && request.uri.path == '/api/sales/box-specifications') {
          response.write(jsonEncode(specification));
        } else if (request.method == 'POST' && request.uri.path == '/api/sales/box-specifications/spec-1/versions') {
          response.write(jsonEncode(specification));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/box-specifications/spec-1/versions') {
          response.write(jsonEncode(<Object?>[<String, Object?>{
            'id': 'spec-version-1', 'specificationId': 'spec-1', 'versionNumber': 1,
            'attributes': <String, Object?>{'length': 12}, 'changeReason': 'Initial',
            'createdBy': 'account-1', 'createdAt': '2026-12-25T08:00:00Z',
          }]));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/orders') {
          response.write(jsonEncode(<Object?>[order]));
        } else if (request.method == 'POST' && request.uri.path == '/api/sales/orders') {
          response.write(jsonEncode(order));
        } else if (request.method == 'PUT' && request.uri.path == '/api/sales/orders/order-1') {
          response.write(jsonEncode(<String, Object?>{...order, 'quantity': 1500, 'revisionNumber': 2, 'version': 1}));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/sales/orders/order-1/cancel') {
          response.write(jsonEncode(<String, Object?>{
            'cancellationId': 'cancellation-1', 'salesOrderId': 'order-1',
            'salesOrderNumber': 'SO-100', 'orderStatus': 'CANCELLED',
            'jobCardsHeld': 1, 'availableWipHeld': 0,
            'finishedBoxesHeld': 2, 'reservationsHeld': 2,
            'dispatchShipmentsHeld': 1,
            'dispositionStatus': 'ON_HOLD_PENDING_ADMIN_DISPOSITION',
          }));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/orders/order-1/versions') {
          response.write(jsonEncode(<Object?>[<String, Object?>{
            'id': 'order-version-1', 'salesOrderId': 'order-1', 'versionNumber': 1,
            'boxSpecificationVersionId': 'spec-version-1', 'snapshot': <String, Object?>{'quantity': 1200},
            'changeReason': 'Initial order creation', 'changedBy': 'account-1',
            'changedAt': '2026-12-25T08:00:00Z',
          }]));
        } else if (request.method == 'GET' &&
            request.uri.path == '/api/sales/orders/order-1/dispatch-requests/request-1/delivery-confirmation') {
          response.write(jsonEncode(delivery));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/sales/orders/order-1/dispatch-requests/request-1/delivery-confirmation') {
          response.write(jsonEncode(delivery));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/sales/orders/order-1/dispatch-requests/request-1/delivery-resolution') {
          response.write(jsonEncode(delivery));
        } else if (request.method == 'GET' && request.uri.path == '/api/sales/orders/order-1/customer-returns') {
          response.write(jsonEncode(<Object?>[customerReturn]));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/sales/orders/order-1/dispatch-requests/request-1/customer-returns') {
          response.write(jsonEncode(customerReturn));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/sales/orders/order-1/customer-returns/return-1/resolution') {
          response.write(jsonEncode(resolvedReturn));
        } else if (request.method == 'GET' && request.uri.path == '/api/warehouse/customer-returns') {
          response.write(jsonEncode(<Object?>[returnQueue]));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/warehouse/customer-returns/return-1/receipts') {
          response.write(jsonEncode(<Object?>[receipt]));
        } else if (request.method == 'GET' &&
            request.uri.path == '/api/warehouse/customer-returns/return-1/receipts') {
          response.write(jsonEncode(<Object?>[receipt]));
        } else if (request.method == 'GET' && request.uri.path == '/api/quality/customer-return-inspections/pending') {
          response.write(jsonEncode(<Object?>[qualityItem]));
        } else if (request.method == 'POST' && request.uri.path == '/api/quality/customer-return-inspections') {
          response.write(jsonEncode(qualityInspection));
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
      await server.close(force: true);
    });

    test('lists and creates versioned Box Specifications', () async {
      final listed = await api.listBoxSpecifications(active: true, query: 'standard');
      expect(listed.single.latestVersionId, 'spec-version-1');
      expect(listed.single.attributes['length'], 12);

      final created = await api.createBoxSpecification(
        specificationCode: 'BX-01', name: 'Standard box', attributes: <String, dynamic>{'length': 12});
      expect(created.specificationCode, 'BX-01');
      expect(method, 'POST');
      expect(body?['attributes'], <String, dynamic>{'length': 12});

      await api.addBoxSpecificationVersion(
        specificationId: 'spec-1', attributes: <String, dynamic>{'length': 14},
        changeReason: 'Customer revision', version: 0);
      expect(path, '/api/sales/box-specifications/spec-1/versions');
      expect(body?['version'], 0);

      final history = await api.listBoxSpecificationVersions('spec-1');
      expect(history.single.versionNumber, 1);
      expect(history.single.changeReason, 'Initial');
    });

    test('cancels a Sales Order through a non-allocatable operational hold', () async {
      final result = await api.cancelSalesOrder(
        salesOrderId: 'order-1',
        reason: 'Production already started; customer cancelled',
      );
      expect(result['orderStatus'], 'CANCELLED');
      expect(result['jobCardsHeld'], 1);
      expect(result['finishedBoxesHeld'], 2);
      expect(result['dispositionStatus'], 'ON_HOLD_PENDING_ADMIN_DISPOSITION');
      expect(method, 'POST');
      expect(path, '/api/sales/orders/order-1/cancel');
      expect(body?['reason'], 'Production already started; customer cancelled');
    });

    test('reads customer delivery evidence and records Admin discrepancy disposition', () async {
      final fetched = await api.getSalesDeliveryConfirmation(
        salesOrderId: 'order-1', requestId: 'request-1');
      expect(fetched.outcome, 'PARTIAL_DELIVERY');
      expect(fetched.deliveredQuantity, '750');
      expect(fetched.resolution?.accountedQuantity, '50');

      final confirmed = await api.confirmSalesDelivery(
        salesOrderId: 'order-1', requestId: 'request-1',
        outcome: 'PARTIAL_DELIVERY', deliveredQuantity: '750',
        customerConfirmer: 'Customer receiver',
        evidenceReference: 'CUSTOMER-DELIVERY-1',
        customerFindings: '50 units short');
      expect(confirmed.customerConfirmer, 'Customer receiver');
      expect(method, 'POST');
      expect(path, '/api/sales/orders/order-1/dispatch-requests/request-1/delivery-confirmation');
      expect(body?['outcome'], 'PARTIAL_DELIVERY');
      expect(body?['deliveredQuantity'], 750);

      final resolved = await api.resolveSalesDeliveryDiscrepancy(
        salesOrderId: 'order-1', requestId: 'request-1',
        disposition: 'CUSTOMER_ACCEPTED_SHORTFALL', accountedQuantity: '50',
        reason: 'Admin reviewed evidence', reviewedEvidenceReference: 'DOC-1');
      expect(resolved.resolution?.disposition, 'CUSTOMER_ACCEPTED_SHORTFALL');
      expect(path, '/api/sales/orders/order-1/dispatch-requests/request-1/delivery-resolution');
      expect(body?['accountedQuantity'], 50);
    });

    test('connects Sales returns to Warehouse receipt and independent Quality inspection', () async {
      final reported = await api.reportSalesCustomerReturn(
        salesOrderId: 'order-1', requestId: 'request-1',
        requestedQuantity: '1', customerFindings: 'Customer reported one damaged box',
        evidenceReference: 'RETURN-PHOTO-1');
      expect(reported.returnReference, 'RET-1');
      expect(path, '/api/sales/orders/order-1/dispatch-requests/request-1/customer-returns');
      expect(body?['requestedQuantity'], 1);

      final listed = await api.listSalesCustomerReturns('order-1');
      expect(listed.single.status, 'REPORTED');

      final queue = await api.listWarehouseCustomerReturns();
      expect(queue.single.id, 'return-1');

      final received = await api.receiveWarehouseCustomerReturn(
        returnId: 'return-1', dispatchShipmentId: 'shipment-1', boxCodes: <String>['QR-BOX-1']);
      expect(received.single.receiptStatus, 'PENDING_QUALITY');
      expect(path, '/api/warehouse/customer-returns/return-1/receipts');

      final pending = await api.listPendingCustomerReturnQuality();
      expect(pending.single.originalBoxCode, 'QR-BOX-1');

      final inspected = await api.inspectCustomerReturn(
        receiptId: 'receipt-1', idempotencyKey: 'return-quality-1',
        disposition: 'APPROVED', inspectionNotes: 'Outer damage inspected; contents passed');
      expect(inspected.disposition, 'APPROVED');
      expect(path, '/api/quality/customer-return-inspections');

      final resolved = await api.resolveSalesCustomerReturn(
        salesOrderId: 'order-1', returnId: 'return-1',
        disposition: 'CREDIT', accountedQuantity: '1', reason: 'Credit approved');
      expect(resolved.resolution?.disposition, 'CREDIT');
      expect(path, '/api/sales/orders/order-1/customer-returns/return-1/resolution');
    });

    test('creates, amends and reads Sales Order history', () async {
      final orders = await api.listSalesOrders(group: 'PARAS', status: 'DRAFT');
      expect(orders.single.salesOrderNumber, 'SO-100');
      expect(orders.single.quantity, '1200');

      await api.createSalesOrder(
        salesOrderNumber: 'SO-100', customerId: 'customer-1', salesGroup: 'PARAS',
        boxSpecificationVersionId: 'spec-version-1', quantity: '1200',
        quantityUnitId: 'unit-1', dueDate: '2027-01-10', notes: 'Initial order');
      expect(method, 'POST');
      expect(body?['salesGroup'], 'PARAS');
      expect(body?['quantity'], '1200');

      final amended = await api.amendSalesOrder(orderId: 'order-1', version: 0,
        changeReason: 'Approved quantity change', quantity: '1500');
      expect(amended.revisionNumber, 2);
      expect(method, 'PUT');
      expect(body?['version'], 0);
      expect(body?['changeReason'], 'Approved quantity change');

      final history = await api.listSalesOrderVersions('order-1');
      expect(history.single.snapshot['quantity'], 1200);
      expect(history.single.changeReason, 'Initial order creation');
    });
  });
}
