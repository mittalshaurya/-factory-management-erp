import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/sales_customer_pages.dart';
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

class _FakeSalesApi extends ErpApiClient {
  _FakeSalesApi(this.rows) : super(secureStore: _MemoryStore());
  final List<SalesCustomer> rows;

  @override
  Future<List<SalesCustomer>> listSalesCustomers({
    required String category,
    bool? active,
    String query = '',
  }) async {
    return rows.where((customer) =>
      customer.category == category &&
      (active == null || customer.active == active) &&
      (query.trim().isEmpty || customer.name.toLowerCase().contains(query.trim().toLowerCase()))
    ).toList(growable: false);
  }
}

void main() {
  testWidgets('Paras and Others open as independent customer screens', (tester) async {
    final api = _FakeSalesApi(<SalesCustomer>[
      SalesCustomer(
        id: 'p1', name: 'Paras Customer', category: 'PARAS', active: true,
        version: 0, createdAt: DateTime.utc(2026, 12, 21), updatedAt: DateTime.utc(2026, 12, 21),
      ),
      SalesCustomer(
        id: 'o1', name: 'Others Customer', category: 'OTHERS', active: true,
        version: 0, createdAt: DateTime.utc(2026, 12, 21), updatedAt: DateTime.utc(2026, 12, 21),
      ),
    ]);
    final locale = AppLocaleController();

    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(
        home: SalesCustomerSectionPage(api: api, category: 'PARAS', canWrite: false),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Paras customers'), findsOneWidget);
    expect(find.text('Paras Customer'), findsOneWidget);
    expect(find.text('Others Customer'), findsNothing);
    expect(find.text('Add customer'), findsNothing);

    await tester.pumpWidget(AppLocaleScope(
      controller: locale,
      child: MaterialApp(
        home: SalesCustomerSectionPage(api: api, category: 'OTHERS', canWrite: false),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Others customers'), findsOneWidget);
    expect(find.text('Others Customer'), findsOneWidget);
    expect(find.text('Paras Customer'), findsNothing);

    api.close();
    locale.dispose();
  });
}
