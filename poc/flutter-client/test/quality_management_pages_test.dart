import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/warehouse_models.dart';
import 'package:factory_employee_client_poc/screens/quality_management_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements SecureValueStore {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
}

class _QualityApi extends ErpApiClient {
  _QualityApi({this.pdiReports = const <Map<String, dynamic>>[], this.kraftReports = const <Map<String, dynamic>>[], this.instrumentRows = const <Map<String, dynamic>>[], this.pendingInwards = const <WarehouseInwardView>[], this.pendingBoxes = const <WarehousePendingQualityBoxView>[]}) : super(secureStore: _MemoryStore());

  final List<Map<String, dynamic>> pdiReports;
  final List<Map<String, dynamic>> kraftReports;
  final List<Map<String, dynamic>> instrumentRows;
  final List<WarehouseInwardView> pendingInwards;
  final List<WarehousePendingQualityBoxView> pendingBoxes;
  bool inspectionRecorded = false;
  bool finishedBoxInspectionRecorded = false;

  @override
  Future<List<Map<String, dynamic>>> listQualityReports({
    DateTime? reportDate,
    String? status,
    String? jobCardReference,
  }) async => <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> listQualityInstruments() async => instrumentRows;

  @override
  Future<List<Map<String, dynamic>>> listQualitySpecialAttention({
    String? status,
  }) async => <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> listGlueInspections({
    DateTime? reportDate,
  }) async => <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> listQualityPdiReports({DateTime? dispatchDate, String? search}) async => pdiReports;

  @override
  Future<List<Map<String, dynamic>>> listIncomingKraftPaperReports({DateTime? receivedDate, String? search}) async => kraftReports;

  @override
  Future<List<WarehouseInwardView>> listPendingQualityWarehouseInwards() async => pendingInwards;

  @override
  Future<List<WarehousePendingQualityBoxView>> listPendingQualityFinishedBoxes() async => pendingBoxes;

  @override
  Future<List<Map<String, dynamic>>> listQualityFinishedBoxInspectionsForBox(
      String warehouseFinishedBoxId) async => <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> recordQualityFinishedBoxInspection({
    required String warehouseFinishedBoxId,
    required String idempotencyKey,
    required String disposition,
    required String inspectionNotes,
  }) async {
    finishedBoxInspectionRecorded = true;
    return <String, dynamic>{'id': 'finished-box-inspection-1'};
  }

  @override
  Future<Map<String, dynamic>> recordQualityInwardInspection({
    required String warehouseInwardId,
    required String disposition,
    required String acceptedQuantity,
    required String inspectionNotes,
  }) async {
    inspectionRecorded = true;
    return <String, dynamic>{'id': 'inspection-1'};
  }
}

