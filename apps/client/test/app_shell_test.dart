import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factory_client/main.dart';

void main() {
  test('account summary parses the documented /api/auth/me permission response', () {
    final account = ErpAccountSummary.fromJson({
      'accountId': 'account-1',
      'employeeId': null,
      'username': 'warehouse.user',
      'role': 'WAREHOUSE_OPERATOR',
      'permissions': ['warehouse:read', 'attendance:read'],
      'passwordChangeRequired': false,
    });

    expect(account.username, 'warehouse.user');
    expect(account.role, 'WAREHOUSE_OPERATOR');
    expect(account.permissions, contains('warehouse:read'));
    expect(account.passwordChangeRequired, isFalse);
    expect(() => ErpAccountSummary.fromJson({'username': 'incomplete'}), throwsFormatException);
  });

  test('split warehouse and production pages retain their department permission gates', () {
    final warehouseRead = ErpAccountSummary.fromJson({
      'accountId': 'warehouse-read',
      'employeeId': null,
      'username': 'warehouse.viewer',
      'role': 'WAREHOUSE_VIEWER',
      'permissions': ['warehouse:read'],
      'passwordChangeRequired': false,
    });
    final warehousePolicy = WorkspaceAccessPolicy.authenticated(warehouseRead);
    expect(warehousePolicy.canViewPage('Material Inward'), isTrue);
    expect(warehousePolicy.canViewPage('Material Issue'), isTrue);
    expect(warehousePolicy.canCreateDraftFor('Material Inward'), isFalse);
    expect(warehousePolicy.canCreateDraftFor('Material Issue'), isFalse);

    final productionWriter = ErpAccountSummary.fromJson({
      'accountId': 'production-writer',
      'employeeId': null,
      'username': 'production.writer',
      'role': 'PRODUCTION_OPERATOR',
      'permissions': ['production:read', 'production:wip:issue'],
      'passwordChangeRequired': false,
    });
    final productionPolicy = WorkspaceAccessPolicy.authenticated(productionWriter);
    expect(productionPolicy.canViewPage('Work in Progress'), isTrue);
    expect(productionPolicy.canViewPage('Production Output'), isTrue);
    expect(productionPolicy.canCreateDraftFor('Work in Progress'), isTrue);
    expect(productionPolicy.canCreateDraftFor('Production Output'), isTrue);
  });

  test('draft controls require the exact department write or work permission', () {
    final productionAccount = ErpAccountSummary.fromJson({
      'accountId': 'account-4',
      'employeeId': null,
      'username': 'production.operator',
      'role': 'PRODUCTION_OPERATOR',
      'permissions': ['production:job-cards:manage', 'production:stage:record'],
      'passwordChangeRequired': false,
    });
    final policy = WorkspaceAccessPolicy.authenticated(productionAccount);

    expect(policy.canViewPage('Job Cards'), isTrue);
    expect(policy.canCreateDraftFor('Job Cards'), isTrue);
    expect(policy.canCreateDraftFor('Stage Board'), isTrue);
    expect(policy.canCreateDraftFor('WIP & Output'), isFalse);
    expect(policy.canCreateDraftFor('Rework'), isFalse);
    expect(policy.canCreateDraftFor('Sales Orders'), isFalse);
  });

  testWidgets('mandatory password change locks department workspaces', (tester) async {
    final account = ErpAccountSummary.fromJson({
      'accountId': 'account-3',
      'employeeId': null,
      'username': 'new.user',
      'role': 'EMPLOYEE',
      'permissions': ['sales:read', 'warehouse:read'],
      'passwordChangeRequired': true,
    });
    await tester.pumpWidget(FactoryErpApp(accountSummary: account));
    await tester.pumpAndSettle();

    expect(find.text('new.user'), findsWidgets);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.textContaining('must change its password'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('authenticated workspace and page visibility follow returned permissions', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final account = ErpAccountSummary.fromJson({
      'accountId': 'account-1',
      'employeeId': null,
      'username': 'warehouse.user',
      'role': 'WAREHOUSE_OPERATOR',
      'permissions': ['warehouse:read', 'attendance:read'],
      'passwordChangeRequired': false,
    });
    await tester.pumpWidget(FactoryErpApp(accountSummary: account));
    await tester.pumpAndSettle();

    expect(find.text('warehouse.user'), findsWidgets);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Purchases'), findsNothing);
    expect(find.text('Warehouse'), findsWidgets);
    expect(find.text('Employees & Users'), findsWidgets);

    await tester.tap(find.text('Employees & Users').first);
    await tester.pumpAndSettle();
    expect(find.text('Attendance'), findsWidgets);
    expect(find.text('Employee Register'), findsNothing);
    expect(find.text('User Accounts'), findsNothing);
    expect(find.text('QR & Documents'), findsNothing);

    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transfers').first);
    await tester.pumpAndSettle();
    expect(find.text('New transfer draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('write permission exposes local draft controls while read permission does not', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final account = ErpAccountSummary.fromJson({
      'accountId': 'account-2',
      'employeeId': null,
      'username': 'warehouse.manager',
      'role': 'WAREHOUSE_MANAGER',
      'permissions': ['warehouse:read', 'warehouse:write'],
      'passwordChangeRequired': false,
    });
    await tester.pumpWidget(FactoryErpApp(accountSummary: account));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transfers').first);
    await tester.pumpAndSettle();

    expect(find.text('New transfer draft'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English and Hindi can be selected across the workspace shell', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    expect(find.text('Good day.'), findsWidgets);
    await tester.tap(find.byType(DropdownButton<Locale>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी').last);
    await tester.pumpAndSettle();

    expect(find.text('नमस्कार।'), findsWidgets);
    expect(find.text('मेरे कार्य'), findsWidgets);
    expect(find.text('कार्यस्थल'), findsOneWidget);

    await tester.tap(find.text('गोदाम').first);
    await tester.pumpAndSettle();
    expect(find.text('स्टॉक अवलोकन'), findsWidgets);
    expect(find.text('स्टॉक लेजर'), findsWidgets);

    await tester.tap(find.text('खरीद').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('खरीद ऑर्डर').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('नया ड्राफ्ट').first);
    await tester.tap(find.text('नया ड्राफ्ट'));
    await tester.pumpAndSettle();
    expect(find.text('आपूर्तिकर्ता'), findsOneWidget);
    expect(find.text('ऑर्डर तारीख'), findsOneWidget);
    await tester.tap(find.text('रद्द करें'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<Locale>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Warehouse'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('production client starts in an explicitly labelled Administrator demo profile', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    expect(find.text('Factory ERP'), findsWidgets);
    expect(find.text('Backend connection not verified'), findsWidgets);
    expect(find.text('Connection status'), findsWidgets);
    expect(find.text('MY OPERATIONS'), findsWidgets);
    expect(find.text('Assigned work'), findsWidgets);
    expect(find.text('Pending actions'), findsWidgets);
    expect(find.text('Recent activity'), findsWidgets);
    expect(find.text('Admin / CEO demo'), findsWidgets);
    expect(find.textContaining('Demo permission profile · no live session'), findsWidgets);
    expect(find.textContaining('This is not a login and does not grant real access'), findsWidgets);
  });
  testWidgets('preview user switcher restricts navigation and pages to each role', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales Manager').first);
    await tester.pumpAndSettle();
    expect(find.text('Sales demo'), findsWidgets);
    expect(find.text('Sales'), findsWidgets);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.text('Purchases'), findsNothing);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production Manager · Preview only').first);
    await tester.pumpAndSettle();
    expect(find.text('Production Manager demo'), findsWidgets);
    expect(find.text('Production'), findsWidgets);
    expect(find.text('Warehouse'), findsWidgets);
    expect(find.text('Dispatch'), findsWidgets);
    expect(find.text('Sales'), findsWidgets);

    await tester.tap(find.text('Sales').first);
    await tester.pumpAndSettle();
    expect(find.text('Customer Orders'), findsWidgets);
    expect(find.text('Dispatch Requests'), findsWidgets);
    expect(find.text('Customers'), findsNothing);
    expect(find.text('Box Specifications'), findsNothing);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quality Inspector').first);
    await tester.pumpAndSettle();
    expect(find.text('Quality demo'), findsWidgets);
    expect(find.text('Quality'), findsWidgets);
    expect(find.text('Production'), findsNothing);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Management Insights'), findsNothing);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin / CEO').first);
    await tester.pumpAndSettle();
    expect(find.text('Admin / CEO demo'), findsWidgets);
    expect(find.text('Sales'), findsWidgets);
    expect(find.text('Warehouse'), findsWidgets);
    expect(find.text('Management Insights'), findsWidgets);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Employee · No department grants').first);
    await tester.pumpAndSettle();
    expect(find.text('Employee demo'), findsWidgets);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.text('Production'), findsNothing);
    expect(find.text('Quality'), findsNothing);
    expect(find.text('Maintenance'), findsNothing);
    expect(find.text('Dispatch'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Production Manager preview exposes stage entry but not job-card administration', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production Manager · Preview only').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stage Board').first);
    await tester.pumpAndSettle();

    expect(find.text('Prepare stage record'), findsWidgets);
    expect(find.text('New job-card draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('department navigation opens a department overview without claiming backend success', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    expect(find.text('Production'), findsWidgets);
    expect(find.text('Backend integration pending verification'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('production workspace shows approved stage navigation and an honest empty state', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    expect(find.text('Job Cards'), findsWidgets);
    expect(find.text('Stage Board'), findsWidgets);
    await tester.tap(find.text('Stage Board').first);
    await tester.pumpAndSettle();
    expect(find.text('Production stage board'), findsWidgets);
    expect(find.text('Corrugation'), findsWidgets);
    expect(find.text('Printing'), findsWidgets);
    expect(find.text('Slotting'), findsWidgets);
    expect(find.text('Gluing'), findsWidgets);
    expect(find.text('Queue not loaded'), findsNWidgets(8));
    expect(find.text('No job cards loaded for this stage'), findsWidgets);
  });
  testWidgets('warehouse inward and issue are separate pages', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Material Inward').first);
    await tester.pumpAndSettle();
    expect(find.text('Material inward'), findsWidgets);
    expect(find.text('Material inward entry'), findsWidgets);
    expect(find.text('Material issue entry'), findsNothing);

    await tester.tap(find.text('Material Issue').first);
    await tester.pumpAndSettle();
    expect(find.text('Material issue'), findsWidgets);
    expect(find.text('Material issue entry'), findsWidgets);
    expect(find.text('Material inward entry'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('production WIP and output have separate page responsibilities', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Corrugated WIP').first);
    await tester.pumpAndSettle();
    expect(find.text('Corrugated work in progress'), findsWidgets);
    expect(find.text('Job-card lookup'), findsWidgets);
    expect(find.text('Production output report not connected'), findsNothing);

    await tester.tap(find.text('Production Output').first);
    await tester.pumpAndSettle();
    expect(find.text('Production output report not connected'), findsWidgets);
    expect(find.text('No output records for this date'), findsWidgets);
    expect(find.text('Corrugated work in progress'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('sales workspace distinguishes customer orders from dispatch requests', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales').first);
    await tester.pumpAndSettle();

    expect(find.text('Customer Orders'), findsWidgets);
    expect(find.text('Dispatch Requests'), findsWidgets);
    await tester.tap(find.text('Customer Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No customer orders loaded'), findsWidgets);
    await tester.tap(find.text('New order draft').last);
    await tester.pumpAndSettle();
    expect(find.text('New customer order draft'), findsWidgets);
    expect(find.text('Customer ID'), findsOneWidget);
    expect(find.text('Box specification version ID'), findsOneWidget);
    expect(find.text('Order quantity'), findsOneWidget);
    expect(find.text('Quantity unit ID'), findsOneWidget);
    expect(find.text('Due date'), findsWidgets);
    expect(find.text('Save to ERP'), findsNothing);
    expect(find.text('Review customer order'), findsWidgets);
    await tester.tap(find.text('Discard').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('overview shortcuts open their corresponding pages', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stage Board').last);
    await tester.pumpAndSettle();
    expect(find.text('Production stage board'), findsWidgets);
  });
  testWidgets('purchases workspace separates purchase orders and goods receipts', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Purchases').first);
    await tester.pumpAndSettle();

    expect(find.text('Suppliers'), findsWidgets);
    expect(find.text('Purchase Orders'), findsWidgets);
    expect(find.text('Goods Receipts'), findsWidgets);
    await tester.tap(find.text('Purchase Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No purchase orders loaded'), findsWidgets);
    await tester.tap(find.text('New PO draft').last);
    await tester.pumpAndSettle();
    expect(find.text('New purchase order draft'), findsWidgets);
    expect(find.textContaining('Purchase order lines ('), findsWidgets);
    expect(find.text('Add line'), findsWidgets);
    await tester.ensureVisible(find.text('Add line').last);
    await tester.tap(find.descendant(of: find.byType(AlertDialog).last, matching: find.text('Add line')).last);
    await tester.pumpAndSettle();
    expect(find.text('Line description'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('warehouse inward and issue drafts have distinct review previews', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Material Inward').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('New inward draft').last);
    await tester.pumpAndSettle();
    expect(find.text('New material inward draft'), findsWidgets);
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Receipt reference'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Receipt reference'), 'GRN-LOCAL-1');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Item / material'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Item / material'), 'Kraft paper');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Quantity'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity'), '120');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Unit'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Unit'), 'KG');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Warehouse location'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Warehouse location'), 'RM-01');
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Source / supplier reference'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Source / supplier reference'), 'SUP-1');
    await tester.tap(find.descendant(of: find.byType(AlertDialog).last, matching: find.text('Review draft')).last);
    await tester.pumpAndSettle();
    expect(find.text('Review inward draft'), findsWidgets);
    expect(tester.takeException(), isNull);
    expect(find.text('GRN-LOCAL-1'), findsOneWidget);
    expect(find.text('Not submitted'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Material Issue').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New issue draft').last);
    await tester.pumpAndSettle();
    expect(find.text('New material issue draft'), findsOneWidget);
    expect(find.text('Issue destination / department'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('warehouse workspace presents stock ledger and allocation sections', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();

    expect(find.text('Stock Overview'), findsWidgets);
    expect(find.text('Stock Ledger'), findsWidgets);
    expect(find.text('Reservations'), findsWidgets);
    expect(find.text('Finished Box Allocation'), findsWidgets);
    await tester.tap(find.text('Stock Ledger').first);
    await tester.pumpAndSettle();
    expect(find.text('Stock movement ledger'), findsWidgets);
    expect(find.text('No stock movements loaded'), findsWidgets);
    expect(find.text('Ledger ownership'), findsWidgets);
    await tester.tap(find.text('Material Inward').first);
    await tester.pumpAndSettle();
    expect(find.text('Material inward entry'), findsWidgets);
    await tester.tap(find.text('Material Issue').first);
    await tester.pumpAndSettle();
    expect(find.text('Material issue entry'), findsWidgets);
    await tester.tap(find.text('Stock Overview').first);
    await tester.pumpAndSettle();
    expect(find.text('Balance by item and location'), findsWidgets);
    expect(find.text('Select an item and warehouse location to prepare a balance lookup.'), findsWidgets);
    expect(find.text('Warehouse stock balance service not connected'), findsWidgets);
    expect(find.text('New draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('quality workspace separates inspection reports from dispositions', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quality').first);
    await tester.pumpAndSettle();

    expect(find.text('Inspection Reports'), findsWidgets);
    expect(find.text('Findings'), findsWidgets);
    expect(find.text('Dispositions'), findsWidgets);
    await tester.tap(find.text('Inspection Reports').first);
    await tester.pumpAndSettle();
    expect(find.text('No inspection reports loaded'), findsWidgets);
    expect(find.text('Report structure'), findsWidgets);
    await tester.tap(find.text('New report draft').last);
    await tester.pumpAndSettle();
    expect(find.text('New inspection report draft'), findsOneWidget);
    expect(find.text('Evidence reference'), findsOneWidget);
    expect(find.text('No inspection checklist'), findsNothing);
  });
  testWidgets('maintenance workspace presents breakdown, repair and test sections', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maintenance').first);
    await tester.pumpAndSettle();

    expect(find.text('Breakdowns'), findsWidgets);
    expect(find.text('Repair Jobs'), findsWidgets);
    expect(find.text('Parts Usage'), findsWidgets);
    expect(find.text('Operational Tests'), findsWidgets);
    await tester.tap(find.text('Breakdowns').first);
    await tester.pumpAndSettle();
    expect(find.text('No breakdown records loaded'), findsWidgets);
    expect(find.text('Maintenance response flow'), findsWidgets);
    await tester.tap(find.text('Parts Usage').first);
    await tester.pumpAndSettle();
    expect(find.text('Spare-parts usage'), findsWidgets);
    expect(find.text('No spare-part movements loaded'), findsWidgets);
    await tester.tap(find.text('New usage draft').last);
    await tester.pumpAndSettle();
    expect(find.text('Record spare-part usage draft'), findsWidgets);
    expect(find.text('Warehouse reel ID'), findsOneWidget);
  });
  testWidgets('dispatch workspace keeps shipment execution separate from stock allocation', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dispatch').first);
    await tester.pumpAndSettle();

    expect(find.text('Shipment Queue'), findsWidgets);
    expect(find.text('Loading Manifest'), findsWidgets);
    expect(find.text('Challan Register'), findsWidgets);
    expect(find.text('Transporter Delivery Status'), findsWidgets);
    await tester.tap(find.text('Pre-dispatch Inspection').first);
    await tester.pumpAndSettle();
    expect(find.text('Pre-dispatch Quality hand-off'), findsWidgets);
    await tester.tap(find.text('Loading Manifest').first);
    await tester.pumpAndSettle();
    expect(find.text('Loading record'), findsWidgets);
    expect(find.text('Loading manifest'), findsWidgets);
    await tester.tap(find.text('New loading draft').last);
    await tester.pumpAndSettle();
    expect(find.text('Prepare box scan draft'), findsWidgets);
    expect(find.text('Shipment ID'), findsOneWidget);
    expect(find.text('Scanned box code'), findsOneWidget);
    expect(find.text('Review draft'), findsWidgets);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Challan Register').first);
    await tester.pumpAndSettle();
    expect(find.text('Challan details'), findsOneWidget);
    await tester.tap(find.text('New challan draft').last);
    await tester.pumpAndSettle();
    expect(find.text('Record delivery challan draft'), findsOneWidget);
    expect(find.text('Delivery challan reference'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shipment Queue').first);
    await tester.pumpAndSettle();
    expect(find.text('No dispatch records to display'), findsOneWidget);
  });
  testWidgets('employee workspace exposes approved first-release areas', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Employees & Users').first);
    await tester.pumpAndSettle();

    expect(find.text('Employees & Users'), findsWidgets);
    expect(find.text('Employee Register'), findsWidgets);
    expect(find.text('Attendance'), findsWidgets);
    expect(find.text('Employee QR Codes'), findsWidgets);
    expect(find.text('Employee Documents'), findsWidgets);
    await tester.tap(find.text('Attendance').first);
    await tester.pumpAndSettle();
    expect(find.text('Attendance register'), findsWidgets);
    expect(find.text('No attendance records loaded'), findsWidgets);
    await tester.tap(find.text('Employee QR Codes').first);
    await tester.pumpAndSettle();
    expect(find.text('Employee QR codes'), findsWidgets);
    expect(find.text('No employee QR records loaded'), findsWidgets);
    await tester.tap(find.text('Employee Documents').first);
    await tester.pumpAndSettle();
    expect(find.text('No employee documents loaded'), findsWidgets);
    await tester.tap(find.text('Employee Register').first);
    await tester.pumpAndSettle();
    expect(find.text('No employee records loaded'), findsWidgets);
  });
  testWidgets('management insights uses a date-scoped report layout', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Management Insights').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production Summary').first);
    await tester.pumpAndSettle();
    expect(find.text('Trend and breakdown'), findsWidgets);
    expect(find.text('Report detail'), findsWidgets);
    expect(find.text('No report data loaded'), findsWidgets);
  });
  testWidgets('narrow layout exposes all workspaces and compact department navigation', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').last);
    await tester.pumpAndSettle();
    expect(find.text('Stock Overview'), findsWidgets);
    expect(find.text('Stock Ledger'), findsWidgets);
    await tester.ensureVisible(find.text('Stock Ledger').first);
    await tester.tap(find.text('Stock Ledger').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('No stock movements loaded'));
    expect(find.text('No stock movements loaded'), findsWidgets);
    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer Orders').last);
    await tester.pumpAndSettle();
    expect(find.text('No customer orders loaded'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('sign-in entry explains that authentication is unavailable and does not submit credentials', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();

    expect(find.text('Sign-in integration pending verification'), findsWidgets);
    expect(find.text('Authentication is not connected. Credentials will not be submitted or stored.'), findsWidgets);
    expect(find.text('Continue'), findsWidgets);
    expect(tester.widgetList<TextField>(find.byType(TextField)).where((field) => field.enabled == true), isEmpty);
    expect(tester.widgetList<TextField>(find.byType(TextField)).length, 2);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue').first).onPressed, isNull);
  });
  testWidgets('parts usage draft previews Warehouse references without crashing on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Maintenance').last);
    await tester.tap(find.text('Maintenance').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parts Usage').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('New usage draft'));
    await tester.tap(find.text('New usage draft'));
    await tester.pumpAndSettle();

    expect(find.text('Record spare-part usage draft'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Breakdown ID'), '11111111-1111-4111-8111-111111111111');
    await tester.enterText(find.widgetWithText(TextFormField, 'Warehouse reel ID'), '22222222-2222-4222-8222-222222222222');
    await tester.enterText(find.widgetWithText(TextFormField, 'Warehouse location ID'), '33333333-3333-4333-8333-333333333333');
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity used'), '2');
    await tester.enterText(find.widgetWithText(TextFormField, 'Idempotency key'), 'maintenance-parts-usage-test');
    await tester.enterText(find.widgetWithText(TextFormField, 'Reason for issue'), 'Repair draft test');
    await tester.ensureVisible(find.text('Review usage'));
    await tester.tap(find.text('Review usage'));
    await tester.pumpAndSettle();
    expect(find.text('Review spare-part issue'), findsOneWidget);
    expect(find.text('Not issued'), findsOneWidget);
    expect(find.text('Repair draft test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
