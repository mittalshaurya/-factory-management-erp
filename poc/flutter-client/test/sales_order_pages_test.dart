import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/sales_order_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements SecureValueStore {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
}

class _SalesApi extends ErpApiClient {
  _SalesApi() : super(secureStore: _MemoryStore());

  final order = SalesOrder(
    id: 'order-1', salesOrderNumber: 'SO-100', customerId: 'customer-1',
    salesGroup: 'PARAS', boxSpecificationVersionId: 'spec-version-1',
    quantity: '1200', quantityUnitId: 'unit-1', dueDate: '2027-01-10',
    status: 'DRAFT', revisionNumber: 1, version: 0, notes: 'Test order',
  );
  final customer = const SalesCustomer(
    id: 'customer-1', name: 'Paras Customer', category: 'PARAS',
    active: true, version: 0,
  );
  final specification = BoxSpecification(
    id: 'spec-1', specificationCode: 'BX-01', name: 'Standard box',
    active: true, latestVersionId: 'spec-version-1', latestVersionNumber: 1,
    attributes: const <String, dynamic>{'length': 12}, version: 0,
  );

  int confirmationCalls = 0;
  int cancellationCalls = 0;
  final request = const SalesDispatchRequestView(
    id: 'request-1', requestReference: 'REQ-1', salesOrderId: 'order-1',
    salesOrderNumber: 'SO-100', customerReference: 'customer-1',
    customerName: 'Paras Customer', productReference: 'BX-01-v1',
    boxSpecificationVersionId: 'spec-version-1', quantityUnitCode: 'BOX',
    orderQuantity: '1200', plannedShipmentQuantity: '1200', status: 'DISPATCH_CREATED',
    dispatchShipmentId: 'shipment-1', dispatchReference: 'DSP-1',
  );
  final shipment = const DispatchShipmentView(
    id: 'shipment-1', dispatchReference: 'DSP-1',
    salesDispatchRequestReference: 'REQ-1', salesOrderReference: 'SO-100',
    customerReference: 'customer-1', productReference: 'BX-01-v1',
    orderQuantity: '1200', plannedShipmentQuantity: '1200',
    status: 'DISPATCH_COMPLETED', warehouseAllocatedQuantity: '1200',
    actualLoadedQuantity: '1200', finalBoxQualityResult: 'PASSED',
    finalBoxQualitySeverity: 'NONE', vehicleQualityResult: 'PASSED',
    vehicleQualitySeverity: 'NONE', transporterDeliveryStatus: 'NOT_REPORTED',
  );
  final delivery = const SalesDeliveryConfirmation(
    id: 'delivery-1', salesOrderId: 'order-1', salesDispatchRequestId: 'request-1',
    dispatchShipmentId: 'shipment-1', revisionNumber: 1, outcome: 'DELIVERED',
    deliveredQuantity: '1200', customerConfirmer: 'Customer receiver',
    recordedBy: 'account-1',
  );

  @override
  Future<List<SalesDispatchRequestView>> listSalesDispatchRequests(String salesOrderId) async =>
      <SalesDispatchRequestView>[request];

  @override
  Future<List<DispatchShipmentView>> listDispatchShipments() async =>
      <DispatchShipmentView>[shipment];

  @override
  Future<List<SalesCustomerReturn>> listSalesCustomerReturns(String salesOrderId) async =>
      <SalesCustomerReturn>[];

  @override
  Future<SalesDeliveryConfirmation> getSalesDeliveryConfirmation({
    required String salesOrderId, required String requestId,
  }) async => throw const ApiException(404, 'No customer confirmation yet.');

  @override
  Future<SalesDeliveryConfirmation> confirmSalesDelivery({
    required String salesOrderId, required String requestId, required String outcome,
    required String deliveredQuantity, required String customerConfirmer,
    String? evidenceReference, String? customerFindings,
  }) async {
    confirmationCalls++;
    return delivery;
  }

  @override
  Future<Map<String, dynamic>> cancelSalesOrder({
    required String salesOrderId,
    required String reason,
  }) async {
    cancellationCalls++;
    return <String, dynamic>{
      'salesOrderId': salesOrderId, 'orderStatus': 'CANCELLED',
      'jobCardsHeld': 1, 'finishedBoxesHeld': 2,
      'dispositionStatus': 'ON_HOLD_PENDING_ADMIN_DISPOSITION',
    };
  }

  @override
  Future<List<SalesOrder>> listSalesOrders({String? group, String? status, String? customerId}) async =>
      <SalesOrder>[order];

  @override
  Future<List<SalesCustomer>> listSalesCustomers({
    required String category, bool? active, String query = '',
  }) async => category == 'PARAS' ? <SalesCustomer>[customer] : <SalesCustomer>[];

  @override
  Future<List<BoxSpecification>> listBoxSpecifications({bool? active, String query = ''}) async =>
      <BoxSpecification>[specification];
}

void main() {
  testWidgets('Sales Orders page shows the order and hides write controls for read-only users', (tester) async {
    final api = _SalesApi();
    final locale = AppLocaleController();
    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(home: SalesOrdersPage(api: api, group: 'PARAS', canWrite: false)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Paras Sales Orders'), findsOneWidget);
    expect(find.text('SO-100'), findsOneWidget);
    expect(find.text('Paras Customer · PARAS'), findsOneWidget);
    expect(find.text('Create Sales Order'), findsNothing);
    expect(find.text('Amend'), findsNothing);

    api.close();
    locale.dispose();
  });

  testWidgets('Sales can record customer delivery after Dispatch factory exit', (tester) async {
    final api = _SalesApi();
    final locale = AppLocaleController();
    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(home: SalesOrdersPage(api: api, group: 'PARAS', canWrite: true)),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dispatch Requests'));
    await tester.pumpAndSettle();
    expect(find.text('Record customer delivery'), findsOneWidget);

    await tester.tap(find.text('Record customer delivery'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'Customer receiver');
    await tester.tap(find.text('Save customer confirmation'));
    await tester.pumpAndSettle();

    expect(api.confirmationCalls, 1);
    expect(find.textContaining('Customer delivery: DELIVERED'), findsOneWidget);

    api.close();
    locale.dispose();
  });

  testWidgets('Sales Order cancellation warns about non-allocatable holds', (tester) async {
    final api = _SalesApi();
    final locale = AppLocaleController();
    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(home: SalesOrdersPage(api: api, group: 'PARAS', canWrite: true)),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel Sales Order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('non-allocatable holds'), findsOneWidget);
    expect(find.textContaining('Admin disposition is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'Customer cancelled after Production started');
    await tester.tap(find.text('Place cancellation hold'));
    await tester.pumpAndSettle();

    expect(api.cancellationCalls, 1);
    expect(find.textContaining('operational holds remain pending Admin disposition'), findsOneWidget);

    api.close();
    locale.dispose();
  });

  testWidgets('Box Specifications page displays latest version and read-only actions', (tester) async {
    final api = _SalesApi();
    final locale = AppLocaleController();
    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(home: BoxSpecificationsPage(api: api, canWrite: false)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Box Specifications'), findsOneWidget);
    expect(find.text('BX-01 · Standard box'), findsOneWidget);
    expect(find.textContaining('"length":12'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    api.close();
    locale.dispose();
  });
}
