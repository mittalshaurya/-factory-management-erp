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
