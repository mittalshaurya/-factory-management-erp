import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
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

class _FakeMasterDataApiClient extends ErpApiClient {
  _FakeMasterDataApiClient() : super(secureStore: _MemoryStore());
  @override
  Future<List<UnitOfMeasure>> listUnits() async => const <UnitOfMeasure>[];
  @override
  Future<List<ItemMaster>> listItems() async => const <ItemMaster>[];
  @override
  Future<List<StorageLocation>> listLocations() async => const <StorageLocation>[];
}

void main() {
  group('Master data screens', () {
    late ErpApiClient api;
    late AppLocaleController localeController;

    setUp(() {
      api = _FakeMasterDataApiClient();
      localeController = AppLocaleController();
    });

    tearDown(() {
      api.close();
      localeController.dispose();
    });

    Future<void> pumpPage(WidgetTester tester, {required bool canWrite}) async {
      await tester.pumpWidget(AnimatedBuilder(
        animation: localeController,
        builder: (context, _) => MaterialApp(
          locale: localeController.locale,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
          home: AppLocaleScope(
            controller: localeController,
            child: MasterDataHomePage(api: api, canWrite: canWrite),
          ),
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
