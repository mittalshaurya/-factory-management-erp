import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/admin_audit_explorer_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class StubAuditExplorerApi extends ErpApiClient {
  StubAuditExplorerApi(this.page);

  final AdminAuditSearchPage page;
  int calls = 0;
  String? lastActorFilter;
  String? lastEntityIdFilter;
  DateTime? lastFrom;
  DateTime? lastTo;

  @override
  Future<AdminAuditSearchPage> searchAdminAuditEvents({
    String? action,
    String? entityType,
    String? entityId,
    String? actor,
    DateTime? from,
    DateTime? to,
    int page = 0,
    int size = 20,
  }) async {
    calls++;
    lastActorFilter = actor;
    lastEntityIdFilter = entityId;
    lastFrom = from;
    lastTo = to;
    return this.page;
  }
}

void main() {
  testWidgets('shows searchable Admin audit metadata and pagination', (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = StubAuditExplorerApi(AdminAuditSearchPage(
      page: 0,
      size: 20,
      totalElements: 1,
      totalPages: 1,
      hasNext: false,
      items: <AdminDashboardActivity>[
        AdminDashboardActivity(
          id: 'event-1',
          action: 'EMPLOYEE_UPDATED',
          entityType: 'EMPLOYEE',
          entityId: 'entity-1234567890',
          actor: 'admin.user',
          reason: 'Profile correction',
          occurredAt: DateTime.utc(2026, 12, 22, 10),
        ),
      ],
    ));
    final locale = AppLocaleController();

    await tester.pumpWidget(
      MaterialApp(
        home: AppLocaleScope(
          controller: locale,
          child: AdminAuditExplorerPage(api: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Audit explorer'), findsOneWidget);
    expect(find.text('EMPLOYEE UPDATED'), findsOneWidget);
    expect(find.textContaining('admin.user'), findsOneWidget);
    expect(find.textContaining('Profile correction'), findsOneWidget);
    expect(api.calls, 1);

    await tester.enterText(find.widgetWithText(TextField, 'Exact record ID'), 'entity-123');
    await tester.enterText(find.widgetWithText(TextField, 'Actor contains'), 'admin.user');
    await tester.enterText(find.widgetWithText(TextField, 'From (ISO 8601)'), '2026-12-23T00:00:00Z');
    await tester.enterText(find.widgetWithText(TextField, 'To (exclusive, ISO 8601)'), '2026-12-24T00:00:00Z');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(api.lastActorFilter, 'admin.user');
    expect(api.lastEntityIdFilter, 'entity-123');
    expect(api.lastFrom, DateTime.utc(2026, 12, 23));
    expect(api.lastTo, DateTime.utc(2026, 12, 24));
    expect(api.calls, 2);

    api.close();
    locale.dispose();
  });

  testWidgets('rejects invalid date filters before calling the API', (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = StubAuditExplorerApi(AdminAuditSearchPage(
      page: 0,
      size: 20,
      totalElements: 0,
      totalPages: 0,
      hasNext: false,
      items: const <AdminDashboardActivity>[],
    ));
    final locale = AppLocaleController();

    await tester.pumpWidget(
      MaterialApp(
        home: AppLocaleScope(
          controller: locale,
          child: AdminAuditExplorerPage(api: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'From (ISO 8601)'),
      'not-a-date',
    );
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Enter valid ISO 8601 date/time values.'), findsOneWidget);
    expect(api.calls, 1);

    api.close();
    locale.dispose();
  });

  testWidgets('rejects a reversed date range before calling the API', (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = StubAuditExplorerApi(AdminAuditSearchPage(
      page: 0,
      size: 20,
      totalElements: 0,
      totalPages: 0,
      hasNext: false,
      items: const <AdminDashboardActivity>[],
    ));
    final locale = AppLocaleController();

    await tester.pumpWidget(
      MaterialApp(
        home: AppLocaleScope(
          controller: locale,
          child: AdminAuditExplorerPage(api: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'From (ISO 8601)'),
      '2026-12-24T00:00:00Z',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'To (exclusive, ISO 8601)'),
      '2026-12-23T00:00:00Z',
    );
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('From must be earlier than To.'), findsOneWidget);
    expect(api.calls, 1);

    api.close();
    locale.dispose();
  });

}
