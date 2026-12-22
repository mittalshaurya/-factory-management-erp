class AccountSummary {
  const AccountSummary({required this.accountId, required this.employeeId, required this.username, required this.role, required this.permissions, required this.passwordChangeRequired});
  final String accountId;
  final String? employeeId;
  final String username;
  final String role;
  final List<String> permissions;
  final bool passwordChangeRequired;
  bool hasPermission(String code) => permissions.contains(code);
  factory AccountSummary.fromJson(Map<String, dynamic> json) => AccountSummary(
    accountId: _requiredString(json, 'accountId'),
    employeeId: json['employeeId'] as String?,
    username: _requiredString(json, 'username'),
    role: _requiredString(json, 'role'),
    permissions: (json['permissions'] as List<dynamic>? ?? const <dynamic>[]).map((v) => v.toString()).toList(growable: false),
    passwordChangeRequired: json['passwordChangeRequired'] == true,
  );
}

class EmployeeProfile {
  const EmployeeProfile({required this.id, required this.employeeCode, required this.fullName, required this.designation, required this.departmentCode, required this.departmentName, required this.joiningDate, required this.employmentStatus, this.address, this.phone, this.email, this.currentDailyWage});
  final String id;
  final String employeeCode;
  final String fullName;
  final String designation;
  final String departmentCode;
  final String departmentName;
  final DateTime joiningDate;
  final String employmentStatus;
  final String? address;
  final String? phone;
  final String? email;
  final double? currentDailyWage;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) {
    final Object? wage = json['currentDailyWage'];
    return EmployeeProfile(
      id: _requiredString(json, 'id'),
      employeeCode: _requiredString(json, 'employeeCode'),
      fullName: _requiredString(json, 'fullName'),
      designation: _requiredString(json, 'designation'),
      departmentCode: _requiredString(json, 'departmentCode'),
      departmentName: _requiredString(json, 'departmentName'),
      joiningDate: DateTime.parse(_requiredString(json, 'joiningDate')),
      employmentStatus: _requiredString(json, 'employmentStatus'),
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      currentDailyWage: wage == null ? null : wage is num ? wage.toDouble() : double.tryParse(wage.toString()),
    );
  }
}

String _requiredString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('The API response is missing "$key".');
}


class DepartmentOption {
  const DepartmentOption({required this.id, required this.code, required this.name});
  final String id;
  final String code;
  final String name;

  factory DepartmentOption.fromJson(Map<String, dynamic> json) => DepartmentOption(
    id: _requiredString(json, 'id'),
    code: _requiredString(json, 'code'),
    name: _requiredString(json, 'name'),
  );
}

class AccountView {
  const AccountView({required this.id, required this.employeeId, required this.username, required this.roleCode, required this.enabled, required this.passwordChangeRequired, this.employeeCode, this.lastLoginAt});
  final String id;
  final String? employeeId;
  final String? employeeCode;
  final String username;
  final String roleCode;
  final bool enabled;
  final bool passwordChangeRequired;
  final DateTime? lastLoginAt;

  factory AccountView.fromJson(Map<String, dynamic> json) => AccountView(
    id: _requiredString(json, 'id'),
    employeeId: json['employeeId'] as String?,
    employeeCode: json['employeeCode'] as String?,
    username: _requiredString(json, 'username'),
    roleCode: _requiredString(json, 'roleCode'),
    enabled: json['enabled'] == true,
    passwordChangeRequired: json['passwordChangeRequired'] == true,
    lastLoginAt: json['lastLoginAt'] == null ? null : DateTime.parse(json['lastLoginAt'].toString()),
  );
}

class EmployeeQr {
  const EmployeeQr({required this.id, required this.employeeId, required this.qrPayload, this.createdAt});
  final String id;
  final String employeeId;
  final String qrPayload;
  final DateTime? createdAt;

