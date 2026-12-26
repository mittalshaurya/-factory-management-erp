import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../android_camera_qr_scanner.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class MaintenanceHomePage extends StatefulWidget {
  const MaintenanceHomePage({required this.api, required this.permissions, super.key});
  final ErpApiClient api;
  final Set<String> permissions;

  @override
  State<MaintenanceHomePage> createState() => _MaintenanceHomePageState();
}

class _MaintenanceHomePageState extends State<MaintenanceHomePage> {
  List<MaintenanceBreakdownView> _breakdowns = <MaintenanceBreakdownView>[];
  bool _loading = true;
  String? _error;

  bool get _canRead => widget.permissions.contains('maintenance:read');
  bool get _canReport => widget.permissions.contains('maintenance:report');
  bool get _canAssign => widget.permissions.contains('maintenance:assign');
  bool get _canWork => widget.permissions.contains('maintenance:work');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.listMaintenanceBreakdowns();
      if (mounted) setState(() => _breakdowns = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reportBreakdown() async {
    final machines = await widget.api.listMaintenanceMachines();
    if (!mounted) return;
    final machine = TextEditingController();
    final description = TextEditingController();
    final form = GlobalKey<FormState>();
    String? selectedMachineId;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Report machine breakdown')),
        content: SizedBox(width: 460, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              value: selectedMachineId,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Registered machine')),
              items: machines.map((item) => DropdownMenuItem<String>(
                value: item.id, child: Text('${item.machineCode} · ${item.name}'))).toList(),
              onChanged: (value) => setDialogState(() => selectedMachineId = value),
            ),
            TextFormField(controller: machine, enabled: selectedMachineId == null,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Legacy machine reference')),
              validator: (value) => selectedMachineId != null || (value != null && value.trim().isNotEmpty)
                ? null : tr(dialogContext, 'Select a registered machine or enter a legacy reference.')),
            TextFormField(controller: description, minLines: 3, maxLines: 5,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Problem description')),
              validator: (value) => value == null || value.trim().isEmpty ? tr(dialogContext, 'Required') : null),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!form.currentState!.validate()) return;
            try {
              await widget.api.reportMaintenanceBreakdown(
                machineId: selectedMachineId,
                machineReference: selectedMachineId == null ? machine.text : null,
                problemDescription: description.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(dialogContext, 'Report'))),
        ],
      )));
    machine.dispose();
    description.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _openMachineDirectory() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MaintenanceMachineDirectoryPage(api: widget.api, permissions: widget.permissions)));
  }

  Future<void> _assignTechnician(MaintenanceBreakdownView breakdown) async {
    try {
      final employees = (await widget.api.listEmployees())
          .where((employee) => employee.departmentCode == 'MAINTENANCE'
              && employee.employmentStatus == 'ACTIVE').toList(growable: false);
      if (!mounted) return;
      if (employees.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'No active Maintenance technicians were found.'))));
        return;
      }
      String? selected = employees.first.id;
      final assigned = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Assign Maintenance technician')),
          content: DropdownButtonFormField<String>(
            value: selected,
            isExpanded: true,
            items: employees.map((employee) => DropdownMenuItem<String>(
              value: employee.id,
              child: Text('${employee.fullName} · ${employee.employeeCode}'),
            )).toList(),
            onChanged: (value) => setDialogState(() => selected = value),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
            FilledButton(onPressed: selected == null ? null : () async {
              try {
                await widget.api.assignMaintenanceTechnician(
                  breakdownId: breakdown.id, technicianEmployeeId: selected!);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(error.toString())));
              }
            }, child: Text(tr(context, 'Assign'))),
          ],
        ),
      ));
      if (assigned == true && mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _startRepair(MaintenanceBreakdownView breakdown) async {
    try {
      await widget.api.startMaintenanceRepair(breakdown.id);
      if (mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _recordMachineTest(MaintenanceBreakdownView breakdown) async {
    final note = TextEditingController();
    final result = await showDialog<bool?>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Record machine test')),
      content: TextField(controller: note, minLines: 2, maxLines: 4,
        decoration: InputDecoration(labelText: tr(context, 'Test result and findings'))),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, null), child: Text(tr(context, 'Cancel'))),
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Failed'))),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr(context, 'Passed — close breakdown'))),
      ],
    ));
    if (result == null) { note.dispose(); return; }
    try {
      await widget.api.recordMaintenanceMachineTest(
        breakdownId: breakdown.id, operational: result, note: note.text);
      if (mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      note.dispose();
    }
  }

  Future<void> _showSpareParts(MaintenanceBreakdownView breakdown) async {
    try {
      final usage = await widget.api.listMaintenanceSparePartUsage(breakdown.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Spare parts used') + ' · ' + breakdown.machineReference),
        content: SizedBox(width: 600, height: 420, child: usage.isEmpty
          ? Center(child: Text(tr(context, 'No spare parts have been recorded for this breakdown.')))
          : ListView.separated(
              itemCount: usage.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final movement = usage[index];
                return ListTile(
                  dense: true,
                  title: Text(movement.itemCode + ' · ' + tr(context, movement.movementType)),
                  subtitle: Text('${tr(context, 'Quantity')}: ${movement.quantity} · ${tr(context, 'Reel')}: ${movement.reelId ?? '—'}'
                    + (movement.reason == null ? '' : '\n${movement.reason}')),
                );
              },
            )),
        actions: <Widget>[
          if (_canWork && breakdown.status == 'IN_PROGRESS')
            TextButton(onPressed: () async {
              Navigator.pop(dialogContext);
              await _recordSparePart(breakdown);
            }, child: Text(tr(context, 'Record spare part used'))),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close'))),
        ],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _recordSparePart(MaintenanceBreakdownView breakdown) async {
    try {
      final available = await widget.api.listMaintenanceAvailableSpareParts();
      if (!mounted) return;
      if (available.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'No Quality-accepted spare-part reels are available.'))));
        return;
      }
      String selectedReel = available.first.reelId;
      final quantity = TextEditingController();
      final reason = TextEditingController();
      final overrideReason = TextEditingController();
      final form = GlobalKey<FormState>();
      final idempotencyKey = 'maintenance-spare-${breakdown.id}-${DateTime.now().microsecondsSinceEpoch}';
      final saved = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Record spare part used')),
          content: SizedBox(width: 500, child: Form(key: form, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: selectedReel,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr(context, 'Available spare-part reel')),
                items: available.map((reel) => DropdownMenuItem<String>(
                  value: reel.reelId,
                  child: Text('${reel.itemCode} · ${reel.reelLabel ?? reel.reelId} · ${reel.locationCode} · ${reel.available} ${reel.baseUnitCode}'),
                )).toList(),
                onChanged: (value) => setDialogState(() { if (value != null) selectedReel = value; }),
              ),
              TextFormField(controller: quantity, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: tr(context, 'Quantity used')),
                validator: (value) {
                  final parsed = num.tryParse(value ?? '');
                  if (parsed == null || parsed <= 0) return tr(context, 'Enter a positive quantity.');
                  final reel = available.firstWhere((entry) => entry.reelId == selectedReel);
                  if (parsed > (num.tryParse(reel.available) ?? 0)) return tr(context, 'Quantity exceeds available reel balance.');
                  return null;
                }),
              TextFormField(controller: reason, decoration: InputDecoration(labelText: tr(context, 'Usage reason')),
                validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Required') : null),
              TextFormField(controller: overrideReason, decoration: InputDecoration(labelText: tr(context, 'FIFO override reason (optional)'))),
            ],
          )))),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
            FilledButton(onPressed: () async {
              if (!form.currentState!.validate()) return;
              final reel = available.firstWhere((entry) => entry.reelId == selectedReel);
              try {
                await widget.api.recordMaintenanceSparePartUsage(
                  breakdownId: breakdown.id, reelId: reel.reelId, locationId: reel.locationId,
                  quantity: quantity.text, idempotencyKey: idempotencyKey,
                  reason: reason.text, fifoOverrideReason: overrideReason.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(error.toString())));
              }
            }, child: Text(tr(context, 'Record usage'))),
          ],
        ),
      ));
      quantity.dispose(); reason.dispose(); overrideReason.dispose();
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'Spare-part usage recorded.'))));
        await _load();
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canRead) {
      return Scaffold(appBar: AppBar(title: Text(tr(context, 'Maintenance Management'))),
        body: Center(child: Text(tr(context, 'Your account has no Maintenance read permission.'))));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Maintenance Management')),
        actions: <Widget>[
          IconButton(tooltip: tr(context, 'Machine registry'), onPressed: _openMachineDirectory,
            icon: const Icon(Icons.precision_manufacturing_outlined)),
          IconButton(tooltip: tr(context, 'Refresh'), onPressed: _load, icon: const Icon(Icons.refresh)),
          if (_canReport) IconButton(tooltip: tr(context, 'Report breakdown'),
            onPressed: _reportBreakdown, icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!), const SizedBox(height: 8), FilledButton(onPressed: _load, child: Text(tr(context, 'Retry'))),
          ]))
        : RefreshIndicator(onRefresh: _load, child: _breakdowns.isEmpty
          ? ListView(children: <Widget>[
              const SizedBox(height: 100),
              Center(child: Text(tr(context, 'No maintenance breakdowns have been reported.'))),
            ])
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _breakdowns.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final breakdown = _breakdowns[index];
                return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(children: <Widget>[
                      Expanded(child: Text(breakdown.machineReference,
                        style: Theme.of(context).textTheme.titleMedium)),
                      Chip(label: Text(tr(context, breakdown.status))),
                    ]),
                    Text(breakdown.problemDescription),
                    const SizedBox(height: 4),
                    Text('${tr(context, 'Reported')}: ${breakdown.reportedAt.toLocal()}'),
                    if (breakdown.assignedTechnicianEmployeeId != null)
                      Text('${tr(context, 'Technician')}: ${breakdown.assignedTechnicianEmployeeId}'),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 4, children: <Widget>[
                      if (_canAssign && breakdown.status == 'REPORTED')
                        OutlinedButton(onPressed: () => _assignTechnician(breakdown),
                          child: Text(tr(context, 'Assign technician'))),
                      if (_canWork && breakdown.status == 'ASSIGNED')
                        FilledButton(onPressed: () => _startRepair(breakdown),
                          child: Text(tr(context, 'Start repair'))),
                      if (_canWork && breakdown.status == 'IN_PROGRESS')
                        FilledButton(onPressed: () => _recordMachineTest(breakdown),
                          child: Text(tr(context, 'Machine test'))),
                      if (_canRead)
                        OutlinedButton(onPressed: () => _showSpareParts(breakdown),
                          child: Text(tr(context, 'Spare parts'))),
                    ]),
                  ],
                )));
              },
            )),
    );
  }
}


