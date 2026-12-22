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

    await tester.enterText(find.byType(TextField).last, 'admin.user');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(api.lastActorFilter, 'admin.user');
    expect(api.calls, 2);

    api.close();
    locale.dispose();
  });
}
