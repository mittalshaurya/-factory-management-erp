import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses authenticated account and permission list', () {
    final account = AccountSummary.fromJson(<String, dynamic>{
      'accountId': 'account-1',
      'employeeId': 'employee-1',
      'username': 'operator.1',
      'role': 'EMPLOYEE',
      'permissions': <String>['employee:self'],
      'passwordChangeRequired': false,
    });
    expect(account.username, 'operator.1');
    expect(account.role, 'EMPLOYEE');
    expect(account.hasPermission('employee:self'), isTrue);
    expect(account.hasPermission('employee:read'), isFalse);
    expect(account.passwordChangeRequired, isFalse);
  });

  test('parses employee profile and decimal daily wage', () {
    final employee = EmployeeProfile.fromJson(<String, dynamic>{
      'id': 'employee-1',
      'employeeCode': 'EMP-0001',
      'fullName': 'Sample Operator',
      'address': 'Factory housing',
      'phone': '0000000000',
      'email': 'operator@example.invalid',
      'designation': 'Operator',
      'departmentCode': 'PRODUCTION',
      'departmentName': 'Production',
      'joiningDate': '2025-04-01',
      'employmentStatus': 'ACTIVE',
      'currentDailyWage': 725.50,
    });
    expect(employee.employeeCode, 'EMP-0001');
    expect(employee.joiningDate, DateTime(2025, 4, 1));
    expect(employee.currentDailyWage, 725.5);
  });

  test('parses department, account access state and QR payload', () {
    final department = DepartmentOption.fromJson(<String, dynamic>{
      'id': 'department-1',
      'code': 'PRODUCTION',
      'name': 'Production',
    });
    final account = AccountView.fromJson(<String, dynamic>{
      'id': 'account-2',
      'employeeId': 'employee-2',
      'employeeCode': 'EMP-0002',
      'username': 'operator.2',
      'roleCode': 'EMPLOYEE',
      'enabled': false,
      'passwordChangeRequired': true,
      'lastLoginAt': '2026-12-18T09:00:00Z',
    });
    final qr = EmployeeQr.fromJson(<String, dynamic>{
      'id': 'qr-1',
      'employeeId': 'employee-2',
      'qrPayload': 'opaque-test-value',
      'createdAt': '2026-12-18T09:30:00Z',
    });

    expect(department.code, 'PRODUCTION');
    expect(account.enabled, isFalse);
    expect(account.passwordChangeRequired, isTrue);
    expect(account.lastLoginAt, isA<DateTime>());
    expect(qr.employeeId, 'employee-2');
    expect(qr.qrPayload, 'opaque-test-value');
  });

  test('parses safe Admin dashboard activity without audit snapshots', () {
    final feed = AdminDashboardActivityFeed.fromJson(<String, dynamic>{
      'limit': 20,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'event-1',
          'action': 'EMPLOYEE_UPDATED',
          'entityType': 'EMPLOYEE',
          'entityId': 'entity-12345678',
          'actor': 'admin.user',
          'reason': 'Profile correction',
          'occurredAt': '2026-12-21T08:30:00Z',
          // The API must not send these to the activity feed. Extra fields are ignored
          // defensively by the client model even if a server regression occurs.
          'beforeData': <String, dynamic>{'phone': 'private'},
          'afterData': <String, dynamic>{'phone': 'private'},
        },
      ],
    });

    expect(feed.limit, 20);
    expect(feed.items, hasLength(1));
    expect(feed.items.single.action, 'EMPLOYEE_UPDATED');
    expect(feed.items.single.entityType, 'EMPLOYEE');
    expect(feed.items.single.entityId, 'entity-12345678');
    expect(feed.items.single.actor, 'admin.user');
    expect(feed.items.single.reason, 'Profile correction');
    expect(feed.items.single.occurredAt.toUtc(), DateTime.utc(2026, 12, 21, 8, 30));
  });

  test('rejects an invalid Admin activity payload', () {
    expect(
      () => AdminDashboardActivityFeed.fromJson(<String, dynamic>{'limit': 20}),
      throwsA(isA<FormatException>()),
    );
  });

}
