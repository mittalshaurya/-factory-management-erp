import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/app_localization.dart';
import 'package:factory_employee_client_poc/screens/admin_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class StubAdminDashboardApi extends ErpApiClient {
  StubAdminDashboardApi(this.summary, this.activityFeed);

  final AdminDashboardSummary summary;
  final AdminDashboardActivityFeed activityFeed;

  @override
  Future<AdminDashboardSummary> getAdminDashboardSummary() async => summary;

  @override
  Future<AdminDashboardActivityFeed> getAdminDashboardActivity({int limit = 20}) async => activityFeed;

  @override
  Future<Map<String, dynamic>> getAdminDashboardOperations() async => <String, dynamic>{};
}

void main() {
  testWidgets('renders recent activity metadata on the Admin dashboard', (tester) async {
    final api = StubAdminDashboardApi(
      AdminDashboardSummary.fromJson(<String, dynamic>{
        'asOfDate': '2026-12-21',
        'currentMonth': '2026-12',
        'activeEmployees': 12,
        'archivedEmployees': 1,
        'enabledAccounts': 10,
        'attendanceToday': <String, int>{
          'PRESENT': 8,
          'ABSENT': 1,
          'PAID_LEAVE': 1,
          'HALF_DAY': 0,
        },
      }),
      AdminDashboardActivityFeed.fromJson(<String, dynamic>{
        'limit': 20,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'event-1',
            'action': 'EMPLOYEE_UPDATED',
            'entityType': 'EMPLOYEE',
            'entityId': 'entity-12345678',
            'actor': 'admin.user',
            'reason': 'Contact details corrected',
            'occurredAt': '2026-12-21T08:30:00Z',
          },
        ],
      }),
    );
    final locale = AppLocaleController();

    await tester.pumpWidget(
      MaterialApp(
        home: AppLocaleScope(
          controller: locale,
          child: AdminDashboardPage(api: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Recent activity'), 300);
    expect(find.text('Recent activity'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('EMPLOYEE UPDATED'), 300);
    expect(find.text('EMPLOYEE UPDATED'), findsOneWidget);
    expect(find.textContaining('EMPLOYEE · entity-1'), findsOneWidget);
    expect(find.textContaining('admin.user'), findsOneWidget);
    expect(find.textContaining('Contact details corrected'), findsOneWidget);

    api.close();
    locale.dispose();
  });
}
