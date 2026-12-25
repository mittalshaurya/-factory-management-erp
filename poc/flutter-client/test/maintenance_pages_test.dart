import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/screens/maintenance_pages.dart';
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

class _MaintenanceApi extends ErpApiClient {
  _MaintenanceApi({required this.breakdowns}) : super(secureStore: _MemoryStore());
  final List<MaintenanceBreakdownView> breakdowns;

  @override
  Future<List<MaintenanceBreakdownView>> listMaintenanceBreakdowns({
    String? status,
    String? machineReference,
  }) async => breakdowns;
}

void main() {
  testWidgets('Maintenance page shows breakdown status and problem history', (tester) async {
    final api = _MaintenanceApi(breakdowns: <MaintenanceBreakdownView>[
      MaintenanceBreakdownView(
        id: 'breakdown-1',
        machineReference: 'CORRUGATOR-01',
        problemDescription: 'Main drive vibration',
        reportedByAccountId: 'account-1',
        status: 'IN_PROGRESS',
        reportedAt: DateTime.parse('2026-12-25T08:00:00Z'),
        assignedTechnicianEmployeeId: 'employee-1',
      ),
    ]);
    addTearDown(api.close);

    await tester.pumpWidget(MaterialApp(
      home: MaintenanceHomePage(
        api: api,
        permissions: <String>{'maintenance:read', 'maintenance:work'},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Maintenance Management'), findsOneWidget);
    expect(find.text('CORRUGATOR-01'), findsOneWidget);
    expect(find.text('Main drive vibration'), findsOneWidget);
    expect(find.text('IN_PROGRESS'), findsOneWidget);
    expect(find.text('Machine test'), findsOneWidget);
    expect(find.text('Spare parts'), findsOneWidget);
  });
}