class MaintenanceMachineDirectoryPage extends StatefulWidget {
  const MaintenanceMachineDirectoryPage({required this.api, required this.permissions, super.key});
  final ErpApiClient api;
  final Set<String> permissions;

  @override
  State<MaintenanceMachineDirectoryPage> createState() => _MaintenanceMachineDirectoryPageState();
}

class _MaintenanceMachineDirectoryPageState extends State<MaintenanceMachineDirectoryPage> {
  final TextEditingController _qrPayload = TextEditingController();
  List<MachineView> _machines = <MachineView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _qrPayload.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.listMaintenanceMachines();
      if (mounted) setState(() => _machines = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolveQr(String payload) async {
    if (payload.trim().isEmpty) return;
    try {
      final record = await widget.api.resolveMaintenanceMachineQr(payload.trim());
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MaintenanceMachineRecordPage(
          api: widget.api, permissions: widget.permissions, initialRecord: record)));
      if (mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _scanCamera() async {
    if (!Platform.isAndroid) return;
    final payload = await showDialog<String>(context: context, builder: (dialogContext) =>
      AlertDialog(
        title: Text(tr(dialogContext, 'Scan machine QR')),
        content: SizedBox(width: 420, height: 440,
          child: AndroidCameraQrScanner(onScan: (value) => Navigator.of(dialogContext).pop(value))),
      ));
    if (payload != null && mounted) {
      _qrPayload.text = payload;
      await _resolveQr(payload);
    }
  }

  Future<void> _openMachine(MachineView machine) async {
    try {
      final record = await widget.api.getMaintenanceMachine(machine.id);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MaintenanceMachineRecordPage(
          api: widget.api, permissions: widget.permissions, initialRecord: record)));
      if (mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'Machine registry'))),
    body: Column(children: <Widget>[
      Padding(padding: const EdgeInsets.all(16), child: Column(children: <Widget>[
        TextField(controller: _qrPayload,
          decoration: InputDecoration(
            labelText: tr(context, 'Machine QR payload'),
            hintText: tr(context, 'Scan with a USB QR scanner or enter the payload'),
            suffixIcon: IconButton(icon: const Icon(Icons.open_in_new),
              onPressed: () => _resolveQr(_qrPayload.text)),
          ),
          onSubmitted: _resolveQr),
        if (Platform.isAndroid) Padding(padding: const EdgeInsets.only(top: 8),
          child: Align(alignment: Alignment.centerRight,
            child: OutlinedButton.icon(onPressed: _scanCamera,
              icon: const Icon(Icons.qr_code_scanner), label: Text(tr(context, 'Scan with camera'))))),
      ])),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!), const SizedBox(height: 8),
            OutlinedButton(onPressed: _load, child: Text(tr(context, 'Retry'))),
          ]))
        : RefreshIndicator(onRefresh: _load, child: _machines.isEmpty
          ? ListView(children: <Widget>[
              const SizedBox(height: 80),
              Center(child: Text(tr(context, 'No active machines are registered.'))),
            ])
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _machines.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final machine = _machines[index];
                return ListTile(
                  leading: const Icon(Icons.precision_manufacturing_outlined),
                  title: Text(machine.name),
                  subtitle: Text('${machine.machineCode} · ${machine.machineType}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openMachine(machine),
                );
              },
            ))),
    ]),
  );
}

