import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/purchases_pages.dart';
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

class _FakePurchasesApiClient extends ErpApiClient {
  _FakePurchasesApiClient() : super(secureStore: _MemoryStore());

  @override
  Future<List<PurchaseSupplier>> listPurchaseSuppliers() async => const <PurchaseSupplier>[];

  @override
  Future<List<PurchaseOrder>> listPurchaseOrders() async => const <PurchaseOrder>[];

  @override
  Future<List<GoodsReceipt>> listGoodsReceipts({String? purchaseOrderId}) async => const <GoodsReceipt>[];
}

void main() {
  group('Purchases screens', () {
    late _FakePurchasesApiClient api;
    late AppLocaleController localeController;

    setUp(() {
      api = _FakePurchasesApiClient();
      localeController = AppLocaleController();
    });

    tearDown(() {
      api.close();
      localeController.dispose();
    });

    Future<void> pumpPage(WidgetTester tester, {required bool canWrite}) async {
      await tester.pumpWidget(MaterialApp(
        home: AppLocaleScope(
          controller: localeController,
          child: PurchasesHomePage(api: api, canWrite: canWrite),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('renders all three independent purchasing work areas', (tester) async {
      await pumpPage(tester, canWrite: false);

      expect(find.text('Suppliers'), findsOneWidget);
      expect(find.text('Purchase Orders'), findsOneWidget);
      expect(find.text('Goods Receipts'), findsOneWidget);
      expect(find.text('No suppliers found.'), findsOneWidget);

      await tester.tap(find.text('Purchase Orders'));
      await tester.pumpAndSettle();
      expect(find.text('No purchase orders found.'), findsOneWidget);

      await tester.tap(find.text('Goods Receipts'));
      await tester.pumpAndSettle();
      expect(find.text('No goods receipts found.'), findsOneWidget);
    });

    testWidgets('hides write actions without Purchases write permission', (tester) async {
      await pumpPage(tester, canWrite: false);
      expect(find.text('Add supplier'), findsNothing);

      await tester.tap(find.text('Purchase Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Create purchase order'), findsNothing);

      await tester.tap(find.text('Goods Receipts'));
      await tester.pumpAndSettle();
      expect(find.text('Record goods receipt'), findsNothing);
    });

    testWidgets('shows supplier and purchase-order write actions when permitted', (tester) async {
      await pumpPage(tester, canWrite: true);
      expect(find.text('Add supplier'), findsOneWidget);

      await tester.tap(find.text('Purchase Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Create purchase order'), findsOneWidget);
    });
  });
}
