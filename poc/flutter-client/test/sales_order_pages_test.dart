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