class MaintenanceMachineRecordPage extends StatefulWidget {
  const MaintenanceMachineRecordPage({
    required this.api, required this.permissions, required this.initialRecord, super.key,
  });
  final ErpApiClient api;
  final Set<String> permissions;
  final MaintenanceMachineRecordView initialRecord;

  @override
  State<MaintenanceMachineRecordPage> createState() => _MaintenanceMachineRecordPageState();
}

class _MaintenanceMachineRecordPageState extends State<MaintenanceMachineRecordPage> {
  late MaintenanceMachineRecordView _record;
  bool _loading = false;
  String? _error;

  bool get _canManageSchedules => widget.permissions.contains('maintenance:schedule:manage');
  bool get _canInspect => widget.permissions.contains('maintenance:work');

  @override
  void initState() { super.initState(); _record = widget.initialRecord; }

  Future<void> _refresh() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.getMaintenanceMachine(_record.machine.id);
      if (mounted) setState(() => _record = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editSchedule([MaintenancePreventiveScheduleView? existing]) async {
    final form = GlobalKey<FormState>();
    final title = TextEditingController(text: existing?.title ?? '');
    final instructions = TextEditingController(text: existing?.instructions ?? '');
    final interval = TextEditingController(text: (existing?.intervalDays ?? 30).toString());
    DateTime nextDue = existing?.nextDueDate ?? DateTime.now();
    bool active = existing?.active ?? true;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, existing == null ? 'Add preventive schedule' : 'Edit preventive schedule')),
        content: SizedBox(width: 460, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            TextFormField(controller: title,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Schedule title')),
              validator: (value) => value == null || value.trim().isEmpty ? tr(dialogContext, 'Required') : null),
            TextFormField(controller: instructions, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Inspection instructions'))),
            TextFormField(controller: interval, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Interval in days')),
              validator: (value) {
                final days = int.tryParse(value ?? '');
                return days == null || days < 1 || days > 3650
                  ? tr(dialogContext, 'Enter an interval between 1 and 3650 days.') : null;
              }),
            const SizedBox(height: 8),
            Row(children: <Widget>[
              Expanded(child: Text('${tr(dialogContext, 'Next due')}: ${_dateText(nextDue)}')),
              TextButton(onPressed: () async {
                final chosen = await showDatePicker(context: dialogContext, initialDate: nextDue,
                  firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (chosen != null) setDialogState(() => nextDue = chosen);
              }, child: Text(tr(dialogContext, 'Change date'))),
            ]),
            if (existing != null) SwitchListTile(
              contentPadding: EdgeInsets.zero, title: Text(tr(dialogContext, 'Active')),
              value: active, onChanged: (value) => setDialogState(() => active = value)),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!form.currentState!.validate()) return;
            try {
              final days = int.parse(interval.text.trim());
              if (existing == null) {
                await widget.api.createMaintenanceSchedule(machineId: _record.machine.id,
                  title: title.text, instructions: instructions.text, intervalDays: days, nextDueDate: nextDue);
              } else {
                await widget.api.updateMaintenanceSchedule(scheduleId: existing.id,
                  title: title.text, instructions: instructions.text, intervalDays: days,
                  nextDueDate: nextDue, active: active);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(dialogContext, 'Save'))),
        ],
      )));
    title.dispose(); instructions.dispose(); interval.dispose();
    if (saved == true && mounted) await _refresh();
  }

  Future<void> _recordInspection(MaintenancePreventiveScheduleView schedule) async {
    final notes = TextEditingController();
    String result = 'PASS';
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Record preventive inspection')),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          Text('${schedule.title} · ${tr(dialogContext, 'Due')}: ${_dateText(schedule.nextDueDate)}'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: result,
            decoration: InputDecoration(labelText: tr(dialogContext, 'Inspection result')),
            items: <String>['PASS', 'FAIL'].map((value) => DropdownMenuItem(
              value: value, child: Text(tr(dialogContext, value)))).toList(),
            onChanged: (value) => setDialogState(() => result = value ?? 'PASS'),
          ),
          TextField(controller: notes, minLines: 2, maxLines: 4,
            decoration: InputDecoration(labelText: tr(dialogContext, 'Inspection notes'))),
        ])),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: () async {
            try {
              await widget.api.recordMaintenanceInspection(
                scheduleId: schedule.id, result: result, notes: notes.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(dialogContext, 'Record inspection'))),
        ],
      )));
    notes.dispose();
    if (saved == true && mounted) await _refresh();
  }

  Future<void> _showSpareParts(String breakdownId) async {
    try {
      final movements = await widget.api.listMaintenanceSparePartUsage(breakdownId);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Spare parts used')),
        content: SizedBox(width: 500, child: movements.isEmpty
          ? Text(tr(dialogContext, 'No spare parts have been issued for this breakdown.'))
          : ListView.builder(shrinkWrap: true, itemCount: movements.length,
              itemBuilder: (context, index) {
                final movement = movements[index];
                return ListTile(
                  title: Text('${movement.itemCode} · ${movement.quantity}'),
                  subtitle: Text('${movement.movementType} · ${movement.reason ?? ''}'),
                );
              })),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  String _dateText(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final machine = _record.machine;
    return Scaffold(
      appBar: AppBar(title: Text(machine.machineCode), actions: <Widget>[
        IconButton(tooltip: tr(context, 'Refresh'), onPressed: _refresh, icon: const Icon(Icons.refresh)),
      ]),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!), OutlinedButton(onPressed: _refresh, child: Text(tr(context, 'Retry'))),
          ]))
        : RefreshIndicator(onRefresh: _refresh, child: ListView(
            padding: const EdgeInsets.all(16), children: <Widget>[
              Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(
                crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Container(color: Colors.white, padding: const EdgeInsets.all(6),
                    child: QrImageView(data: machine.qrPayload, size: 112)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                    Text(machine.name, style: Theme.of(context).textTheme.titleLarge),
                    Text('${machine.machineType} · ${tr(context, machine.active ? 'Active' : 'Inactive')}'),
                    if (machine.manufacturer != null) Text(machine.manufacturer!),
                    if (machine.modelNumber != null) Text('${tr(context, 'Model')}: ${machine.modelNumber}'),
                    if (machine.serialNumber != null) Text('${tr(context, 'Serial number')}: ${machine.serialNumber}'),
                    if (machine.locationDescription != null) Text('${tr(context, 'Location')}: ${machine.locationDescription}'),
                    if (machine.installationDate != null) Text('${tr(context, 'Installed')}: ${_dateText(machine.installationDate!)}'),
                    if (machine.specificationNotes != null) Text(machine.specificationNotes!),
                    SelectableText(machine.qrPayload),
                  ])),
                ],
              ))),
              const SizedBox(height: 16),
              Text(tr(context, 'Breakdown and repair history'), style: Theme.of(context).textTheme.titleLarge),
              if (_record.breakdownHistory.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(tr(context, 'No breakdown history recorded for this machine.'))),
              ..._record.breakdownHistory.map((breakdown) => Card(child: ListTile(
                title: Text(breakdown.problemDescription),
                subtitle: Text('${breakdown.status} · ${breakdown.reportedAt.toLocal()}'),
                trailing: IconButton(tooltip: tr(context, 'Spare parts'),
                  onPressed: () => _showSpareParts(breakdown.id), icon: const Icon(Icons.inventory_2_outlined)),
              ))),
              const SizedBox(height: 16),
              Row(children: <Widget>[
                Expanded(child: Text(tr(context, 'Preventive maintenance schedules'),
                  style: Theme.of(context).textTheme.titleLarge)),
                if (_canManageSchedules && machine.active) IconButton(onPressed: () => _editSchedule(),
                  tooltip: tr(context, 'Add schedule'), icon: const Icon(Icons.add_circle_outline)),
              ]),
              if (_record.schedules.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(tr(context, 'No preventive schedules have been configured.'))),
              ..._record.schedules.map((schedule) => Card(child: Padding(
                padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Row(children: <Widget>[
                    Expanded(child: Text(schedule.title, style: Theme.of(context).textTheme.titleMedium)),
                    Chip(label: Text(tr(context, schedule.active ? 'Active' : 'Inactive'))),
                  ]),
                  Text('${tr(context, 'Every')} ${schedule.intervalDays} ${tr(context, 'days')} · ${tr(context, 'Next due')}: ${_dateText(schedule.nextDueDate)}'),
                  if (schedule.instructions != null) Text(schedule.instructions!),
                  Wrap(spacing: 8, children: <Widget>[
                    if (_canInspect && machine.active && schedule.active)
                      OutlinedButton(onPressed: () => _recordInspection(schedule),
                        child: Text(tr(context, 'Record inspection'))),
                    if (_canManageSchedules)
                      OutlinedButton(onPressed: () => _editSchedule(schedule),
                        child: Text(tr(context, 'Edit schedule'))),
                  ]),
                ]),
              ))),
              const SizedBox(height: 16),
              Text(tr(context, 'Inspection history'), style: Theme.of(context).textTheme.titleLarge),
              if (_record.inspections.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(tr(context, 'No inspections have been recorded.'))),
              ..._record.inspections.map((inspection) => ListTile(
                leading: Icon(inspection.result == 'PASS' ? Icons.check_circle_outline : Icons.warning_amber_outlined),
                title: Text(tr(context, inspection.result)),
                subtitle: Text('${inspection.performedAt.toLocal()} · ${inspection.notes ?? ''}'),
              )),
            ],
          )),
    );
  }
}

