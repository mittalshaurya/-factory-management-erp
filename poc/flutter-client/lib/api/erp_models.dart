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


class UnitOfMeasure {
  const UnitOfMeasure({
    required this.id,
    required this.code,
    required this.name,
    required this.decimalPlaces,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final int decimalPlaces;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory UnitOfMeasure.fromJson(Map<String, dynamic> json) => UnitOfMeasure(
    id: _requiredString(json, 'id'),
    code: _requiredString(json, 'code'),
    name: _requiredString(json, 'name'),
    decimalPlaces: _intValue(json['decimalPlaces']),
    active: json['active'] == true,
    createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
    updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
  );
}

class ItemMaster {
  const ItemMaster({
    required this.id,
    required this.code,
    required this.name,
    required this.baseUnitId,
    required this.baseUnitCode,
    required this.baseUnitName,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.category,
    this.specificationNotes,
  });

  final String id;
  final String code;
  final String name;
  final String? category;
  final String baseUnitId;
  final String baseUnitCode;
  final String baseUnitName;
  final String? specificationNotes;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ItemMaster.fromJson(Map<String, dynamic> json) => ItemMaster(
    id: _requiredString(json, 'id'),
    code: _requiredString(json, 'code'),
    name: _requiredString(json, 'name'),
    category: json['category'] as String?,
    baseUnitId: _requiredString(json, 'baseUnitId'),
    baseUnitCode: _requiredString(json, 'baseUnitCode'),
    baseUnitName: _requiredString(json, 'baseUnitName'),
    specificationNotes: json['specificationNotes'] as String?,
    active: json['active'] == true,
    createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
    updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
  );
}

class ItemUnitConversion {
  const ItemUnitConversion({
    required this.id,
    required this.itemId,
    required this.unitId,
    required this.unitCode,
    required this.unitName,
    required this.factorToBase,
    required this.baseUnit,
    required this.createdAt,
  });

  final String id;
  final String itemId;
  final String unitId;
  final String unitCode;
  final String unitName;
  final double factorToBase;
  final bool baseUnit;
  final DateTime createdAt;

  factory ItemUnitConversion.fromJson(Map<String, dynamic> json) {
    final Object? rawFactor = json['factorToBase'];
    final double? factor = rawFactor is num
        ? rawFactor.toDouble()
        : double.tryParse(rawFactor?.toString() ?? '');
    if (factor == null) {
      throw const FormatException('The item conversion response has no valid factor.');
    }
    return ItemUnitConversion(
      id: _requiredString(json, 'id'),
      itemId: _requiredString(json, 'itemId'),
      unitId: _requiredString(json, 'unitId'),
      unitCode: _requiredString(json, 'unitCode'),
      unitName: _requiredString(json, 'unitName'),
      factorToBase: factor,
      baseUnit: json['baseUnit'] == true,
      createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
    );
  }
}

class StorageLocation {
  const StorageLocation({
    required this.id,
    required this.code,
    required this.name,
    required this.locationType,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.parentId,
    this.parentCode,
    this.description,
  });

  final String id;
  final String code;
  final String name;
  final String locationType;
  final String? parentId;
  final String? parentCode;
  final String? description;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory StorageLocation.fromJson(Map<String, dynamic> json) => StorageLocation(
    id: _requiredString(json, 'id'),
    code: _requiredString(json, 'code'),
    name: _requiredString(json, 'name'),
    locationType: _requiredString(json, 'locationType'),
    parentId: json['parentId'] as String?,
    parentCode: json['parentCode'] as String?,
    description: json['description'] as String?,
    active: json['active'] == true,
    createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
    updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
  );
}


class WarehouseStockBalance {
  const WarehouseStockBalance({
    required this.itemId,
    required this.locationId,
    required this.onHandBase,
    required this.reservedBase,
    required this.availableBase,
  });
  final String itemId;
  final String locationId;
  final double onHandBase;
  final double reservedBase;
  final double availableBase;

  factory WarehouseStockBalance.fromJson(Map<String, dynamic> json) => WarehouseStockBalance(
    itemId: _requiredString(json, 'itemId'),
    locationId: _requiredString(json, 'locationId'),
    onHandBase: _doubleValue(json['onHandBase']),
    reservedBase: _doubleValue(json['reservedBase']),
    availableBase: _doubleValue(json['availableBase']),
  );
}

class WarehouseStockMovement {
  const WarehouseStockMovement({
    required this.id,
    required this.itemId,
    required this.movementType,
    required this.quantityBase,
    required this.idempotencyKey,
    required this.occurredAt,
    this.reelId,
    this.sourceLocationId,
    this.destinationLocationId,
    this.sourceType,
    this.sourceId,
    this.reason,
  });
  final String id;
  final String itemId;
  final String? reelId;
  final String movementType;
  final double quantityBase;
  final String? sourceLocationId;
  final String? destinationLocationId;
  final String? sourceType;
  final String? sourceId;
  final String idempotencyKey;
  final String? reason;
  final DateTime occurredAt;

  factory WarehouseStockMovement.fromJson(Map<String, dynamic> json) => WarehouseStockMovement(
    id: _requiredString(json, 'id'),
    itemId: _requiredString(json, 'itemId'),
    reelId: json['reelId'] as String?,
    movementType: _requiredString(json, 'movementType'),
    quantityBase: _doubleValue(json['quantityBase']),
    sourceLocationId: json['sourceLocationId'] as String?,
    destinationLocationId: json['destinationLocationId'] as String?,
    sourceType: json['sourceType'] as String?,
    sourceId: json['sourceId'] as String?,
    idempotencyKey: _requiredString(json, 'idempotencyKey'),
    reason: json['reason'] as String?,
    occurredAt: DateTime.parse(_requiredString(json, 'occurredAt')),
  );
}

class WarehouseReservation {
  const WarehouseReservation({
    required this.id,
    required this.itemId,
    required this.locationId,
    required this.quantityBase,
    required this.status,
    required this.sourceType,
    required this.sourceId,
    this.reelId,
  });
  final String id;
  final String itemId;
  final String? reelId;
  final String locationId;
  final double quantityBase;
  final String status;
  final String sourceType;
  final String sourceId;

  factory WarehouseReservation.fromJson(Map<String, dynamic> json) => WarehouseReservation(
    id: _requiredString(json, 'id'),
    itemId: _requiredString(json, 'itemId'),
    reelId: json['reelId'] as String?,
    locationId: _requiredString(json, 'locationId'),
    quantityBase: _doubleValue(json['quantityBase']),
    status: _requiredString(json, 'status'),
    sourceType: _requiredString(json, 'sourceType'),
    sourceId: _requiredString(json, 'sourceId'),
  );
}

class WarehouseStocktake {
  const WarehouseStocktake({
    required this.id,
    required this.stocktakeDate,
    required this.status,
    required this.lines,
  });
  final String id;
  final DateTime stocktakeDate;
  final String status;
  final List<WarehouseStocktakeLine> lines;

  factory WarehouseStocktake.fromJson(Map<String, dynamic> json) => WarehouseStocktake(
    id: _requiredString(json, 'id'),
    stocktakeDate: DateTime.parse(_requiredString(json, 'stocktakeDate')),
    status: _requiredString(json, 'status'),
    lines: (json['lines'] as List<dynamic>? ?? const <dynamic>[])
        .map((value) => WarehouseStocktakeLine.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false),
  );
}

class WarehouseStocktakeLine {
  const WarehouseStocktakeLine({
    required this.id,
    required this.itemId,
    required this.locationId,
    required this.bookQuantityBase,
    required this.physicalQuantityBase,
    required this.varianceBase,
    this.reelId,
  });
  final String id;
  final String itemId;
  final String locationId;
  final String? reelId;
  final double bookQuantityBase;
  final double physicalQuantityBase;
  final double varianceBase;

  factory WarehouseStocktakeLine.fromJson(Map<String, dynamic> json) => WarehouseStocktakeLine(
    id: _requiredString(json, 'id'),
    itemId: _requiredString(json, 'itemId'),
    locationId: _requiredString(json, 'locationId'),
    reelId: json['reelId'] as String?,
    bookQuantityBase: _doubleValue(json['bookQuantityBase']),
    physicalQuantityBase: _doubleValue(json['physicalQuantityBase']),
    varianceBase: _doubleValue(json['varianceBase']),
  );
}

double _doubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