  factory EmployeeQr.fromJson(Map<String, dynamic> json) => EmployeeQr(
    id: _requiredString(json, 'id'),
    employeeId: _requiredString(json, 'employeeId'),
    qrPayload: _requiredString(json, 'qrPayload'),
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
  );
}


enum AttendanceStatus {
  present,
  absent,
  paidLeave,
  halfDay;

  String get apiValue {
    switch (this) {
      case AttendanceStatus.present: return 'PRESENT';
      case AttendanceStatus.absent: return 'ABSENT';
      case AttendanceStatus.paidLeave: return 'PAID_LEAVE';
      case AttendanceStatus.halfDay: return 'HALF_DAY';
    }
  }

  String get label {
    switch (this) {
      case AttendanceStatus.present: return 'Present';
      case AttendanceStatus.absent: return 'Absent';
      case AttendanceStatus.paidLeave: return 'Paid leave';
      case AttendanceStatus.halfDay: return 'Half day';
    }
  }

  static AttendanceStatus fromApi(Object? value) {
    switch (value?.toString()) {
      case 'PRESENT': return AttendanceStatus.present;
      case 'ABSENT': return AttendanceStatus.absent;
      case 'PAID_LEAVE': return AttendanceStatus.paidLeave;
      case 'HALF_DAY': return AttendanceStatus.halfDay;
      default: throw FormatException('Unknown attendance status: $value');
    }
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    required this.attendanceDate,
    required this.status,
    required this.recordedBy,
    required this.updatedBy,
    this.note,
  });

  final String id;
  final String employeeId;
  final String employeeCode;
  final String employeeName;
  final DateTime attendanceDate;
  final AttendanceStatus status;
  final String? note;
  final String recordedBy;
  final String updatedBy;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
    id: _requiredString(json, 'id'),
    employeeId: _requiredString(json, 'employeeId'),
    employeeCode: _requiredString(json, 'employeeCode'),
    employeeName: _requiredString(json, 'employeeName'),
    attendanceDate: DateTime.parse(_requiredString(json, 'attendanceDate')),
    status: AttendanceStatus.fromApi(json['status']),
    note: json['note'] as String?,
    recordedBy: _requiredString(json, 'recordedBy'),
    updatedBy: _requiredString(json, 'updatedBy'),
  );
}

class EmployeeDailyRate {
  const EmployeeDailyRate({
    required this.id,
    required this.dailyRate,
    required this.effectiveFrom,
    this.effectiveTo,
  });

  final String id;
  final double dailyRate;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;

  factory EmployeeDailyRate.fromJson(Map<String, dynamic> json) {
    final Object? amount = json['dailyRate'];
    final double? parsedAmount = amount is num ? amount.toDouble() : double.tryParse(amount?.toString() ?? '');
    if (parsedAmount == null) throw const FormatException('The daily-rate response has no valid amount.');
    return EmployeeDailyRate(
      id: _requiredString(json, 'id'),
      dailyRate: parsedAmount,
      effectiveFrom: DateTime.parse(_requiredString(json, 'effectiveFrom')),
      effectiveTo: json['effectiveTo'] == null ? null : DateTime.parse(json['effectiveTo'].toString()),
    );
  }
}

class WagePreview {
  const WagePreview({
    required this.month,
    required this.presentDays,
    required this.paidLeaveDays,
    required this.halfDays,
    required this.absentDays,
    required this.totalAmount,
  });

  final DateTime month;
  final int presentDays;
  final int paidLeaveDays;
  final int halfDays;
  final int absentDays;
  final double totalAmount;

