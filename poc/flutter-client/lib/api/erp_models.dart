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

class AccountRoleOption {
  const AccountRoleOption({required this.code, required this.name});
  final String code, name;
  factory AccountRoleOption.fromJson(Map<String, dynamic> json) => AccountRoleOption(
    code: _requiredString(json, 'code'), name: _requiredString(json, 'name'));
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

class MachineView {
  const MachineView({
    required this.id, required this.machineCode, required this.name, required this.machineType,
    required this.active, required this.qrPayload, required this.createdAt, required this.updatedAt,
    this.manufacturer, this.modelNumber, this.serialNumber, this.specificationNotes,
    this.installationDate, this.locationDescription,
  });

  final String id, machineCode, name, machineType, qrPayload;
  final bool active;
  final String? manufacturer, modelNumber, serialNumber, specificationNotes, locationDescription;
  final DateTime? installationDate;
  final DateTime createdAt, updatedAt;

  factory MachineView.fromJson(Map<String, dynamic> json) => MachineView(
    id: _requiredString(json, 'id'),
    machineCode: _requiredString(json, 'machineCode'),
    name: _requiredString(json, 'name'),
    machineType: _requiredString(json, 'machineType'),
    manufacturer: json['manufacturer'] as String?,
    modelNumber: json['modelNumber'] as String?,
    serialNumber: json['serialNumber'] as String?,
    specificationNotes: json['specificationNotes'] as String?,
    installationDate: json['installationDate'] == null ? null : DateTime.parse(json['installationDate'].toString()),
    locationDescription: json['locationDescription'] as String?,
    active: json['active'] == true,
    qrPayload: _requiredString(json, 'qrPayload'),
    createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
    updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
  );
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
    this.itemType,
    this.specificationNotes,
  });

  final String id;
  final String code;
  final String name;
  final String? category;
  final String? itemType;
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
    itemType: json['itemType'] as String?,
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




class PurchaseSupplier {
  const PurchaseSupplier({
    required this.id, required this.code, required this.name, required this.active,
    this.contactPerson, this.phone, this.email, this.address, this.notes,
    this.createdAt, this.updatedAt,
  });
  final String id;
  final String code;
  final String name;
  final bool active;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? address;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PurchaseSupplier.fromJson(Map<String, dynamic> json) => PurchaseSupplier(
    id: _requiredString(json, 'id'),
    code: _requiredString(json, 'code'),
    name: _requiredString(json, 'name'),
    active: json['active'] == true,
    contactPerson: json['contactPerson'] as String?,
    phone: json['phone'] as String?,
    email: json['email'] as String?,
    address: json['address'] as String?,
    notes: json['notes'] as String?,
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
    updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'].toString()),
  );
}



class PurchaseOrder {
  const PurchaseOrder({
    required this.id, required this.orderNumber, required this.supplierId,
    required this.supplierCode, required this.supplierName, required this.orderDate,
    required this.lines, this.expectedDeliveryDate, this.notes, this.createdAt,
    this.updatedAt, this.version = 0,
  });
  final String id;
  final String orderNumber;
  final String supplierId;
  final String supplierCode;
  final String supplierName;
  final DateTime orderDate;
  final DateTime? expectedDeliveryDate;
  final String? notes;
  final List<PurchaseOrderLine> lines;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int version;

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) => PurchaseOrder(
    id: _requiredString(json, 'id'),
    orderNumber: _requiredString(json, 'orderNumber'),
    supplierId: _requiredString(json, 'supplierId'),
    supplierCode: _requiredString(json, 'supplierCode'),
    supplierName: _requiredString(json, 'supplierName'),
    orderDate: DateTime.parse(_requiredString(json, 'orderDate')),
    expectedDeliveryDate: json['expectedDeliveryDate'] == null
        ? null : DateTime.parse(json['expectedDeliveryDate'].toString()),
    notes: json['notes'] as String?,
    lines: (json['lines'] as List<dynamic>? ?? const <dynamic>[])
        .map((v) => PurchaseOrderLine.fromJson(Map<String, dynamic>.from(v as Map)))
        .toList(growable: false),
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
    updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'].toString()),
    version: _intValue(json['version']),
  );
}



class PurchaseOrderLine {
  const PurchaseOrderLine({
    required this.id, required this.lineNumber, required this.category,
    required this.description, required this.unitId, required this.unitCode,
    required this.unitName, required this.orderedQuantity,
    required this.receivedQuantity, required this.outstandingQuantity,
    required this.overReceived, this.itemId, this.itemCode, this.itemName,
  });
  final String id;
  final int lineNumber;
  final String category;
  final String? itemId;
  final String? itemCode;
  final String? itemName;
  final String description;
  final String unitId;
  final String unitCode;
  final String unitName;
  final String orderedQuantity;
  final String receivedQuantity;
  final String outstandingQuantity;
  final bool overReceived;

  factory PurchaseOrderLine.fromJson(Map<String, dynamic> json) => PurchaseOrderLine(
    id: _requiredString(json, 'id'),
    lineNumber: _intValue(json['lineNumber']),
    category: _requiredString(json, 'category'),
    itemId: json['itemId'] as String?,
    itemCode: json['itemCode'] as String?,
    itemName: json['itemName'] as String?,
    description: _requiredString(json, 'description'),
    unitId: _requiredString(json, 'unitId'),
    unitCode: _requiredString(json, 'unitCode'),
    unitName: _requiredString(json, 'unitName'),
    orderedQuantity: _purchaseDecimal(json['orderedQuantity']),
    receivedQuantity: _purchaseDecimal(json['receivedQuantity']),
    outstandingQuantity: _purchaseDecimal(json['outstandingQuantity']),
    overReceived: json['overReceived'] == true,
  );
}



class GoodsReceipt {
  const GoodsReceipt({
    required this.id, required this.receiptNumber, required this.purchaseOrderId,
    required this.purchaseOrderNumber, required this.receiptDate, required this.stage,
    required this.lines, this.supplierDocumentNumber, this.notes, this.createdAt,
  });
  final String id;
  final String receiptNumber;
  final String purchaseOrderId;
  final String purchaseOrderNumber;
  final DateTime receiptDate;
  final String stage;
  final String? supplierDocumentNumber;
  final String? notes;
  final List<GoodsReceiptLine> lines;
  final DateTime? createdAt;

