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
}
