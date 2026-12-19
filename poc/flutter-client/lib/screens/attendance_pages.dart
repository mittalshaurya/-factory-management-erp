import 'package:flutter/material.dart';

import '../app_localization.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';

class AttendanceRegisterPage extends StatefulWidget {
  const AttendanceRegisterPage({required this.api, required this.canWrite, super.key});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<AttendanceRegisterPage> createState() => _AttendanceRegisterPageState();
}

class _AttendanceRegisterPageState extends State<AttendanceRegisterPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<AttendanceRecord> _records = <AttendanceRecord>[];
  List<EmployeeProfile> _employees = <EmployeeProfile>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final records = await widget.api.listAttendance(_month);
      final employees = widget.canWrite ? await widget.api.listEmployees() : <EmployeeProfile>[];
      if (!mounted) return;
      records.sort((a, b) => b.attendanceDate.compareTo(a.attendanceDate));
      setState(() {
        _records = records;
        _employees = employees.where((e) => e.employmentStatus == 'ACTIVE').toList(growable: false);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Attendance could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeMonth(int offset) {
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    _load();
  }

  Future<void> _create() async {
    if (_employees.isEmpty) {
      _message('There are no active employees available for attendance.');
      return;
    }
    final result = await showDialog<_AttendanceDialogResult>(
      context: context,
      builder: (_) => AttendanceEditDialog(employees: _employees),
    );
    if (result == null) return;
    try {
      await widget.api.recordAttendance(
        employeeId: result.employeeId!,
        attendanceDate: result.date,
        status: result.status,
        note: result.note,
      );
      await _load();
      if (mounted) _message('Attendance recorded.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _correct(AttendanceRecord record) async {
    final result = await showDialog<_AttendanceDialogResult>(
      context: context,
      builder: (_) => AttendanceEditDialog(employees: _employees, record: record),
    );
    if (result == null) return;
    try {
      await widget.api.correctAttendance(
        recordId: record.id,
        status: result.status,
        note: result.note,
      );
      await _load();
      if (mounted) _message('Attendance correction saved and recorded by the server.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Attendance register')),
      actions: <Widget>[const LanguageMenuButton(), 
        IconButton(tooltip: tr(context, 'Previous month'), onPressed: () => _changeMonth(-1), icon: const Icon(Icons.chevron_left)),
        Center(child: Text(MaterialLocalizations.of(context).formatMonthYear(_month), style: Theme.of(context).textTheme.titleSmall)),
        IconButton(tooltip: tr(context, 'Next month'), onPressed: () => _changeMonth(1), icon: const Icon(Icons.chevron_right)),
        IconButton(tooltip: 'Refresh', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? _ErrorPanel(message: _error!, onRetry: _load)
            : _records.isEmpty
                ? const Center(child: Text(tr(context, 'No attendance records for this month.')))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: _records.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final record = _records[index];
                        return ListTile(
                          leading: CircleAvatar(child: Icon(_statusIcon(record.status))),
                          title: Text(record.employeeName),
                          subtitle: Text(
                            '${record.employeeCode} · ${_dateLabel(record.attendanceDate)}\n'
                            '${record.status.label}'
                            '${record.note == null || record.note!.isEmpty ? '' : ' · ${record.note}'}',
                          ),
                          isThreeLine: record.note?.isNotEmpty == true,
                          trailing: widget.canWrite
                              ? IconButton(
                                  tooltip: tr(context, 'Correct attendance'),
                                  onPressed: () => _correct(record),
                                  icon: const Icon(Icons.edit_outlined),
                                )
                              : null,
                        );
                      },
                    ),
                  ),
    floatingActionButton: widget.canWrite
        ? FloatingActionButton.extended(
            onPressed: _loading ? null : _create,
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'Record attendance')),
          )
        : null,
  );
}

class MyAttendancePage extends StatefulWidget {
  const MyAttendancePage({required this.api, super.key});
  final ErpApiClient api;
  @override
  State<MyAttendancePage> createState() => _MyAttendancePageState();
}