  factory GoodsReceipt.fromJson(Map<String, dynamic> json) => GoodsReceipt(
    id: _requiredString(json, 'id'),
    receiptNumber: _requiredString(json, 'receiptNumber'),
    purchaseOrderId: _requiredString(json, 'purchaseOrderId'),
    purchaseOrderNumber: _requiredString(json, 'purchaseOrderNumber'),
    receiptDate: DateTime.parse(_requiredString(json, 'receiptDate')),
    stage: _requiredString(json, 'stage'),
    supplierDocumentNumber: json['supplierDocumentNumber'] as String?,
    notes: json['notes'] as String?,
    lines: (json['lines'] as List<dynamic>? ?? const <dynamic>[])
        .map((v) => GoodsReceiptLine.fromJson(Map<String, dynamic>.from(v as Map)))
        .toList(growable: false),
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
  );
}



class GoodsReceiptLine {
  const GoodsReceiptLine({
    required this.id, required this.purchaseOrderLineId, required this.lineNumber,
    required this.description, required this.unitCode, required this.receivedQuantity,
    required this.cumulativeReceivedQuantity, required this.outstandingQuantity,
    required this.overReceived,
  });
  final String id;
  final String purchaseOrderLineId;
  final int lineNumber;
  final String description;
  final String unitCode;
  final String receivedQuantity;
  final String cumulativeReceivedQuantity;
  final String outstandingQuantity;
  final bool overReceived;

  factory GoodsReceiptLine.fromJson(Map<String, dynamic> json) => GoodsReceiptLine(
    id: _requiredString(json, 'id'),
    purchaseOrderLineId: _requiredString(json, 'purchaseOrderLineId'),
    lineNumber: _intValue(json['lineNumber']),
    description: _requiredString(json, 'description'),
    unitCode: _requiredString(json, 'unitCode'),
    receivedQuantity: _purchaseDecimal(json['receivedQuantity']),
    cumulativeReceivedQuantity: _purchaseDecimal(json['cumulativeReceivedQuantity']),
    outstandingQuantity: _purchaseDecimal(json['outstandingQuantity']),
    overReceived: json['overReceived'] == true,
  );
}



String _purchaseDecimal(Object? value) => value == null ? '0' : value.toString();



