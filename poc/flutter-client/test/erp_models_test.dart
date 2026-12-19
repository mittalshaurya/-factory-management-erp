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
}