class _MyAttendancePageState extends State<MyAttendancePage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<AttendanceRecord> _records = <AttendanceRecord>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final records = await widget.api.myAttendance(_month);
      records.sort((a, b) => b.attendanceDate.compareTo(a.attendanceDate));
      if (mounted) setState(() => _records = records);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Your attendance history could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeMonth(int offset) {
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'My attendance')),
      actions: <Widget>[const LanguageMenuButton(), 
        IconButton(tooltip: tr(context, 'Previous month'), onPressed: () => _changeMonth(-1), icon: const Icon(Icons.chevron_left)),
        Center(child: Text(_monthLabel(_month), style: Theme.of(context).textTheme.titleSmall)),
        IconButton(tooltip: tr(context, 'Next month'), onPressed: () => _changeMonth(1), icon: const Icon(Icons.chevron_right)),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? _ErrorPanel(message: _error!, onRetry: _load)
            : _records.isEmpty
                ? const Center(child: Text(tr(context, 'No attendance entries for this month.')))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _records.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final record = _records[index];
                        return ListTile(
                          leading: CircleAvatar(child: Icon(_statusIcon(record.status))),
                          title: Text(tr(context, record.status.label)),
                          subtitle: Text(
                            '${_dateLabel(record.attendanceDate)}'
                            '${record.note == null || record.note!.isEmpty ? '' : '\n${record.note}'}',
                          ),
                          isThreeLine: record.note?.isNotEmpty == true,
                        );
                      },
                    ),
                  ),
  );
}

class AttendanceEditDialog extends StatefulWidget {
  const AttendanceEditDialog({required this.employees, this.record, super.key});
  final List<EmployeeProfile> employees;
  final AttendanceRecord? record;
  @override
  State<AttendanceEditDialog> createState() => _AttendanceEditDialogState();
}

class _AttendanceEditDialogState extends State<AttendanceEditDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _note = TextEditingController();
  String? _employeeId;
  DateTime _date = DateTime.now();
  AttendanceStatus _status = AttendanceStatus.present;
  bool get _editing => widget.record != null;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _employeeId = record?.employeeId ?? (widget.employees.isEmpty ? null : widget.employees.first.id);
    _date = record?.attendanceDate ?? DateTime.now();
    _status = record?.status ?? AttendanceStatus.present;
    _note.text = record?.note ?? '';
  }

  @override
  void dispose() { _note.dispose(); super.dispose(); }

  EmployeeProfile? get _selectedEmployee {
    for (final employee in widget.employees) {
      if (employee.id == _employeeId) return employee;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final employee = _selectedEmployee;
    final firstDate = employee?.joiningDate ?? DateTime(1990);
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(firstDate) ? firstDate : _date,
      firstDate: firstDate,
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final employee = _selectedEmployee;
    if (!_editing && employee == null) return;
    if (!_editing && _date.isBefore(employee!.joiningDate)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(tr(context, 'Attendance cannot be earlier than the joining date.'))));
      return;
    }
    Navigator.of(context).pop(_AttendanceDialogResult(
      employeeId: employee?.id,
      date: _date,
      status: _status,
      note: _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(_editing ? tr(context, 'Correct attendance') : tr(context, 'Record attendance')),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (_editing)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.record!.employeeName),
                  subtitle: Text(widget.record!.employeeCode + ' · ' + _dateLabel(widget.record!.attendanceDate)),
                )
              else ...[
                DropdownButtonFormField<String>(
                  value: _employeeId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Employee'),
                  items: widget.employees.map((employee) => DropdownMenuItem<String>(
                    value: employee.id,
                    child: Text('${employee.employeeCode} · ${employee.fullName}'),
                  )).toList(),
                  onChanged: (value) => setState(() {
                    _employeeId = value;
                    final employee = _selectedEmployee;
                    if (employee != null && _date.isBefore(employee.joiningDate)) _date = employee.joiningDate;
                  }),
                  validator: (value) => value == null ? 'Select an employee.' : null,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _selectedEmployee == null ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(tr(context, 'Attendance date') + ': ${_dateLabel(_date)}'),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<AttendanceStatus>(
                value: _status,
                decoration: const InputDecoration(labelText: tr(context, 'Attendance status')),
                items: AttendanceStatus.values.map((status) => DropdownMenuItem<AttendanceStatus>(
                  value: status,
                  child: Text(tr(context, status.label)),
                )).toList(),
                onChanged: (value) { if (value != null) setState(() => _status = value); },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: tr(context, 'Note (optional)'), border: OutlineInputBorder()),
              ),
              if (!_editing)
                Text(tr(context, 'Only past and current dates on or after the employee joining date are accepted. The API checks this again.')),
              if (_editing)
                Text(tr(context, 'Corrections update the existing entry and are audit-recorded by the server.')),
            ],
          ),
        ),
      ),
    ),
    actions: <Widget>[
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(onPressed: _save, child: Text(_editing ? tr(context, 'Save correction') : tr(context, 'Save attendance'))),
    ],
  );
}