class SalesCustomer {
  const SalesCustomer({
    required this.id,
    required this.name,
    required this.category,
    required this.active,
    required this.version,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String category;
  final bool active;
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SalesCustomer.fromJson(Map<String, dynamic> json) {
    final Object? activeValue = json['active'];
    final Object? versionValue = json['version'];
    if (activeValue is! bool) {
      throw const FormatException('The Sales customer response has an invalid active state.');
    }
    if (versionValue is! num) {
      throw const FormatException('The Sales customer response has an invalid version.');
    }
    return SalesCustomer(
      id: _requiredString(json, 'id'),
      name: _requiredString(json, 'name'),
      category: _requiredString(json, 'category'),
      active: activeValue,
      version: versionValue.toInt(),
      createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
      updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'].toString()),
    );
  }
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


class DispatchShipmentView {
  const DispatchShipmentView({
    required this.id, required this.dispatchReference, required this.salesDispatchRequestReference,
    required this.salesOrderReference, required this.customerReference, required this.productReference,
    required this.orderQuantity, required this.plannedShipmentQuantity, required this.status,
    required this.warehouseAllocatedQuantity, required this.actualLoadedQuantity,
    required this.finalBoxQualityResult, required this.finalBoxQualitySeverity,
    required this.vehicleQualityResult, required this.vehicleQualitySeverity,
    required this.transporterDeliveryStatus, this.warehouseAllocationReference,
    this.transporterReference, this.vehicleReference, this.driverReference,
    this.deliveryChallanReference, this.finalBoxQualityReference, this.vehicleQualityReference,
    this.warehouseReservationReleaseReference, this.loadingStartedAt, this.factoryExitAt,
    this.createdAt, this.updatedAt,
  });

  final String id, dispatchReference, salesDispatchRequestReference, salesOrderReference;
  final String customerReference, productReference, orderQuantity, plannedShipmentQuantity, status;
  final String warehouseAllocatedQuantity, actualLoadedQuantity;
  final String finalBoxQualityResult, finalBoxQualitySeverity, vehicleQualityResult, vehicleQualitySeverity;
  final String transporterDeliveryStatus;
  final String? warehouseAllocationReference, transporterReference, vehicleReference, driverReference;
  final String? deliveryChallanReference, finalBoxQualityReference, vehicleQualityReference;
  final String? warehouseReservationReleaseReference;
  final DateTime? loadingStartedAt, factoryExitAt, createdAt, updatedAt;

  factory DispatchShipmentView.fromJson(Map<String, dynamic> json) => DispatchShipmentView(
    id: _requiredString(json, 'id'),
    dispatchReference: _requiredString(json, 'dispatchReference'),
    salesDispatchRequestReference: _requiredString(json, 'salesDispatchRequestReference'),
    salesOrderReference: _requiredString(json, 'salesOrderReference'),
    customerReference: json['customerReference'] as String? ?? '',
    productReference: json['productReference'] as String? ?? '',
    orderQuantity: _dispatchDecimal(json['orderQuantity']),
    plannedShipmentQuantity: _dispatchDecimal(json['plannedShipmentQuantity']),
    status: _requiredString(json, 'status'),
    warehouseAllocatedQuantity: _dispatchDecimal(json['warehouseAllocatedQuantity']),
    actualLoadedQuantity: _dispatchDecimal(json['actualLoadedQuantity']),
    finalBoxQualityResult: json['finalBoxQualityResult'] as String? ?? 'NOT_RECORDED',
    finalBoxQualitySeverity: json['finalBoxQualitySeverity'] as String? ?? 'NONE',
    vehicleQualityResult: json['vehicleQualityResult'] as String? ?? 'NOT_RECORDED',
    vehicleQualitySeverity: json['vehicleQualitySeverity'] as String? ?? 'NONE',
    transporterDeliveryStatus: json['transporterDeliveryStatus'] as String? ?? 'NOT_REPORTED',
    warehouseAllocationReference: json['warehouseAllocationReference'] as String?,
    transporterReference: json['transporterReference'] as String?,
    vehicleReference: json['vehicleReference'] as String?,
    driverReference: json['driverReference'] as String?,
    deliveryChallanReference: json['deliveryChallanReference'] as String?,
    finalBoxQualityReference: json['finalBoxQualityReference'] as String?,
    vehicleQualityReference: json['vehicleQualityReference'] as String?,
    warehouseReservationReleaseReference: json['warehouseReservationReleaseReference'] as String?,
    loadingStartedAt: _dispatchDateTime(json['loadingStartedAt']),
    factoryExitAt: _dispatchDateTime(json['factoryExitAt']),
    createdAt: _dispatchDateTime(json['createdAt']),
    updatedAt: _dispatchDateTime(json['updatedAt']),
  );
}

String _dispatchDecimal(Object? value) => value == null ? '0' : value.toString();
DateTime? _dispatchDateTime(Object? value) => value == null ? null : DateTime.tryParse(value.toString());


class ProductionSalesOrderOption {
  const ProductionSalesOrderOption({
    required this.id, required this.salesOrderNumber, required this.customerName,
    required this.boxSpecificationVersionId, required this.specificationCode,
    required this.specificationName, required this.specificationVersionNumber,
    required this.orderQuantity, required this.quantityUnitCode, required this.dueDate,
    required this.status,
  });
  final String id, salesOrderNumber, customerName, boxSpecificationVersionId;
  final String specificationCode, specificationName, orderQuantity, quantityUnitCode, dueDate, status;
  final int specificationVersionNumber;

  factory ProductionSalesOrderOption.fromJson(Map<String, dynamic> json) => ProductionSalesOrderOption(
    id: _requiredString(json, 'id'),
    salesOrderNumber: _requiredString(json, 'salesOrderNumber'),
    customerName: _requiredString(json, 'customerName'),
    boxSpecificationVersionId: _requiredString(json, 'boxSpecificationVersionId'),
    specificationCode: _requiredString(json, 'specificationCode'),
    specificationName: _requiredString(json, 'specificationName'),
    specificationVersionNumber: (json['specificationVersionNumber'] as num).toInt(),
    orderQuantity: _productionDecimal(json['orderQuantity']),
    quantityUnitCode: _requiredString(json, 'quantityUnitCode'),
    dueDate: _requiredString(json, 'dueDate'),
    status: _requiredString(json, 'status'),
  );
}

class ProductionJobCardView {
  const ProductionJobCardView({
    required this.id, required this.jobCardNumber, required this.salesOrderReference,
    required this.specificationVersion, required this.plannedQuantity, required this.plannedQuantityUnit, required this.quantityUnit,
    required this.materialReady, required this.status, this.salesOrderId,
    this.salesBoxSpecificationVersionId, this.salesOrderRevisionAtCreation = 0,
    this.salesOrderReviewedRevision = 0, this.salesOrderRevisionPending,
    this.salesOrderReviewRequired = false, this.salesOrderReviewedAt,
    this.salesOrderReviewedBy, this.salesOrderReviewNote, this.cancellationHoldId, this.bufferStock = false,
  });
  final String id, jobCardNumber, salesOrderReference, specificationVersion, plannedQuantity, plannedQuantityUnit, quantityUnit, status;
  final String? salesOrderId, salesBoxSpecificationVersionId, salesOrderReviewedBy, salesOrderReviewNote, cancellationHoldId;
  final int salesOrderRevisionAtCreation, salesOrderReviewedRevision;
  final int? salesOrderRevisionPending;
  final DateTime? salesOrderReviewedAt;
  final bool materialReady, salesOrderReviewRequired, bufferStock;

  factory ProductionJobCardView.fromJson(Map<String, dynamic> json) => ProductionJobCardView(
    id: _requiredString(json, 'id'),
    jobCardNumber: _requiredString(json, 'jobCardNumber'),
    salesOrderId: json['salesOrderId'] as String?,
    salesOrderReference: _requiredString(json, 'salesOrderReference'),
    salesBoxSpecificationVersionId: json['salesBoxSpecificationVersionId'] as String?,
    salesOrderRevisionAtCreation: (json['salesOrderRevisionAtCreation'] as num?)?.toInt() ?? 0,
    salesOrderReviewedRevision: (json['salesOrderReviewedRevision'] as num?)?.toInt() ?? 0,
    salesOrderRevisionPending: (json['salesOrderRevisionPending'] as num?)?.toInt(),
    salesOrderReviewRequired: json['salesOrderReviewRequired'] == true,
    salesOrderReviewedAt: _dispatchDateTime(json['salesOrderReviewedAt']),
    salesOrderReviewedBy: json['salesOrderReviewedBy'] as String?,
    salesOrderReviewNote: json['salesOrderReviewNote'] as String?,
    specificationVersion: _requiredString(json, 'specificationVersion'),
    plannedQuantity: _productionDecimal(json['plannedQuantity']),
    plannedQuantityUnit: _requiredString(json, 'plannedQuantityUnit'),
    quantityUnit: _requiredString(json, 'quantityUnit'),
    materialReady: json['materialReady'] == true,
    status: _requiredString(json, 'status'),
    cancellationHoldId: json['cancellationHoldId'] as String?,
    bufferStock: json['bufferStock'] == true,
  );
}

class ProductionMaterialRequirementView {
  const ProductionMaterialRequirementView({
    required this.rawMaterialItemId, required this.itemCode, required this.itemName,
    required this.quantityPerFinishedBox, required this.unitCode, required this.plannedQuantity,
    required this.netIssuedQuantity, required this.remainingToIssue, required this.masterDataStatus,
  });
  final String rawMaterialItemId, itemCode, itemName, quantityPerFinishedBox, unitCode;
  final String plannedQuantity, netIssuedQuantity, remainingToIssue, masterDataStatus;
  factory ProductionMaterialRequirementView.fromJson(Map<String, dynamic> json) => ProductionMaterialRequirementView(
    rawMaterialItemId: _requiredString(json, 'rawMaterialItemId'),
    itemCode: _requiredString(json, 'itemCode'),
    itemName: _requiredString(json, 'itemName'),
    quantityPerFinishedBox: _productionDecimal(json['quantityPerFinishedBox']),
    unitCode: _requiredString(json, 'unitCode'),
    plannedQuantity: _productionDecimal(json['plannedQuantity']),
    netIssuedQuantity: _productionDecimal(json['netIssuedQuantity']),
    remainingToIssue: _productionDecimal(json['remainingToIssue']),
    masterDataStatus: _requiredString(json, 'masterDataStatus'),
  );
}

class ProductionMaterialPlanView {
  const ProductionMaterialPlanView({
    required this.jobCardId, required this.jobCardNumber, required this.plannedFinishedBoxQuantity,
    required this.finishedBoxUnit, required this.corrugatedWipUnit, required this.bufferStock, required this.masterDataValid,
    required this.requirements, required this.issuedQuantityNote,
  });
  final String jobCardId, jobCardNumber, plannedFinishedBoxQuantity, finishedBoxUnit, corrugatedWipUnit, issuedQuantityNote;
  final bool bufferStock, masterDataValid;
  final List<ProductionMaterialRequirementView> requirements;
  factory ProductionMaterialPlanView.fromJson(Map<String, dynamic> json) => ProductionMaterialPlanView(
    jobCardId: _requiredString(json, 'jobCardId'),
    jobCardNumber: _requiredString(json, 'jobCardNumber'),
    plannedFinishedBoxQuantity: _productionDecimal(json['plannedFinishedBoxQuantity']),
    finishedBoxUnit: _requiredString(json, 'finishedBoxUnit'),
    corrugatedWipUnit: _requiredString(json, 'corrugatedWipUnit'),
    bufferStock: json['bufferStock'] == true,
    masterDataValid: json['masterDataValid'] == true,
    requirements: (json['requirements'] as List<dynamic>? ?? const <dynamic>[])
      .map((value) => ProductionMaterialRequirementView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false),
    issuedQuantityNote: _requiredString(json, 'issuedQuantityNote'),
  );
}

class ProductionMaterialIssueView {
  const ProductionMaterialIssueView({
    required this.movementId, required this.itemId, required this.itemCode,
    required this.movementType, required this.quantity, required this.reelId,
    required this.sourceLocationId, required this.destinationLocationId,
    required this.sourceSystem, required this.sourceRecordId, required this.reason,
    required this.occurredAt,
  });
  final String movementId, itemId, itemCode, movementType, quantity;
  final String? reelId, sourceLocationId, destinationLocationId, sourceSystem, sourceRecordId, reason;
  final DateTime? occurredAt;

  factory ProductionMaterialIssueView.fromJson(Map<String, dynamic> json) => ProductionMaterialIssueView(
    movementId: _requiredString(json, 'movementId'),
    itemId: _requiredString(json, 'itemId'),
    itemCode: _requiredString(json, 'itemCode'),
    movementType: _requiredString(json, 'movementType'),
    quantity: _productionDecimal(json['quantity']),
    reelId: json['reelId'] as String?,
    sourceLocationId: json['sourceLocationId'] as String?,
    destinationLocationId: json['destinationLocationId'] as String?,
    sourceSystem: json['sourceSystem'] as String?,
    sourceRecordId: json['sourceRecordId'] as String?,
    reason: json['reason'] as String?,
    occurredAt: _dispatchDateTime(json['occurredAt']),
  );
}

String _productionDecimal(Object? value) => value == null ? '0' : value.toString();


class MaintenanceBreakdownView {
  const MaintenanceBreakdownView({
    required this.id, required this.machineReference, required this.problemDescription, this.machineId,
    required this.reportedByAccountId, required this.status, required this.reportedAt,
    this.assignedTechnicianEmployeeId, this.repairStartedAt, this.closedAt,
    this.events = const <Map<String, dynamic>>[],
  });
  final String id, machineReference, problemDescription, reportedByAccountId, status;
  final String? machineId;
  final DateTime reportedAt;
  final String? assignedTechnicianEmployeeId;
  final DateTime? repairStartedAt, closedAt;
  final List<Map<String, dynamic>> events;

  factory MaintenanceBreakdownView.fromJson(Map<String, dynamic> json) => MaintenanceBreakdownView(
    id: _requiredString(json, 'id'),
    machineReference: _requiredString(json, 'machineReference'),
    machineId: json['machineId'] as String?,
    problemDescription: _requiredString(json, 'problemDescription'),
    reportedByAccountId: _requiredString(json, 'reportedByAccountId'),
    status: _requiredString(json, 'status'),
    reportedAt: DateTime.parse(_requiredString(json, 'reportedAt')),
    assignedTechnicianEmployeeId: json['assignedTechnicianEmployeeId'] as String?,
    repairStartedAt: _dispatchDateTime(json['repairStartedAt']),
    closedAt: _dispatchDateTime(json['closedAt']),
    events: (json['events'] as List<dynamic>? ?? const <dynamic>[])
      .whereType<Map>().map((value) => Map<String, dynamic>.from(value)).toList(growable: false),
  );
}

class MaintenanceBreakdownHistoryEventView {
  const MaintenanceBreakdownHistoryEventView({
    required this.eventType, required this.actorAccountId, required this.occurredAt, this.note,
  });
  final String eventType, actorAccountId;
  final String? note;
  final DateTime occurredAt;

  factory MaintenanceBreakdownHistoryEventView.fromJson(Map<String, dynamic> json) =>
      MaintenanceBreakdownHistoryEventView(
        eventType: _requiredString(json, 'eventType'),
        actorAccountId: _requiredString(json, 'actorAccountId'),
        note: json['note'] as String?,
        occurredAt: DateTime.parse(_requiredString(json, 'occurredAt')),
      );
}

class MaintenanceBreakdownHistoryView {
  const MaintenanceBreakdownHistoryView({
    required this.id, required this.machineReference, required this.problemDescription,
    required this.status, required this.reportedAt, required this.events,
    this.repairStartedAt, this.closedAt, this.assignedTechnicianEmployeeId,
  });
  final String id, machineReference, problemDescription, status;
  final DateTime reportedAt;
  final DateTime? repairStartedAt, closedAt;
  final String? assignedTechnicianEmployeeId;
  final List<MaintenanceBreakdownHistoryEventView> events;

  factory MaintenanceBreakdownHistoryView.fromJson(Map<String, dynamic> json) =>
      MaintenanceBreakdownHistoryView(
        id: _requiredString(json, 'id'),
        machineReference: _requiredString(json, 'machineReference'),
        problemDescription: _requiredString(json, 'problemDescription'),
        status: _requiredString(json, 'status'),
        reportedAt: DateTime.parse(_requiredString(json, 'reportedAt')),
        repairStartedAt: _dispatchDateTime(json['repairStartedAt']),
        closedAt: _dispatchDateTime(json['closedAt']),
        assignedTechnicianEmployeeId: json['assignedTechnicianEmployeeId'] as String?,
        events: (json['events'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => MaintenanceBreakdownHistoryEventView.fromJson(
            Map<String, dynamic>.from(value as Map))).toList(growable: false),
      );
}

class MaintenancePreventiveScheduleView {
  const MaintenancePreventiveScheduleView({
    required this.id, required this.machineId, required this.title, required this.intervalDays,
    required this.nextDueDate, required this.active, required this.createdAt, required this.updatedAt,
    this.instructions,
  });
  final String id, machineId, title;
  final String? instructions;
  final int intervalDays;
  final DateTime nextDueDate, createdAt, updatedAt;
  final bool active;

  factory MaintenancePreventiveScheduleView.fromJson(Map<String, dynamic> json) =>
      MaintenancePreventiveScheduleView(
        id: _requiredString(json, 'id'),
        machineId: _requiredString(json, 'machineId'),
        title: _requiredString(json, 'title'),
        instructions: json['instructions'] as String?,
        intervalDays: _intValue(json['intervalDays']),
        nextDueDate: DateTime.parse(_requiredString(json, 'nextDueDate')),
        active: json['active'] == true,
        createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
        updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
      );
}

class MaintenancePreventiveInspectionView {
  const MaintenancePreventiveInspectionView({
    required this.id, required this.scheduleId, required this.machineId,
    required this.dueDateSnapshot, required this.performedByAccountId,
    required this.performedAt, required this.result, this.notes,
  });
  final String id, scheduleId, machineId, performedByAccountId, result;
  final DateTime dueDateSnapshot, performedAt;
  final String? notes;

  factory MaintenancePreventiveInspectionView.fromJson(Map<String, dynamic> json) =>
      MaintenancePreventiveInspectionView(
        id: _requiredString(json, 'id'),
        scheduleId: _requiredString(json, 'scheduleId'),
        machineId: _requiredString(json, 'machineId'),
        dueDateSnapshot: DateTime.parse(_requiredString(json, 'dueDateSnapshot')),
        performedByAccountId: _requiredString(json, 'performedByAccountId'),
        performedAt: DateTime.parse(_requiredString(json, 'performedAt')),
        result: _requiredString(json, 'result'),
        notes: json['notes'] as String?,
      );
}

class MaintenanceMachineRecordView {
  const MaintenanceMachineRecordView({
    required this.machine, required this.breakdownHistory,
    required this.schedules, required this.inspections,
  });
  final MachineView machine;
  final List<MaintenanceBreakdownHistoryView> breakdownHistory;
  final List<MaintenancePreventiveScheduleView> schedules;
  final List<MaintenancePreventiveInspectionView> inspections;

  factory MaintenanceMachineRecordView.fromJson(Map<String, dynamic> json) =>
      MaintenanceMachineRecordView(
        machine: MachineView.fromJson(Map<String, dynamic>.from(json['machine'] as Map)),
        breakdownHistory: (json['breakdownHistory'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => MaintenanceBreakdownHistoryView.fromJson(Map<String, dynamic>.from(value as Map)))
          .toList(growable: false),
        schedules: (json['schedules'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => MaintenancePreventiveScheduleView.fromJson(Map<String, dynamic>.from(value as Map)))
          .toList(growable: false),
        inspections: (json['inspections'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => MaintenancePreventiveInspectionView.fromJson(Map<String, dynamic>.from(value as Map)))
          .toList(growable: false),
      );
}

class MaintenanceAvailableReelView {
  const MaintenanceAvailableReelView({
    required this.reelId, required this.itemId, required this.itemCode,
    required this.baseUnitCode, required this.locationId, required this.locationCode,
    required this.onHand, required this.reserved, required this.available,
    this.reelLabel,
  });
  final String reelId, itemId, itemCode, baseUnitCode, locationId, locationCode;
  final String onHand, reserved, available;
  final String? reelLabel;

  factory MaintenanceAvailableReelView.fromJson(Map<String, dynamic> json) => MaintenanceAvailableReelView(
    reelId: _requiredString(json, 'reelId'),
    itemId: _requiredString(json, 'itemId'),
    itemCode: _requiredString(json, 'itemCode'),
    baseUnitCode: _requiredString(json, 'baseUnitCode'),
    locationId: _requiredString(json, 'locationId'),
    locationCode: _requiredString(json, 'locationCode'),
    onHand: _productionDecimal(json['onHand']),
    reserved: _productionDecimal(json['reserved']),
    available: _productionDecimal(json['available']),
    reelLabel: json['reelLabel'] as String?,
  );
}

class MaintenanceSparePartMovementView {
  const MaintenanceSparePartMovementView({
    required this.movementId, required this.itemId, required this.itemCode,
    required this.movementType, required this.quantity, required this.sourceSystem,
    required this.sourceRecordId, required this.occurredAt,
    this.reelId, this.locationId, this.reason,
  });
  final String movementId, itemId, itemCode, movementType, quantity, sourceSystem, sourceRecordId;
  final String? reelId, locationId, reason;
  final DateTime? occurredAt;

  factory MaintenanceSparePartMovementView.fromJson(Map<String, dynamic> json) => MaintenanceSparePartMovementView(
    movementId: _requiredString(json, 'movementId'),
    itemId: _requiredString(json, 'itemId'),
    itemCode: _requiredString(json, 'itemCode'),
    movementType: _requiredString(json, 'movementType'),
    quantity: _productionDecimal(json['quantity']),
    sourceSystem: _requiredString(json, 'sourceSystem'),
    sourceRecordId: _requiredString(json, 'sourceRecordId'),
    occurredAt: _dispatchDateTime(json['occurredAt']),
    reelId: json['reelId'] as String?,
    locationId: json['locationId'] as String?,
    reason: json['reason'] as String?,
  );
}


class BoxSpecification {
  const BoxSpecification({
    required this.id, required this.specificationCode, required this.name,
    required this.active, required this.attributes, required this.version,
    this.latestVersionId, this.latestVersionNumber,
    this.createdAt, this.updatedAt,
  });
  final String id, specificationCode, name;
  final bool active;
  final Map<String, dynamic> attributes;
  final int version;
  final String? latestVersionId;
  final int? latestVersionNumber;
  final DateTime? createdAt, updatedAt;

  factory BoxSpecification.fromJson(Map<String, dynamic> json) => BoxSpecification(
    id: _requiredString(json, 'id'),
    specificationCode: _requiredString(json, 'specificationCode'),
    name: _requiredString(json, 'name'),
    active: json['active'] == true,
    attributes: Map<String, dynamic>.from(json['attributes'] as Map? ?? const <String, dynamic>{}),
    version: (json['version'] as num?)?.toInt() ?? 0,
    latestVersionId: json['latestVersionId'] as String?,
    latestVersionNumber: (json['latestVersionNumber'] as num?)?.toInt(),
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
    updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'].toString()),
  );
}

class BoxSpecificationVersion {
  const BoxSpecificationVersion({
    required this.id, required this.specificationId, required this.versionNumber,
    required this.attributes, required this.changeReason, required this.createdBy,
    required this.createdAt,
  });
  final String id, specificationId, changeReason, createdBy;
  final int versionNumber;
  final Map<String, dynamic> attributes;
  final DateTime createdAt;

  factory BoxSpecificationVersion.fromJson(Map<String, dynamic> json) => BoxSpecificationVersion(
    id: _requiredString(json, 'id'),
    specificationId: _requiredString(json, 'specificationId'),
    versionNumber: (json['versionNumber'] as num).toInt(),
    attributes: Map<String, dynamic>.from(json['attributes'] as Map? ?? const <String, dynamic>{}),
    changeReason: _requiredString(json, 'changeReason'),
    createdBy: _requiredString(json, 'createdBy'),
    createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
  );
}

class SalesOrder {
  const SalesOrder({
    required this.id, required this.salesOrderNumber, required this.customerId,
    required this.salesGroup, required this.boxSpecificationVersionId,
    required this.quantity, required this.quantityUnitId, required this.dueDate,
    required this.status, required this.revisionNumber, required this.version,
    this.notes, this.createdBy, this.updatedBy, this.createdAt, this.updatedAt,
  });
  final String id, salesOrderNumber, customerId, salesGroup, boxSpecificationVersionId;
  final String quantity, quantityUnitId, dueDate, status;
  final String? notes, createdBy, updatedBy;
  final int revisionNumber, version;
  final DateTime? createdAt, updatedAt;

  factory SalesOrder.fromJson(Map<String, dynamic> json) => SalesOrder(
    id: _requiredString(json, 'id'),
    salesOrderNumber: _requiredString(json, 'salesOrderNumber'),
    customerId: _requiredString(json, 'customerId'),
    salesGroup: _requiredString(json, 'salesGroup'),
    boxSpecificationVersionId: _requiredString(json, 'boxSpecificationVersionId'),
    quantity: (json['quantity'] ?? '0').toString(),
    quantityUnitId: _requiredString(json, 'quantityUnitId'),
    dueDate: _requiredString(json, 'dueDate'),
    status: _requiredString(json, 'status'),
    notes: json['notes'] as String?,
    createdBy: json['createdBy'] as String?,
    updatedBy: json['updatedBy'] as String?,
    createdAt: json['createdAt'] == null ? null : DateTime.parse(json['createdAt'].toString()),
    updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'].toString()),
    revisionNumber: (json['revisionNumber'] as num).toInt(),
    version: (json['version'] as num).toInt(),
  );
}

class SalesOrderVersion {
  const SalesOrderVersion({
    required this.id, required this.salesOrderId, required this.versionNumber,
    required this.boxSpecificationVersionId, required this.snapshot,
    required this.changeReason, required this.changedBy, required this.changedAt,
  });
  final String id, salesOrderId, boxSpecificationVersionId, changeReason, changedBy;
  final int versionNumber;
  final Map<String, dynamic> snapshot;
  final DateTime changedAt;

  factory SalesOrderVersion.fromJson(Map<String, dynamic> json) => SalesOrderVersion(
    id: _requiredString(json, 'id'),
    salesOrderId: _requiredString(json, 'salesOrderId'),
    versionNumber: (json['versionNumber'] as num).toInt(),
    boxSpecificationVersionId: _requiredString(json, 'boxSpecificationVersionId'),
    snapshot: Map<String, dynamic>.from(json['snapshot'] as Map? ?? const <String, dynamic>{}),
    changeReason: _requiredString(json, 'changeReason'),
    changedBy: _requiredString(json, 'changedBy'),
    changedAt: DateTime.parse(_requiredString(json, 'changedAt')),
  );
}


class SalesDispatchRequestView {
  const SalesDispatchRequestView({
    required this.id, required this.requestReference, required this.salesOrderId,
    required this.salesOrderNumber, required this.customerReference, required this.customerName,
    required this.productReference, required this.boxSpecificationVersionId,
    required this.quantityUnitCode, required this.orderQuantity,
    required this.plannedShipmentQuantity, required this.status,
    this.dispatchShipmentId, this.dispatchReference, this.cancellationReference,
    this.cancellationReason, this.cancelledAt, this.cancelledBy, this.createdAt, this.version = 0,
  });
  final String id, requestReference, salesOrderId, salesOrderNumber;
  final String customerReference, customerName, productReference, boxSpecificationVersionId;
  final String quantityUnitCode, orderQuantity, plannedShipmentQuantity, status;
  final String? dispatchShipmentId, dispatchReference, cancellationReference, cancellationReason, cancelledBy;
  final DateTime? cancelledAt, createdAt;
  final int version;

  factory SalesDispatchRequestView.fromJson(Map<String, dynamic> json) => SalesDispatchRequestView(
    id: _requiredString(json, 'id'),
    requestReference: _requiredString(json, 'requestReference'),
    salesOrderId: _requiredString(json, 'salesOrderId'),
    salesOrderNumber: _requiredString(json, 'salesOrderNumber'),
    customerReference: _requiredString(json, 'customerReference'),
    customerName: _requiredString(json, 'customerName'),
    productReference: _requiredString(json, 'productReference'),
    boxSpecificationVersionId: _requiredString(json, 'boxSpecificationVersionId'),
    quantityUnitCode: _requiredString(json, 'quantityUnitCode'),
    orderQuantity: _dispatchDecimal(json['orderQuantity']),
    plannedShipmentQuantity: _dispatchDecimal(json['plannedShipmentQuantity']),
    status: _requiredString(json, 'status'),
    dispatchShipmentId: json['dispatchShipmentId'] as String?,
    dispatchReference: json['dispatchReference'] as String?,
    cancellationReference: json['cancellationReference'] as String?,
    cancellationReason: json['cancellationReason'] as String?,
    cancelledAt: _dispatchDateTime(json['cancelledAt']),
    cancelledBy: json['cancelledBy'] as String?,
    createdAt: _dispatchDateTime(json['createdAt']),
    version: (json['version'] as num?)?.toInt() ?? 0,
  );
}


class SalesDeliveryResolution {
  const SalesDeliveryResolution({
    required this.id, required this.revisionNumber, required this.disposition,
    required this.accountedQuantity, required this.reason,
    this.reviewedEvidenceReference, this.resolvedBy, this.resolvedAt,
  });
  final String id, disposition, accountedQuantity, reason;
  final String? reviewedEvidenceReference, resolvedBy;
  final int revisionNumber;
  final DateTime? resolvedAt;

  factory SalesDeliveryResolution.fromJson(Map<String, dynamic> json) => SalesDeliveryResolution(
    id: _requiredString(json, 'id'),
    revisionNumber: (json['revisionNumber'] as num).toInt(),
    disposition: _requiredString(json, 'disposition'),
    accountedQuantity: _dispatchDecimal(json['accountedQuantity']),
    reason: _requiredString(json, 'reason'),
    reviewedEvidenceReference: json['reviewedEvidenceReference'] as String?,
    resolvedBy: json['resolvedBy'] as String?,
    resolvedAt: _dispatchDateTime(json['resolvedAt']),
  );
}

class SalesDeliveryConfirmation {
  const SalesDeliveryConfirmation({
    required this.id, required this.salesOrderId, required this.salesDispatchRequestId,
    required this.dispatchShipmentId, required this.revisionNumber, required this.outcome,
    required this.deliveredQuantity, required this.customerConfirmer,
    required this.recordedBy, this.evidenceReference, this.customerFindings,
    this.confirmedAt, this.resolution,
  });
  final String id, salesOrderId, salesDispatchRequestId, dispatchShipmentId;
  final String outcome, deliveredQuantity, customerConfirmer, recordedBy;
  final String? evidenceReference, customerFindings;
  final int revisionNumber;
  final DateTime? confirmedAt;
  final SalesDeliveryResolution? resolution;

  factory SalesDeliveryConfirmation.fromJson(Map<String, dynamic> json) {
    final Object? rawResolution = json['resolution'];
    return SalesDeliveryConfirmation(
      id: _requiredString(json, 'id'),
      salesOrderId: _requiredString(json, 'salesOrderId'),
      salesDispatchRequestId: _requiredString(json, 'salesDispatchRequestId'),
      dispatchShipmentId: _requiredString(json, 'dispatchShipmentId'),
      revisionNumber: (json['revisionNumber'] as num).toInt(),
      outcome: _requiredString(json, 'outcome'),
      deliveredQuantity: _dispatchDecimal(json['deliveredQuantity']),
      customerConfirmer: _requiredString(json, 'customerConfirmer'),
      evidenceReference: json['evidenceReference'] as String?,
      customerFindings: json['customerFindings'] as String?,
      recordedBy: _requiredString(json, 'recordedBy'),
      confirmedAt: _dispatchDateTime(json['confirmedAt']),
      resolution: rawResolution is Map
          ? SalesDeliveryResolution.fromJson(Map<String, dynamic>.from(rawResolution))
          : null,
    );
  }
}


class SalesCustomerReturnResolution {
  const SalesCustomerReturnResolution({required this.id, required this.disposition,
    required this.accountedQuantity, required this.reason, this.reviewedEvidenceReference,
    this.followUpDispatchRequestId, this.resolvedBy, this.resolvedAt});
  final String id, disposition, accountedQuantity, reason;
  final String? reviewedEvidenceReference, followUpDispatchRequestId, resolvedBy;
  final DateTime? resolvedAt;

  factory SalesCustomerReturnResolution.fromJson(Map<String, dynamic> json) =>
      SalesCustomerReturnResolution(
        id: _requiredString(json, 'id'),
        disposition: _requiredString(json, 'disposition'),
        accountedQuantity: _dispatchDecimal(json['accountedQuantity']),
        reason: _requiredString(json, 'reason'),
        reviewedEvidenceReference: json['reviewedEvidenceReference'] as String?,
        followUpDispatchRequestId: json['followUpDispatchRequestId'] as String?,
        resolvedBy: json['resolvedBy'] as String?,
        resolvedAt: _dispatchDateTime(json['resolvedAt']),
      );
}

class SalesCustomerReturn {
  const SalesCustomerReturn({required this.id, required this.returnReference,
    required this.salesOrderId, required this.salesDispatchRequestId,
    required this.dispatchShipmentId, required this.requestedQuantity,
    required this.customerFindings, required this.reportedBy, required this.status,
    required this.receivedBoxCount, required this.pendingQualityCount,
    required this.qualityApprovedCount, required this.qualityRejectedCount,
    this.evidenceReference, this.reportedAt, this.resolution});
  final String id, returnReference, salesOrderId, salesDispatchRequestId, dispatchShipmentId;
  final String requestedQuantity, customerFindings, reportedBy, status;
  final String? evidenceReference;
  final DateTime? reportedAt;
  final int receivedBoxCount, pendingQualityCount, qualityApprovedCount, qualityRejectedCount;
  final SalesCustomerReturnResolution? resolution;

  factory SalesCustomerReturn.fromJson(Map<String, dynamic> json) {
    final Object? raw = json['resolution'];
    return SalesCustomerReturn(
      id: _requiredString(json, 'id'),
      returnReference: _requiredString(json, 'returnReference'),
      salesOrderId: _requiredString(json, 'salesOrderId'),
      salesDispatchRequestId: _requiredString(json, 'salesDispatchRequestId'),
      dispatchShipmentId: _requiredString(json, 'dispatchShipmentId'),
      requestedQuantity: _dispatchDecimal(json['requestedQuantity']),
      customerFindings: _requiredString(json, 'customerFindings'),
      evidenceReference: json['evidenceReference'] as String?,
      reportedBy: _requiredString(json, 'reportedBy'),
      reportedAt: _dispatchDateTime(json['reportedAt']),
      status: _requiredString(json, 'status'),
      receivedBoxCount: (json['receivedBoxCount'] as num).toInt(),
      pendingQualityCount: (json['pendingQualityCount'] as num).toInt(),
      qualityApprovedCount: (json['qualityApprovedCount'] as num).toInt(),
      qualityRejectedCount: (json['qualityRejectedCount'] as num).toInt(),
      resolution: raw is Map
        ? SalesCustomerReturnResolution.fromJson(Map<String, dynamic>.from(raw)) : null,
    );
  }
}

class WarehouseCustomerReturnReceipt {
  const WarehouseCustomerReturnReceipt({required this.id, required this.salesCustomerReturnId,
    required this.dispatchShipmentId, required this.originalFinishedBoxId,
    required this.originalBoxCode, required this.itemId, required this.locationId,
    required this.receiptStatus, this.stockMovementId, this.returnedFinishedBoxId, this.returnedBoxCode});
  final String id, salesCustomerReturnId, dispatchShipmentId, originalFinishedBoxId;
  final String originalBoxCode, itemId, locationId, receiptStatus;
  final String? stockMovementId, returnedFinishedBoxId, returnedBoxCode;

  factory WarehouseCustomerReturnReceipt.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnReceipt(
        id: _requiredString(json, 'id'),
        salesCustomerReturnId: _requiredString(json, 'salesCustomerReturnId'),
        dispatchShipmentId: _requiredString(json, 'dispatchShipmentId'),
        originalFinishedBoxId: _requiredString(json, 'originalFinishedBoxId'),
        originalBoxCode: _requiredString(json, 'originalBoxCode'),
        itemId: _requiredString(json, 'itemId'),
        locationId: _requiredString(json, 'locationId'),
        receiptStatus: _requiredString(json, 'receiptStatus'),
        stockMovementId: json['stockMovementId'] as String?,
        returnedFinishedBoxId: json['returnedFinishedBoxId'] as String?,
        returnedBoxCode: json['returnedBoxCode'] as String?,
      );
}

class QualityCustomerReturnInspection {
  const QualityCustomerReturnInspection({required this.id,
    required this.warehouseCustomerReturnReceiptId, required this.salesCustomerReturnId,
    required this.originalFinishedBoxId, required this.originalBoxCode,
    required this.itemId, required this.disposition, required this.inspectionNotes,
    required this.inspectorAccountId, this.itemCode, this.itemName, this.inspectedAt});
  final String id, warehouseCustomerReturnReceiptId, salesCustomerReturnId;
  final String originalFinishedBoxId, originalBoxCode, itemId, disposition, inspectionNotes;
  final String inspectorAccountId;
  final String? itemCode, itemName;
  final DateTime? inspectedAt;

  factory QualityCustomerReturnInspection.fromJson(Map<String, dynamic> json) =>
      QualityCustomerReturnInspection(
        id: _requiredString(json, 'id'),
        warehouseCustomerReturnReceiptId: _requiredString(json, 'warehouseCustomerReturnReceiptId'),
        salesCustomerReturnId: _requiredString(json, 'salesCustomerReturnId'),
        originalFinishedBoxId: _requiredString(json, 'originalFinishedBoxId'),
        originalBoxCode: _requiredString(json, 'originalBoxCode'),
        itemId: _requiredString(json, 'itemId'),
        itemCode: json['itemCode'] as String?,
        itemName: json['itemName'] as String?,
        disposition: _requiredString(json, 'disposition'),
        inspectionNotes: _requiredString(json, 'inspectionNotes'),
        inspectorAccountId: _requiredString(json, 'inspectorAccountId'),
        inspectedAt: _dispatchDateTime(json['inspectedAt']),
      );
}


class WarehouseCustomerReturnQueueItem {
  const WarehouseCustomerReturnQueueItem({required this.id, required this.returnReference, required this.dispatchShipmentId,
    required this.requestedQuantity, required this.receivedBoxCount,
    required this.pendingQualityCount, required this.qualityApprovedCount,
    required this.qualityRejectedCount});
  final String id, returnReference, dispatchShipmentId, requestedQuantity;
  final int receivedBoxCount, pendingQualityCount, qualityApprovedCount, qualityRejectedCount;

  factory WarehouseCustomerReturnQueueItem.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnQueueItem(
        id: _requiredString(json, 'id'),
        returnReference: _requiredString(json, 'returnReference'),
        dispatchShipmentId: _requiredString(json, 'dispatchShipmentId'),
        requestedQuantity: _dispatchDecimal(json['requestedQuantity']),
        receivedBoxCount: (json['receivedBoxCount'] as num).toInt(),
        pendingQualityCount: (json['pendingQualityCount'] as num).toInt(),
        qualityApprovedCount: (json['qualityApprovedCount'] as num).toInt(),
        qualityRejectedCount: (json['qualityRejectedCount'] as num).toInt(),
      );
}

class WarehouseCustomerReturnQualityItem {
  const WarehouseCustomerReturnQualityItem({required this.id, required this.salesCustomerReturnId,
    required this.dispatchShipmentId, required this.originalFinishedBoxId,
    required this.originalBoxCode, required this.itemId, required this.itemCode,
    required this.itemName, required this.locationId, required this.locationCode,
    required this.receiptStatus});
  final String id, salesCustomerReturnId, dispatchShipmentId, originalFinishedBoxId;
  final String originalBoxCode, itemId, itemCode, itemName, locationId, locationCode, receiptStatus;

  factory WarehouseCustomerReturnQualityItem.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnQualityItem(
        id: _requiredString(json, 'id'),
        salesCustomerReturnId: _requiredString(json, 'salesCustomerReturnId'),
        dispatchShipmentId: _requiredString(json, 'dispatchShipmentId'),
        originalFinishedBoxId: _requiredString(json, 'originalFinishedBoxId'),
        originalBoxCode: _requiredString(json, 'originalBoxCode'),
        itemId: _requiredString(json, 'itemId'),
        itemCode: _requiredString(json, 'itemCode'),
        itemName: _requiredString(json, 'itemName'),
        locationId: _requiredString(json, 'locationId'),
        locationCode: _requiredString(json, 'locationCode'),
        receiptStatus: _requiredString(json, 'receiptStatus'),
      );
}
