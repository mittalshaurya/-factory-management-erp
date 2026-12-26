import 'package:flutter_test/flutter_test.dart';
import 'package:factory_client/main.dart';

void main() {
  testWidgets('production client starts without claiming backend connectivity', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    expect(find.text('Factory ERP'), findsOneWidget);
    expect(find.text('Backend connection not verified'), findsOneWidget);
    expect(find.text('Connection status'), findsOneWidget);
  });

  testWidgets('department navigation opens a module placeholder without claiming backend success', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    expect(find.text('Production'), findsWidgets);
    expect(find.text('Backend integration pending verification'), findsOneWidget);
  });

  testWidgets('production workspace shows approved stage navigation and an honest empty state', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    expect(find.text('Production Workbench'), findsOneWidget);
    expect(find.text('Corrugation'), findsOneWidget);
    expect(find.text('Printing & Slotting'), findsOneWidget);
    expect(find.text('Pasting & Gluing'), findsOneWidget);
    expect(find.text('Rework'), findsOneWidget);
    expect(find.text('Job card data is unavailable until backend integration is verified.'), findsOneWidget);
    expect(find.text('No production records are being displayed.'), findsOneWidget);
  });

  testWidgets('sales workspace distinguishes customer orders from dispatch requests', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales').first);
    await tester.pumpAndSettle();

    expect(find.text('Sales Workbench'), findsOneWidget);
    expect(find.text('Customer Orders'), findsOneWidget);
    expect(find.text('Dispatch Requests'), findsOneWidget);
    expect(find.text('No sales records are being displayed.'), findsOneWidget);
    expect(find.text('Backend integration pending verification'), findsOneWidget);
  });

  testWidgets('purchases workspace separates purchase orders and goods receipts', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Purchases').first);
    await tester.pumpAndSettle();

    expect(find.text('Purchases Workbench'), findsOneWidget);
    expect(find.text('Purchase Orders'), findsOneWidget);
    expect(find.text('Goods Receipts'), findsOneWidget);
    expect(find.text('No purchase records are being displayed.'), findsOneWidget);
  });

  testWidgets('warehouse workspace presents stock ledger and allocation sections', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();

    expect(find.text('Warehouse Workbench'), findsOneWidget);
    expect(find.text('Stock Overview'), findsOneWidget);
    expect(find.text('Stock Movements'), findsOneWidget);
    expect(find.text('Reservations'), findsOneWidget);
    expect(find.text('Finished Box Allocation'), findsOneWidget);
    expect(find.text('No warehouse records are being displayed.'), findsOneWidget);
  });

  testWidgets('quality workspace separates inspection reports from dispositions', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quality').first);
    await tester.pumpAndSettle();

    expect(find.text('Quality Workbench'), findsOneWidget);
    expect(find.text('Inspection Reports'), findsOneWidget);
    expect(find.text('Findings & Dispositions'), findsOneWidget);
    expect(find.text('No quality records are being displayed.'), findsOneWidget);
  });

  testWidgets('maintenance workspace presents breakdown, repair and test sections', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maintenance').first);
    await tester.pumpAndSettle();

    expect(find.text('Maintenance Workbench'), findsOneWidget);
    expect(find.text('Breakdowns'), findsOneWidget);
    expect(find.text('Repairs & Parts'), findsOneWidget);
    expect(find.text('Operational Tests'), findsOneWidget);
    expect(find.text('No maintenance records are being displayed.'), findsOneWidget);
  });

  testWidgets('dispatch workspace keeps shipment execution separate from stock allocation', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dispatch').first);
    await tester.pumpAndSettle();

    expect(find.text('Dispatch Workbench'), findsOneWidget);
    expect(find.text('Shipments'), findsOneWidget);
    expect(find.text('Loading & Challan'), findsOneWidget);
    expect(find.text('Delivery Confirmation'), findsOneWidget);
    expect(find.text('No dispatch records are being displayed.'), findsOneWidget);
  });

  testWidgets('employee workspace exposes approved first-release areas', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Employees & Users').first);
    await tester.pumpAndSettle();

    expect(find.text('Employees & Users'), findsWidgets);
    expect(find.text('Employees'), findsOneWidget);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('QR & Documents'), findsOneWidget);
    expect(find.text('No employee records are being displayed.'), findsOneWidget);
  });

  testWidgets('sign-in entry explains that authentication is unavailable and does not submit credentials', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in integration pending verification'), findsOneWidget);
    expect(find.text('Authentication is not connected. Credentials will not be submitted or stored.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
  });
}