class _AttendanceDialogResult {
  const _AttendanceDialogResult({required this.employeeId, required this.date, required this.status, required this.note});
  final String? employeeId;
  final DateTime date;
  final AttendanceStatus status;
  final String note;
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
        ],
      ),
    ),
  );
}

String _monthLabel(DateTime value) => '${_monthNames[value.month - 1]} ${value.year}';
String _dateLabel(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
const List<String> _monthNames = <String>[
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

IconData _statusIcon(AttendanceStatus status) {
  switch (status) {
    case AttendanceStatus.present: return Icons.check_circle_outline;
    case AttendanceStatus.absent: return Icons.cancel_outlined;
    case AttendanceStatus.paidLeave: return Icons.event_available_outlined;
    case AttendanceStatus.halfDay: return Icons.timelapse_outlined;
  }
}

class WagePreviewPage extends StatefulWidget {
  const WagePreviewPage({required this.api, this.initialEmployee, super.key});
  final ErpApiClient api;
  final EmployeeProfile? initialEmployee;
  @override
  State<WagePreviewPage> createState() => _WagePreviewPageState();
}

class _WagePreviewPageState extends State<WagePreviewPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<EmployeeProfile> _employees = <EmployeeProfile>[];
  String? _employeeId;
  WagePreview? _preview;
  bool _loading = true;
  bool _calculating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _employeeId = widget.initialEmployee?.id;
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await widget.api.listEmployees();
      final active = values.where((employee) => employee.employmentStatus == 'ACTIVE').toList(growable: false);
      if (!mounted) return;
      setState(() {
        _employees = active;
        if (_employeeId == null || !active.any((employee) => employee.id == _employeeId)) {
          _employeeId = active.isEmpty ? null : active.first.id;
        }
      });
      await _calculate();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Employees could not be loaded for the wage preview.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _calculate() async {
    final employeeId = _employeeId;
    if (employeeId == null) {
      if (mounted) setState(() => _preview = null);
      return;
    }
    setState(() { _calculating = true; _error = null; });
    try {
      final result = await widget.api.getWagePreview(employeeId: employeeId, month: _month);
      if (mounted) setState(() => _preview = result);
    } on ApiException catch (error) {
      if (mounted) setState(() { _preview = null; _error = error.message; });
    } catch (_) {
      if (mounted) setState(() { _preview = null; _error = 'The wage preview could not be calculated.'; });
    } finally {
      if (mounted) setState(() => _calculating = false);
    }
  }

  void _changeMonth(int offset) {
    setState(() => _month = DateTime(_month.year, _month.month + offset));
    _calculate();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: <Widget>[const LanguageMenuButton()], title: Text(tr(context, 'Daily-wage preview'))),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    value: _employeeId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Employee', border: OutlineInputBorder()),
                    items: _employees.map((employee) => DropdownMenuItem<String>(
                      value: employee.id,
                      child: Text('${employee.employeeCode} · ${employee.fullName}'),
                    )).toList(),
                    onChanged: _calculating ? null : (value) {
                      setState(() => _employeeId = value);
                      _calculate();
                    },
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_month_outlined),
                      title: Text(tr(context, 'Preview month')),
                      subtitle: Text(_monthLabel(_month)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(tooltip: tr(context, 'Previous month'), onPressed: _calculating ? null : () => _changeMonth(-1), icon: const Icon(Icons.chevron_left)),
                          IconButton(tooltip: tr(context, 'Next month'), onPressed: _calculating ? null : () => _changeMonth(1), icon: const Icon(Icons.chevron_right)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    _ErrorPanel(message: _error!, onRetry: _calculate)
                  else if (_preview != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Estimated payable amount', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            Text('₹${_preview!.totalAmount.toStringAsFixed(2)}', style: Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 16),
                            _WageCount(label: 'Present days', value: _preview!.presentDays),
                            _WageCount(label: 'Paid leave days', value: _preview!.paidLeaveDays),
                            _WageCount(label: 'Half days', value: _preview!.halfDays),
                            _WageCount(label: 'Absent days', value: _preview!.absentDays),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Calculation: daily wage × (Present days + Paid Leave days + 0.5 × Half Day count). '
                      'Absent days contribute zero. Historical rates are applied by their effective dates. '
                      'This is a preview only; it does not process payments or statutory payroll.',
                    ),
                  ] else
                    const Center(child: Text(tr(context, 'Select an employee to calculate a wage preview.'))),
                  if (_calculating) const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
            ),
          ),
  );
}

class _WageCount extends StatelessWidget {
  const _WageCount({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: <Widget>[
        Expanded(child: Text(label)),
        Text(value.toString(), style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
