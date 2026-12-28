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

    expect(find.text('new.user'), findsOneWidget);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.textContaining('must change its password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('authenticated workspace and page visibility follow returned permissions', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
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

    expect(find.text('warehouse.user'), findsOneWidget);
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
    expect(find.text('New draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('write permission exposes local draft controls while read permission does not', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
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

    expect(find.text('New draft'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English and Hindi can be selected across the workspace shell', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    expect(find.text('Good day.'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<Locale>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी').last);
    await tester.pumpAndSettle();

    expect(find.text('नमस्कार।'), findsOneWidget);
    expect(find.text('मेरे कार्य'), findsOneWidget);
    expect(find.text('कार्यस्थल'), findsOneWidget);

    await tester.tap(find.text('गोदाम').first);
    await tester.pumpAndSettle();
    expect(find.text('स्टॉक अवलोकन'), findsWidgets);
    expect(find.text('स्टॉक लेजर'), findsWidgets);

    await tester.tap(find.text('खरीद').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('खरीद ऑर्डर').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('नया ड्राफ्ट'));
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
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    expect(find.text('Factory ERP'), findsOneWidget);
    expect(find.text('Backend connection not verified'), findsWidgets);
    expect(find.text('Connection status'), findsOneWidget);
    expect(find.text('MY OPERATIONS'), findsOneWidget);
    expect(find.text('Assigned work'), findsOneWidget);
    expect(find.text('Pending actions'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Admin demo'), findsOneWidget);
    expect(find.textContaining('Demo permission profile · no live session'), findsOneWidget);
    expect(find.textContaining('This is not a login and does not grant real access'), findsOneWidget);
  });

  testWidgets('preview user switcher restricts navigation and pages to each role', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales Manager').first);
    await tester.pumpAndSettle();
    expect(find.text('Sales demo'), findsOneWidget);
    expect(find.text('Sales'), findsWidgets);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.text('Purchases'), findsNothing);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production Manager · Preview only').first);
    await tester.pumpAndSettle();
    expect(find.text('Production Manager demo'), findsOneWidget);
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
    expect(find.text('Quality demo'), findsOneWidget);
    expect(find.text('Quality'), findsWidgets);
    expect(find.text('Production'), findsNothing);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Management Insights'), findsNothing);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin / CEO').first);
    await tester.pumpAndSettle();
    expect(find.text('Admin / CEO demo'), findsOneWidget);
    expect(find.text('Sales'), findsWidgets);
    expect(find.text('Warehouse'), findsWidgets);
    expect(find.text('Management Insights'), findsWidgets);

    await tester.tap(find.byTooltip('Switch preview user'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Employee · No department grants').first);
    await tester.pumpAndSettle();
    expect(find.text('Employee demo'), findsOneWidget);
    expect(find.text('Sales'), findsNothing);
    expect(find.text('Warehouse'), findsNothing);
    expect(find.text('Production'), findsNothing);
    expect(find.text('Quality'), findsNothing);
    expect(find.text('Maintenance'), findsNothing);
    expect(find.text('Dispatch'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Production Manager preview exposes stage entry but not job-card administration', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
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

    expect(find.text('New stage-run draft'), findsOneWidget);
    expect(find.text('New job-card draft'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('department navigation opens a department overview without claiming backend success', (tester) async {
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

    expect(find.text('Job Cards'), findsWidgets);
    expect(find.text('Stage Board'), findsWidgets);
    await tester.tap(find.text('Stage Board').first);
    await tester.pumpAndSettle();
    expect(find.text('Production stage board'), findsOneWidget);
    expect(find.text('Corrugation'), findsOneWidget);
    expect(find.text('Printing'), findsOneWidget);
    expect(find.text('Slotting'), findsOneWidget);
    expect(find.text('Gluing'), findsOneWidget);
    expect(find.text('No stage records loaded'), findsNWidgets(4));
  });

  testWidgets('warehouse inward and issue are separate pages', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Material Inward').first);
    await tester.pumpAndSettle();
    expect(find.text('Material inward'), findsOneWidget);
    expect(find.text('Material inward entry'), findsOneWidget);
    expect(find.text('Material issue entry'), findsNothing);

    await tester.tap(find.text('Material Issue').first);
    await tester.pumpAndSettle();
    expect(find.text('Material issue'), findsOneWidget);
    expect(find.text('Material issue entry'), findsOneWidget);
    expect(find.text('Material inward entry'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('production WIP and output have separate page responsibilities', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Work in Progress').first);
    await tester.pumpAndSettle();
    expect(find.text('Current work held between production stages'), findsOneWidget);
    expect(find.text('Completed production quantities by stage and job card'), findsNothing);

    await tester.tap(find.text('Production Output').first);
    await tester.pumpAndSettle();
    expect(find.text('Completed production quantities by stage and job card'), findsOneWidget);
    expect(find.text('Current work held between production stages'), findsNothing);
    expect(tester.takeException(), isNull);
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

    expect(find.text('Customer Orders'), findsWidgets);
    expect(find.text('Dispatch Requests'), findsWidgets);
    await tester.tap(find.text('Customer Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No customer orders to display'), findsOneWidget);
    expect(find.text('Order fulfilment hand-offs'), findsOneWidget);
    expect(find.text('Warehouse allocation'), findsOneWidget);
    expect(find.text('Page details'), findsOneWidget);
    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();
    expect(find.text('New customer order draft'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Product specification'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('Required delivery date'), findsOneWidget);
    expect(find.text('Save to ERP'), findsNothing);
    expect(find.text('Review draft'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Customer'), 'Example customer');
    await tester.tap(find.text('Review draft'));
    await tester.pumpAndSettle();
    expect(find.text('Review draft'), findsOneWidget);
    expect(find.text('Example customer'), findsOneWidget);
    expect(find.text('Not submitted'), findsOneWidget);
    expect(find.text('Backend connection pending'), findsOneWidget);
  });

  testWidgets('overview shortcuts open their corresponding pages', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stage Board').last);
    await tester.pumpAndSettle();
    expect(find.text('Production stage board'), findsOneWidget);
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

    expect(find.text('Suppliers'), findsWidgets);
    expect(find.text('Purchase Orders'), findsWidgets);
    expect(find.text('Goods Receipts'), findsWidgets);
    await tester.tap(find.text('Purchase Orders').first);
    await tester.pumpAndSettle();
    expect(find.text('No purchasing records to display'), findsOneWidget);
    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();
    expect(find.text('Order lines'), findsOneWidget);
    expect(find.text('Add material line'), findsOneWidget);
    await tester.ensureVisible(find.text('Add material line'));
    await tester.tap(find.text('Add material line'));
    await tester.pumpAndSettle();
    expect(find.text('Material / item'), findsNWidgets(2));
  });

  testWidgets('warehouse inward and issue drafts have distinct review previews', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warehouse').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inward & Issue').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();
    expect(find.text('New material inward draft'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Receipt reference'), 'GRN-LOCAL-1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Item / material'), 'Kraft paper');
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity'), '120');
    await tester.tap(find.text('Review draft'));
    await tester.pumpAndSettle();
    expect(find.text('Review inward draft'), findsOneWidget);
    expect(find.text('GRN-LOCAL-1'), findsOneWidget);
    expect(find.text('Not submitted'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Issue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();
    expect(find.text('New material issue draft'), findsOneWidget);
    expect(find.text('Issue destination / department'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

    expect(find.text('Stock Overview'), findsWidgets);
    expect(find.text('Stock Ledger'), findsWidgets);
    expect(find.text('Reservations'), findsWidgets);
    expect(find.text('Finished Box Allocation'), findsWidgets);
    await tester.tap(find.text('Stock Ledger').first);
    await tester.pumpAndSettle();
    expect(find.text('Stock movement ledger'), findsOneWidget);
    expect(find.text('No stock movements loaded'), findsOneWidget);
    expect(find.text('Ledger ownership'), findsOneWidget);
    await tester.tap(find.text('Inward & Issue').first);
    await tester.pumpAndSettle();
    expect(find.text('Material inward entry'), findsOneWidget);
    await tester.tap(find.text('Issue'));
    await tester.pumpAndSettle();
    expect(find.text('Material issue entry'), findsOneWidget);
    await tester.tap(find.text('Stock Overview').first);
    await tester.pumpAndSettle();
    expect(find.text('No warehouse records to display'), findsOneWidget);
    expect(find.text('Read only'), findsOneWidget);
    expect(find.text('New draft'), findsNothing);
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

    expect(find.text('Inspection Reports'), findsWidgets);
    expect(find.text('Findings'), findsWidgets);
    expect(find.text('Dispositions'), findsWidgets);
    await tester.tap(find.text('Inspection Reports').first);
    await tester.pumpAndSettle();
    expect(find.text('No inspection reports loaded'), findsOneWidget);
    expect(find.text('Report structure'), findsOneWidget);
    await tester.tap(find.text('New report draft'));
    await tester.pumpAndSettle();
    expect(find.text('New inspection report draft'), findsOneWidget);
    expect(find.text('Evidence reference'), findsOneWidget);
    expect(find.text('No inspection checklist'), findsNothing);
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

    expect(find.text('Breakdowns'), findsWidgets);
    expect(find.text('Repairs & Parts'), findsWidgets);
    expect(find.text('Operational Tests'), findsWidgets);
    await tester.tap(find.text('Breakdowns').first);
    await tester.pumpAndSettle();
    expect(find.text('No breakdown records to display'), findsOneWidget);
    expect(find.text('Maintenance response flow'), findsOneWidget);
    await tester.tap(find.text('Repairs & Parts').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();
    expect(find.text('Parts used'), findsOneWidget);
    expect(find.text('Add part'), findsOneWidget);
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

    expect(find.text('Shipment Queue'), findsWidgets);
    expect(find.text('Loading & Challan'), findsWidgets);
    expect(find.text('Delivery Confirmation'), findsWidgets);
    await tester.tap(find.text('Pre-dispatch Inspection').first);
    await tester.pumpAndSettle();
    expect(find.text('Pre-dispatch Quality hand-off'), findsOneWidget);
    await tester.tap(find.text('Loading & Challan').first);
    await tester.pumpAndSettle();
    expect(find.text('Loading record'), findsOneWidget);
    expect(find.text('Challan details'), findsOneWidget);
    expect(find.text('Loading manifest'), findsOneWidget);
    await tester.tap(find.text('New loading draft'));
    await tester.pumpAndSettle();
    expect(find.text('New loading & challan draft'), findsOneWidget);
    expect(find.text('Shipment reference'), findsOneWidget);
    expect(find.text('Challan reference'), findsOneWidget);
    expect(find.text('Review draft'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shipment Queue').first);
    await tester.pumpAndSettle();
    expect(find.text('No dispatch records to display'), findsOneWidget);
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
    expect(find.text('Employee Register'), findsWidgets);
    expect(find.text('Attendance'), findsWidgets);
    expect(find.text('QR & Documents'), findsWidgets);
    await tester.tap(find.text('Attendance').first);
    await tester.pumpAndSettle();
    expect(find.text('Attendance register'), findsOneWidget);
    expect(find.text('No attendance records loaded'), findsOneWidget);
    await tester.tap(find.text('QR & Documents').first);
    await tester.pumpAndSettle();
    expect(find.text('Employee QR identity'), findsOneWidget);
    expect(find.text('No employee documents loaded'), findsOneWidget);
    await tester.tap(find.text('Employee Register').first);
    await tester.pumpAndSettle();
    expect(find.text('No records to display'), findsOneWidget);
  });

  testWidgets('management insights uses a date-scoped report layout', (tester) async {
    await tester.view.setPhysicalSize(const Size(1440, 1000));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Management Insights').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Production Summary').first);
    await tester.pumpAndSettle();
    expect(find.text('Trend and breakdown'), findsOneWidget);
    expect(find.text('Report detail'), findsOneWidget);
    expect(find.text('No report data loaded'), findsOneWidget);
  });

  testWidgets('narrow layout exposes all workspaces and compact department navigation', (tester) async {
    await tester.view.setPhysicalSize(const Size(390, 844));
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
    await tester.tap(find.text('Stock Ledger').last);
    await tester.pumpAndSettle();
    expect(find.text('Stock movement ledger'), findsOneWidget);
    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer Orders').last);
    await tester.pumpAndSettle();
    expect(find.text('No customer orders to display'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign-in entry explains that authentication is unavailable and does not submit credentials', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in integration pending verification'), findsOneWidget);
    expect(find.text('Authentication is not connected. Credentials will not be submitted or stored.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.widgetList<TextField>(find.byType(TextField)).where((field) => field.enabled), isEmpty);
    expect(tester.widgetList<TextField>(find.byType(TextField)).length, 2);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
  });

  testWidgets('repairs and parts draft previews the correct line label without crashing on a narrow screen', (tester) async {
    await tester.view.setPhysicalSize(const Size(390, 844));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Modules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maintenance').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repairs & Parts').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('New draft'));
    await tester.tap(find.text('New draft'));
    await tester.pumpAndSettle();

    expect(find.text('Parts used'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Part / material'), 'Drive belt');
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity'), '2');
    await tester.enterText(find.widgetWithText(TextFormField, 'Unit'), 'pcs');
    await tester.ensureVisible(find.text('Add part'));
    await tester.tap(find.text('Add part'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Review draft'));
    await tester.tap(find.text('Review draft'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Drive belt'), findsOneWidget);
    expect(find.textContaining('2 pcs'), findsOneWidget);
    expect(find.text('Not submitted'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