  factory WagePreview.fromJson(Map<String, dynamic> json) {
    final Object? amount = json['totalAmount'];
    final double? parsedAmount = amount is num ? amount.toDouble() : double.tryParse(amount?.toString() ?? '');
    if (parsedAmount == null) throw const FormatException('The wage-preview response has no valid total.');
    return WagePreview(
      month: DateTime.parse('${_requiredString(json, 'month')}-01'),
      presentDays: _intValue(json['presentDays']),
      paidLeaveDays: _intValue(json['paidLeaveDays']),
      halfDays: _intValue(json['halfDays']),
      absentDays: _intValue(json['absentDays']),
      totalAmount: parsedAmount,
    );
  }
}

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.asOfDate,
    required this.currentMonth,
    required this.activeEmployees,
    required this.archivedEmployees,
    required this.enabledAccounts,
    required this.attendanceToday,
  });

  final DateTime asOfDate;
  final DateTime currentMonth;
  final int activeEmployees;
  final int archivedEmployees;
  final int enabledAccounts;
  final Map<AttendanceStatus, int> attendanceToday;

  factory AdminDashboardSummary.fromJson(Map<String, dynamic> json) {
    final Object? rawCounts = json['attendanceToday'];
    final Map<AttendanceStatus, int> counts = <AttendanceStatus, int>{};
    if (rawCounts is Map) {
      for (final MapEntry<dynamic, dynamic> entry in rawCounts.entries) {
        final AttendanceStatus status = AttendanceStatus.fromApi(entry.key);
        counts[status] = _intValue(entry.value);
      }
    }
    for (final status in AttendanceStatus.values) {
      counts.putIfAbsent(status, () => 0);
    }
    return AdminDashboardSummary(
      asOfDate: DateTime.parse(_requiredString(json, 'asOfDate')),
      currentMonth: DateTime.parse('${_requiredString(json, 'currentMonth')}-01'),
      activeEmployees: _intValue(json['activeEmployees']),
      archivedEmployees: _intValue(json['archivedEmployees']),
      enabledAccounts: _intValue(json['enabledAccounts']),
      attendanceToday: Map<AttendanceStatus, int>.unmodifiable(counts),
    );
  }
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}


class AdminDashboardActivity {
  const AdminDashboardActivity({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.occurredAt,
    this.actor,
    this.reason,
  });

  final String id;
  final String action;
  final String entityType;
  final String entityId;
  final String? actor;
  final String? reason;
  final DateTime occurredAt;

  factory AdminDashboardActivity.fromJson(Map<String, dynamic> json) => AdminDashboardActivity(
    id: _requiredString(json, 'id'),
    action: _requiredString(json, 'action'),
    entityType: _requiredString(json, 'entityType'),
    entityId: _requiredString(json, 'entityId'),
    actor: json['actor'] as String?,
    reason: json['reason'] as String?,
    occurredAt: DateTime.parse(_requiredString(json, 'occurredAt')),
  );
}

class AdminDashboardActivityFeed {
  const AdminDashboardActivityFeed({required this.limit, required this.items});

  final int limit;
  final List<AdminDashboardActivity> items;

  factory AdminDashboardActivityFeed.fromJson(Map<String, dynamic> json) {
    final Object? rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('The Admin activity response has no valid items list.');
    }
    return AdminDashboardActivityFeed(
      limit: _intValue(json['limit']),
      items: rawItems
          .map((value) => AdminDashboardActivity.fromJson(Map<String, dynamic>.from(value as Map)))
          .toList(growable: false),
    );
  }
}


class AdminAuditSearchPage {
  const AdminAuditSearchPage({
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
    required this.items,
  });

  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasNext;
  final List<AdminDashboardActivity> items;

  factory AdminAuditSearchPage.fromJson(Map<String, dynamic> json) {
    final Object? rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('The Admin audit response has no valid items list.');
    }
    return AdminAuditSearchPage(
      page: _intValue(json['page']),
      size: _intValue(json['size']),
      totalElements: _intValue(json['totalElements']),
      totalPages: _intValue(json['totalPages']),
      hasNext: json['hasNext'] == true,
      items: rawItems
          .map((value) => AdminDashboardActivity.fromJson(Map<String, dynamic>.from(value as Map)))
          .toList(growable: false),
    );
  }
}