void main() {
  testWidgets('Quality Inspector sees operational tabs without Admin review access',
      (tester) async {
    final api = _QualityApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:report'},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Pending inward'), findsOneWidget);
    expect(find.text('Search Job Card'), findsOneWidget);
    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by dispatch date'), findsOneWidget);
    expect(find.text('Search customer, product, invoice or truck'), findsOneWidget);
    expect(find.text('Instruments'), findsOneWidget);
    expect(find.text('Special attention'), findsOneWidget);
    expect(find.text('Glue inspection'), findsOneWidget);
    expect(find.text('PDI'), findsOneWidget);
    expect(find.text('Incoming kraft paper'), findsOneWidget);
    expect(find.text('Your account has no Quality permissions.'), findsNothing);
  });

  testWidgets('Quality inward inspector can record a disposition from the pending queue',
      (tester) async {
    final inward = WarehouseInwardView(
      id: 'inward-1',
      goodsReceiptId: 'receipt-1',
      goodsReceiptLineId: 'receipt-line-1',
      itemId: 'item-1',
      itemCode: 'KRAFT-01',
      itemName: 'Kraft paper',
      sourceQuantity: '100',
      sourceUnitCode: 'KG',
      checkedQuantity: '98',
      checkedUnitCode: 'KG',
      locationId: 'location-1',
      locationCode: 'RAW-01',
      status: 'AWAITING_QUALITY',
    );
    final api = _QualityApi(pendingInwards: <WarehouseInwardView>[inward]);
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:inward:inspect'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending inward'));
    await tester.pumpAndSettle();
    expect(find.text('Inspect'), findsOneWidget);

    await tester.tap(find.text('Inspect'));
    await tester.pumpAndSettle();
    expect(find.text('Record inward inspection'), findsOneWidget);
    expect(find.text('Disposition'), findsOneWidget);
    expect(find.text('Accepted quantity'), findsOneWidget);

    await tester.enterText(
      find.byWidgetPredicate((widget) =>
          widget is TextField && widget.decoration?.labelText == 'Inspection findings and reason'),
      'Paper condition acceptable',
    );
    await tester.tap(find.text('Record decision'));
    await tester.pumpAndSettle();

    expect(api.inspectionRecorded, isTrue);
    expect(find.text('Quality inward inspection recorded.'), findsOneWidget);
  });

  testWidgets('Quality read-only access does not expose inward disposition controls',
      (tester) async {
    final api = _QualityApi();
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending inward'));
    await tester.pumpAndSettle();
    expect(find.text('Inspect'), findsNothing);
  });

  testWidgets('Quality Inspector can inspect a finished box and record its disposition',
      (tester) async {
    final box = WarehousePendingQualityBoxView(
      boxId: 'box-1',
      boxCode: 'BOX-TEST-001',
      status: 'PENDING_QUALITY',
      batchId: 'batch-1',
      batchReference: 'BATCH-001',
      productionJobCardReference: 'JOB-001',
      itemId: 'item-1',
      itemCode: 'FG-001',
      itemName: 'Finished carton',
      baseUnitCode: 'BOX',
      locationId: 'location-1',
      locationCode: 'FG-01',
    );
    final api = _QualityApi(pendingBoxes: <WarehousePendingQualityBoxView>[box]);
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:finished-box:inspect'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finished boxes'));
    await tester.pumpAndSettle();
    expect(find.text('BOX-TEST-001 · Finished carton (FG-001)'), findsOneWidget);
    expect(find.text('Inspect'), findsOneWidget);

    await tester.tap(find.text('Inspect'));
    await tester.pumpAndSettle();
    expect(find.text('Finished-box Quality inspection'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Hold'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
    await tester.tap(find.text('Hold'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate((widget) =>
          widget is TextField && widget.decoration?.labelText == 'Inspection findings'),
      'Visual inspection passed.',
    );
    await tester.tap(find.text('Save disposition'));
    await tester.pumpAndSettle();

    expect(api.finishedBoxInspectionRecorded, isTrue);
    expect(find.text('Finished-box Quality inspection recorded.'), findsOneWidget);
  });

  testWidgets('instrument calibration history exposes a printable register', (tester) async {
    final api = _QualityApi(
      instrumentRows: <Map<String, dynamic>>[
        <String, dynamic>{
          'instrumentName': 'Bursting Strength Tester',
          'manufacturer': 'Manufacturer A',
          'instrumentLocation': 'Quality Lab',
          'calibrations': <Map<String, dynamic>>[
            <String, dynamic>{
              'certificateNumber': 'CERT-001',
              'calibrationDate': '2026-01-01',
              'dueDate': '2027-01-01',
              'reviewDate': '2026-02-01',
              'reviewedByUsername': 'quality.manager',
            },
          ],
        },
      ],
    );
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Instruments'));
    await tester.tap(find.text('Instruments'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bursting Strength Tester'));
    await tester.pumpAndSettle();
    expect(find.text('Print record'), findsOneWidget);
  });

  testWidgets('PDI and incoming kraft tabs open their source form entry screens',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final api = _QualityApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:report'},
      ),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by dispatch date'), findsOneWidget);
    expect(find.text('New PDI inspection'), findsOneWidget);
    await tester.tap(find.text('New PDI inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Pre-Dispatch Inspection Report (PDI)'), findsOneWidget);
    expect(find.text('Dispatch date (YYYY-MM-DD)'), findsOneWidget);
    expect(find.text('Inspection date (YYYY-MM-DD)'), findsNothing);
    expect(find.text('Truck cleanliness'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Truck dryness')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Truck dryness'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Vehicle suitability')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Vehicle suitability'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Low bursting strength count')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Low bursting strength count'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Overlapping flaps count')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Overlapping flaps count'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Dirty boxes count')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Dirty boxes count'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Incoming kraft paper'));
    await tester.tap(find.text('Incoming kraft paper'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by received date'), findsOneWidget);
    expect(find.text('New kraft paper inspection'), findsOneWidget);
    expect(find.text('Search mill, invoice or reel number'), findsOneWidget);
    await tester.tap(find.text('New kraft paper inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Quality Report of Incoming Kraft Paper'), findsOneWidget);
    expect(find.text('Received date (YYYY-MM-DD)'), findsOneWidget);
    expect(find.text('Inspection date (YYYY-MM-DD)'), findsNothing);
    await tester.tap(find.text('Reel row 1'));
    await tester.pumpAndSettle();
    expect(find.text('Reel No.'), findsOneWidget);
  });

  testWidgets('PDI and incoming kraft dialogs fit a phone viewport',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final api = _QualityApi();
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:report'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New PDI inspection'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Incoming kraft paper'));
    await tester.tap(find.text('Incoming kraft paper'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New kraft paper inspection'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == 'Received date (YYYY-MM-DD)'), '2026-12-22');
    await tester.ensureVisible(find.text('Submit report'));
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('Enter at least one reel row.')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('Enter at least one reel row.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PDI source form uses Hindi translations when Hindi is selected',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final api = _QualityApi();
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('hi'),
      supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:report'},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('नया PDI निरीक्षण'));
    await tester.pumpAndSettle();
    expect(find.text('डिस्पैच-पूर्व निरीक्षण रिपोर्ट (PDI)'), findsOneWidget);
    expect(find.text('क्षतिग्रस्त बॉक्स'), findsOneWidget);
    await tester.scrollUntilVisible(find.descendant(of: find.byType(Dialog), matching: find.text('मूल फॉर्म का शब्द स्पष्ट नहीं — संख्या')), 180, scrollable: find.descendant(of: find.byType(Dialog), matching: find.byType(Scrollable)).first);
    expect(find.text('मूल फॉर्म का शब्द स्पष्ट नहीं — संख्या'), findsOneWidget);
    await tester.tap(find.text('रद्द करें'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('आने वाला क्राफ्ट पेपर'));
    await tester.tap(find.text('आने वाला क्राफ्ट पेपर'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('नया क्राफ्ट पेपर निरीक्षण'));
    await tester.pumpAndSettle();
    expect(find.text('आने वाले क्राफ्ट पेपर की गुणवत्ता रिपोर्ट'), findsOneWidget);
    expect(find.text('मिल का नाम'), findsOneWidget);
    expect(find.text('रील पंक्तियाँ'), findsOneWidget);
  });

  testWidgets('saved PDI and kraft reports expose printable copies', (tester) async {
    final api = _QualityApi(
      pdiReports: <Map<String, dynamic>>[
        <String, dynamic>{
          'customerName': 'Customer A',
          'productName': 'Carton',
          'productionDate': '2026-12-22',
          'dispatchDate': '2026-12-23',
          'invoiceNumber': 'INV-1',
          'truckNumber': 'TRUCK-1',
          'checkerUsername': 'inspector',
          'boxChecks': <String, dynamic>{'damaged_boxes': 'PASS'},
          'vehicleChecks': <String, dynamic>{},
          'defectCounts': <String, dynamic>{},
        },
      ],
      kraftReports: <Map<String, dynamic>>[
        <String, dynamic>{
          'millName': 'Mill A',
          'invoicePackingSlip': 'PACK-1',
          'receivedDate': '2026-12-23',
          'inspectorUsername': 'inspector',
          'reels': <Map<String, dynamic>>[],
        },
      ],
    );
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(
        api: api,
        permissions: <String>{'quality:read', 'quality:report'},
      ),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('PDI'));
    await tester.tap(find.text('PDI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer A · TRUCK-1'));
    await tester.pumpAndSettle();
    expect(find.text('Print report'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Incoming kraft paper'));
    await tester.tap(find.text('Incoming kraft paper'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mill A'));
    await tester.pumpAndSettle();
    expect(find.text('Print report'), findsOneWidget);
  });

  testWidgets('account without Quality permissions sees no module data tabs',
      (tester) async {
    final api = _QualityApi();
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: QualityManagementPage(api: api, permissions: <String>{}),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Your account has no Quality permissions.'), findsOneWidget);
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Special attention'), findsNothing);
    expect(find.text('Glue inspection'), findsNothing);
  });
}
