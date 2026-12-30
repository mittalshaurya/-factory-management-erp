import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factory_employee_client_poc/api/erp_api_client.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:factory_employee_client_poc/screens/maintenance_pages.dart';

class _MachineRegistryApi extends ErpApiClient {
  _MachineRegistryApi() : super(httpClientFactory: HttpClient.new);
}

void main() {
  final now = DateTime.utc(2026, 12, 26);
  final machine = MachineView(
    id: 'machine-1',
    machineCode: 'CORR-01',
    name: 'Corrugator 01',
    machineType: 'PRODUCTION',
    manufacturer: 'Factory OEM',
    modelNumber: 'C-100',
    serialNumber: 'SN-001',
    specificationNotes: 'Main corrugation line',
    installationDate: DateTime.utc(2024, 1, 1),
    locationDescription: 'Production hall',
    active: true,
    qrPayload: 'b5f6b2d7-16f8-4e31-a342-91d0d9ab12ef',
    createdAt: now,
    updatedAt: now,
  );

  final record = MaintenanceMachineRecordView(
    machine: machine,
    breakdownHistory: <MaintenanceBreakdownHistoryView>[
      MaintenanceBreakdownHistoryView(
        id: 'breakdown-1',
        machineReference: 'CORR-01',
        problemDescription: 'Hydraulic pressure leak',
        status: 'CLOSED',
        reportedAt: now,
        repairStartedAt: now,
        closedAt: now,
        events: <MaintenanceBreakdownHistoryEventView>[
          MaintenanceBreakdownHistoryEventView(
            eventType: 'REPAIR_STARTED', actorAccountId: 'technician-1',
            occurredAt: now, note: 'Repair work started'),
          MaintenanceBreakdownHistoryEventView(
            eventType: 'MACHINE_TEST_PASSED', actorAccountId: 'technician-1',
            occurredAt: now, note: 'Machine tested successfully'),
        ],
      ),
    ],
    schedules: <MaintenancePreventiveScheduleView>[
      MaintenancePreventiveScheduleView(
        id: 'schedule-1',
        machineId: machine.id,
        title: 'Hydraulic inspection',
        instructions: 'Check pressure and hoses',
        intervalDays: 30,
        nextDueDate: DateTime.utc(2027, 1, 25),
        active: true,
        createdAt: now,
        updatedAt: now,
      ),
    ],
    inspections: <MaintenancePreventiveInspectionView>[
      MaintenancePreventiveInspectionView(
        id: 'inspection-1',
        scheduleId: 'schedule-1',
        machineId: machine.id,
        dueDateSnapshot: DateTime.utc(2026, 12, 20),
        performedByAccountId: 'technician-1',
        performedAt: now,
        result: 'PASS',
        notes: 'Pressure normal',
      ),
    ],
  );

  testWidgets('machine record displays permanent QR, repair history and preventive schedule',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MaintenanceMachineRecordPage(
        api: _MachineRegistryApi(),
        permissions: const <String>{},
        initialRecord: record,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Corrugator 01'), findsOneWidget);
    expect(find.text('CORR-01'), findsOneWidget);
    expect(find.text('Hydraulic pressure leak'), findsOneWidget);
    expect(find.text('Hydraulic inspection'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Pressure normal').first, 240,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Pressure normal'), findsOneWidget);
    expect(find.text('Record inspection'), findsNothing);
    expect(find.text('Add schedule'), findsNothing);
  });

  testWidgets('Admin schedule permission reveals schedule management controls',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MaintenanceMachineRecordPage(
        api: _MachineRegistryApi(),
        permissions: const <String>{'maintenance:schedule:manage'},
        initialRecord: record,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add schedule'), findsOneWidget);
    expect(find.text('Edit schedule'), findsOneWidget);
    expect(find.text('Record inspection'), findsNothing);
  });

  test('machine model retains immutable QR payload and master identity', () {
    final parsed = MachineView.fromJson(<String, dynamic>{
      'id': 'machine-1',
      'machineCode': 'CORR-01',
      'name': 'Corrugator 01',
      'machineType': 'PRODUCTION',
      'active': true,
      'qrPayload': machine.qrPayload,
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
    });

    expect(parsed.machineCode, 'CORR-01');
    expect(parsed.qrPayload, machine.qrPayload);
    expect(parsed.active, isTrue);
  });
}
