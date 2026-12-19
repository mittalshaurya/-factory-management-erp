import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses each attendance status from the backend contract', () {
    expect(AttendanceStatus.fromApi('PRESENT'), AttendanceStatus.present);
    expect(AttendanceStatus.fromApi('ABSENT'), AttendanceStatus.absent);
    expect(AttendanceStatus.fromApi('PAID_LEAVE'), AttendanceStatus.paidLeave);
    expect(AttendanceStatus.fromApi('HALF_DAY'), AttendanceStatus.halfDay);
    expect(AttendanceStatus.halfDay.apiValue, 'HALF_DAY');
    expect(() => AttendanceStatus.fromApi('UNKNOWN'), throwsFormatException);
  });

  test('parses attendance record and audit actors', () {
    final record = AttendanceRecord.fromJson(<String, dynamic>{
      'id': 'attendance-1',
      'employeeId': 'employee-1',
      'employeeCode': 'EMP-0001',
      'employeeName': 'Test Employee',
      'attendanceDate': '2026-12-18',
      'status': 'PAID_LEAVE',
      'note': 'Approved leave',
      'recordedBy': 'admin',
      'updatedBy': 'supervisor',
    });
    expect(record.status, AttendanceStatus.paidLeave);
    expect(record.attendanceDate, DateTime(2026, 12, 18));
    expect(record.updatedBy, 'supervisor');
  });

  test('parses effective-dated wage history', () {
    final rate = EmployeeDailyRate.fromJson(<String, dynamic>{
      'id': 'rate-1',
      'dailyRate': 750.50,
      'effectiveFrom': '2026-01-01',
      'effectiveTo': '2026-06-30',
    });
    expect(rate.dailyRate, 750.5);
    expect(rate.effectiveFrom, DateTime(2026, 1, 1));
    expect(rate.effectiveTo, DateTime(2026, 6, 30));
  });

  test('parses wage preview month, counts and amount', () {
    final preview = WagePreview.fromJson(<String, dynamic>{
      'month': '2026-12',
      'presentDays': 20,
      'paidLeaveDays': 1,
      'halfDays': 2,
      'absentDays': 1,
      'totalAmount': 15225.00,
    });
    expect(preview.month, DateTime(2026, 12, 1));
    expect(preview.totalAmount, 15225);
    expect(preview.halfDays, 2);
  });

  test('parses Admin dashboard attendance counts with zero defaults', () {
    final summary = AdminDashboardSummary.fromJson(<String, dynamic>{
      'asOfDate': '2026-12-19',
      'currentMonth': '2026-12',
      'activeEmployees': 42,
      'archivedEmployees': 3,
      'enabledAccounts': 38,
      'attendanceToday': <String, int>{'PRESENT': 30, 'ABSENT': 4},
    });
    expect(summary.activeEmployees, 42);
    expect(summary.attendanceToday[AttendanceStatus.present], 30);
    expect(summary.attendanceToday[AttendanceStatus.paidLeave], 0);
  });
}
