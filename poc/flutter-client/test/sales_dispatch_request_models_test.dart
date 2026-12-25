import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Sales Dispatch Request model preserves shipment and order snapshots', () {
    final request = SalesDispatchRequestView.fromJson(<String, dynamic>{
      'id': 'request-1',
      'requestReference': 'request-1',
      'salesOrderId': 'order-1',
      'salesOrderNumber': 'SO-100',
      'customerReference': 'customer-1',
      'customerName': 'Example customer',
      'productReference': 'BX-01-v2',
      'boxSpecificationVersionId': 'spec-version-2',
      'quantityUnitCode': 'BOX',
      'orderQuantity': 1500,
      'plannedShipmentQuantity': 700,
      'status': 'ASSIGNED',
    });

    expect(request.salesOrderNumber, 'SO-100');
    expect(request.customerName, 'Example customer');
    expect(request.productReference, 'BX-01-v2');
    expect(request.orderQuantity, '1500');
    expect(request.plannedShipmentQuantity, '700');
    expect(request.status, 'ASSIGNED');
    expect(request.dispatchShipmentId, isNull);
  });

  test('Dispatch-created Sales Request parses the handoff reference', () {
    final request = SalesDispatchRequestView.fromJson(<String, dynamic>{
      'id': 'request-2',
      'requestReference': 'request-2',
      'salesOrderId': 'order-1',
      'salesOrderNumber': 'SO-100',
      'customerReference': 'Example customer',
      'customerName': 'Example customer',
      'productReference': 'BX-01-v2',
      'boxSpecificationVersionId': 'spec-version-2',
      'quantityUnitCode': 'BOX',
      'orderQuantity': 1500,
      'plannedShipmentQuantity': 800,
      'status': 'DISPATCH_CREATED',
      'dispatchShipmentId': 'shipment-2',
      'dispatchReference': 'DSP-12345678',
    });

    expect(request.status, 'DISPATCH_CREATED');
    expect(request.dispatchShipmentId, 'shipment-2');
    expect(request.dispatchReference, 'DSP-12345678');
  });
}
