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
