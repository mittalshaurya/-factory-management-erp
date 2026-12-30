import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../quality_source_form_pdf.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../api/warehouse_models.dart' hide WarehouseCustomerReturnReceipt, WarehouseCustomerReturnQualityItem, WarehouseCustomerReturnQueueItem;
import '../app_localization.dart';

/// Standalone Quality module POC. Final HomePage navigation is deferred to
/// the separate cross-module integration pass.
class QualityManagementPage extends StatelessWidget {
  const QualityManagementPage({required this.api, required this.permissions, super.key});
  final ErpApiClient api;
  final Set<String> permissions;

  @override
  Widget build(BuildContext context) {
    final canRead = permissions.contains('quality:read');
    final canInspectInwards = permissions.contains('quality:inward:inspect');
    final canInspectFinishedBoxes = permissions.contains('quality:finished-box:inspect');
    final canReport = permissions.contains('quality:report');
    final canReview = permissions.contains('quality:special-attention:review');
    final canManageInstruments = permissions.contains('quality:instruments:manage');
    final tabs = <Widget>[];
    final pages = <Widget>[];
    if (canRead) {
      tabs.add(Tab(text: tr(context, 'Reports')));
      pages.add(_ReportsTab(api: api, canSubmit: canReport));
      tabs.add(Tab(text: tr(context, 'Pending inward')));
      pages.add(_PendingWarehouseInwardsTab(api: api, canInspect: canInspectInwards));
      tabs.add(Tab(text: tr(context, 'Finished boxes')));
      pages.add(_PendingFinishedBoxesTab(api: api, canInspect: canInspectFinishedBoxes));
      tabs.add(Tab(text: tr(context, 'Customer returns')));
      pages.add(_PendingCustomerReturnInspectionsTab(api: api, canInspect: canInspectFinishedBoxes));
      tabs.add(Tab(text: tr(context, 'Instruments')));
      pages.add(_InstrumentsTab(api: api, canManage: canManageInstruments));
    }
    if (canReport || canReview) {
      tabs.add(Tab(text: tr(context, 'Special attention')));
      pages.add(_AttentionTab(
        api: api,
        canRecordSecondary: canReport,
        canAdminReview: canReview,
      ));
    }
    if (canReport) {
      tabs.add(Tab(text: tr(context, 'Glue inspection')));
      pages.add(_GlueTab(api: api));
      tabs.add(Tab(text: tr(context, 'PDI')));
      pages.add(_PdiTab(api: api));
      tabs.add(Tab(text: tr(context, 'Incoming kraft paper')));
      pages.add(_IncomingKraftTab(api: api));
    }
    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(tr(context, 'Quality Management'))),
        body: Center(child: Text(tr(context, 'Your account has no Quality permissions.'))),
      );
    }
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'Quality Management')),
          bottom: TabBar(isScrollable: true, tabs: tabs),
        ),
        body: TabBarView(children: pages),
      ),
    );
  }
}


class _PendingFinishedBoxesTab extends StatefulWidget {
  const _PendingFinishedBoxesTab({required this.api, required this.canInspect});
  final ErpApiClient api;
  final bool canInspect;

  @override
  State<_PendingFinishedBoxesTab> createState() => _PendingFinishedBoxesTabState();
}

class _PendingFinishedBoxesTabState extends State<_PendingFinishedBoxesTab> {
  bool loading = true;
  String? error;
  List<WarehousePendingQualityBoxView> boxes = const [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listPendingQualityFinishedBoxes();
      if (mounted) setState(() => boxes = result);
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> inspect(WarehousePendingQualityBoxView box) async {
    List<Map<String, dynamic>> history = const [];
    try {
      history = await widget.api.listQualityFinishedBoxInspectionsForBox(box.boxId);
    } on ApiException catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(exception.message)),
        );
      }
      return;
    }
    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _QualityFinishedBoxInspectionDialog(
        api: widget.api, box: box, history: history,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'Finished-box Quality inspection recorded.'))),
      );
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? _ErrorPanel(message: error!, retry: load)
              : RefreshIndicator(
                  onRefresh: load,
                  child: boxes.isEmpty
                      ? ListView(children: <Widget>[
                          const SizedBox(height: 100),
                          Center(child: Text(tr(context, 'No finished boxes are awaiting Quality inspection.'))),
                        ])
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            Text(tr(context, 'Pending and held finished boxes'),
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            ...boxes.map((box) => Card(
                              child: ListTile(
                                title: Text('${box.boxCode} · ${box.itemName} (${box.itemCode})'),
                                subtitle: Text(
                                  '${tr(context, 'Status')}: ${tr(context, box.status)}\n'
                                  '${tr(context, 'Batch')}: ${box.batchReference}\n'
                                  '${tr(context, 'Production Job Card')}: ${box.productionJobCardReference}\n'
                                  '${tr(context, 'Storage location')}: ${box.locationCode}',
                                ),
                                isThreeLine: true,
                                trailing: widget.canInspect
                                  ? FilledButton(
                                      onPressed: () => inspect(box),
                                      child: Text(tr(context, 'Inspect')),
                                    )
                                  : const Icon(Icons.pending_actions_outlined),
                              ),
                            )),
                          ],
                        ),
                ),
    );
  }
}

class _QualityFinishedBoxInspectionDialog extends StatefulWidget {
  const _QualityFinishedBoxInspectionDialog({
    required this.api, required this.box, required this.history,
  });
  final ErpApiClient api;
  final WarehousePendingQualityBoxView box;
  final List<Map<String, dynamic>> history;

  @override
  State<_QualityFinishedBoxInspectionDialog> createState() =>
      _QualityFinishedBoxInspectionDialogState();
}

class _QualityFinishedBoxInspectionDialogState extends State<_QualityFinishedBoxInspectionDialog> {
  final notes = TextEditingController();
  String disposition = 'APPROVED';
  String? error;
  bool saving = false;
  late final String idempotencyKey;

  @override
  void initState() {
    super.initState();
    idempotencyKey = 'finished-box-${widget.box.boxId}-${DateTime.now().microsecondsSinceEpoch}';
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (notes.text.trim().isEmpty) {
      setState(() => error = tr(context, 'Record the inspection findings.'));
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await widget.api.recordQualityFinishedBoxInspection(
        warehouseFinishedBoxId: widget.box.boxId,
        idempotencyKey: idempotencyKey,
        disposition: disposition,
        inspectionNotes: notes.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.box;
    return AlertDialog(
      title: Text(tr(context, 'Finished-box Quality inspection')),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(box.boxCode, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${box.itemName} (${box.itemCode})'),
              Text('${tr(context, 'Batch')}: ${box.batchReference}'),
              Text('${tr(context, 'Production Job Card')}: ${box.productionJobCardReference}'),
              Text('${tr(context, 'Current status')}: ${tr(context, box.status)}'),
              if (widget.history.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(tr(context, 'Previous inspection history'),
                    style: Theme.of(context).textTheme.titleSmall),
                ...widget.history.map((entry) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, (entry['disposition'] ?? '').toString())),
                  subtitle: Text('${entry['inspectedAt'] ?? ''} · ${entry['inspectionNotes'] ?? ''}'),
                )),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: disposition,
                decoration: InputDecoration(labelText: tr(context, 'Disposition')),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'APPROVED', child: Text(tr(context, 'Approve'))),
                  DropdownMenuItem(value: 'HELD', child: Text(tr(context, 'Hold'))),
                  DropdownMenuItem(value: 'REJECTED', child: Text(tr(context, 'Reject'))),
                ],
                onChanged: saving ? null : (value) {
                  if (value != null) setState(() => disposition = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notes,
                maxLength: 2000,
                minLines: 3,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: tr(context, 'Inspection findings'),
                  alignLabelWithHint: true,
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(false),
          child: Text(tr(context, 'Cancel')),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: saving
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(tr(context, 'Save disposition')),
        ),
      ],
    );
  }
}

class _PendingWarehouseInwardsTab extends StatefulWidget {
  const _PendingWarehouseInwardsTab({required this.api, required this.canInspect});
  final ErpApiClient api;
  final bool canInspect;

  @override
  State<_PendingWarehouseInwardsTab> createState() => _PendingWarehouseInwardsTabState();
}

class _PendingWarehouseInwardsTabState extends State<_PendingWarehouseInwardsTab> {
  bool loading = true;
  String? error;
  List<WarehouseInwardView> inwards = const [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listPendingQualityWarehouseInwards();
      if (mounted) setState(() => inwards = result);
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> inspect(WarehouseInwardView inward) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _QualityInwardInspectionDialog(api: widget.api, inward: inward),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'Quality inward inspection recorded.'))),
      );
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? _ErrorPanel(message: error!, retry: load)
              : RefreshIndicator(
                  onRefresh: load,
                  child: inwards.isEmpty
                      ? ListView(
                          children: <Widget>[
                            const SizedBox(height: 100),
                            Center(child: Text(tr(context, 'No inward records are awaiting Quality inspection.'))),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            Text(tr(context, 'Awaiting Quality inspection'),
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            ...inwards.map((inward) => Card(
                                  child: ListTile(
                                    title: Text('${inward.itemName} (${inward.itemCode})'),
                                    subtitle: Text(
                                      '${tr(context, 'Goods receipt')}: ${inward.goodsReceiptId}\n'
                                      '${tr(context, 'Source quantity')}: ${inward.sourceQuantity} ${inward.sourceUnitCode}\n'
                                      '${tr(context, 'Checked quantity')}: ${inward.checkedQuantity} ${inward.checkedUnitCode}\n'
                                      '${tr(context, 'Storage location')}: ${inward.locationCode}'
                                      '${inward.discrepancyNote == null ? '' : '\n${inward.discrepancyNote}'}',
                                    ),
                                    isThreeLine: true,
                                    trailing: widget.canInspect
                                        ? FilledButton(
                                            onPressed: () => inspect(inward),
                                            child: Text(tr(context, 'Inspect')),
                                          )
                                        : const Icon(Icons.pending_actions_outlined),
                                  ),
                                )),
                          ],
                        ),
                ),
    );
  }
}

class _QualityInwardInspectionDialog extends StatefulWidget {
  const _QualityInwardInspectionDialog({required this.api, required this.inward});
  final ErpApiClient api;
  final WarehouseInwardView inward;

  @override
  State<_QualityInwardInspectionDialog> createState() => _QualityInwardInspectionDialogState();
}

class _QualityInwardInspectionDialogState extends State<_QualityInwardInspectionDialog> {
  final notes = TextEditingController();
  late final TextEditingController acceptedQuantity;
  String disposition = 'ACCEPT';
  String? error;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    acceptedQuantity = TextEditingController(text: widget.inward.checkedQuantity);
  }

  @override
  void dispose() {
    notes.dispose();
    acceptedQuantity.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (notes.text.trim().isEmpty) {
      setState(() => error = tr(context, 'Record the inspection findings.'));
      return;
    }
    final quantity = num.tryParse(acceptedQuantity.text.trim());
    if (quantity == null || quantity < 0 || quantity > num.parse(widget.inward.checkedQuantity)) {
      setState(() => error = tr(context, 'Enter a valid accepted quantity not exceeding the checked quantity.'));
      return;
    }
    if (disposition == 'ACCEPT' && quantity <= 0) {
      setState(() => error = tr(context, 'An accepted decision requires a positive quantity.'));
      return;
    }
    if (disposition != 'ACCEPT' && quantity != 0) {
      setState(() => error = tr(context, 'Hold and Reject require zero accepted quantity.'));
      return;
    }

    setState(() { saving = true; error = null; });
    try {
      await widget.api.recordQualityInwardInspection(
        warehouseInwardId: widget.inward.id,
        disposition: disposition,
        acceptedQuantity: acceptedQuantity.text.trim(),
        inspectionNotes: notes.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inward = widget.inward;
    return AlertDialog(
      title: Text(tr(context, 'Record inward inspection')),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${inward.itemName} (${inward.itemCode})',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${tr(context, 'Checked quantity')}: ${inward.checkedQuantity} ${inward.checkedUnitCode}'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: disposition,
                decoration: InputDecoration(labelText: tr(context, 'Disposition')),
                items: [
                  DropdownMenuItem(value: 'ACCEPT', child: Text(tr(context, 'Accept'))),
                  DropdownMenuItem(value: 'HOLD', child: Text(tr(context, 'Hold'))),
                  DropdownMenuItem(value: 'REJECT', child: Text(tr(context, 'Reject'))),
                ],
                onChanged: saving ? null : (value) {
                  if (value == null) return;
                  setState(() {
                    disposition = value;
                    acceptedQuantity.text = value == 'ACCEPT' ? inward.checkedQuantity : '0';
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: acceptedQuantity,
                enabled: !saving && disposition == 'ACCEPT',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: tr(context, 'Accepted quantity'),
                  helperText: inward.checkedUnitCode,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notes,
                enabled: !saving,
                minLines: 3,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: tr(context, 'Inspection findings and reason'),
                  alignLabelWithHint: true,
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(false),
          child: Text(tr(context, 'Cancel')),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(tr(context, 'Record decision')),
        ),
      ],
    );
  }
}

class _ReportsTab extends StatefulWidget {
  const _ReportsTab({required this.api, required this.canSubmit});
  final ErpApiClient api;
  final bool canSubmit;
  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> reports = const [];
  final jobCardFilter = TextEditingController();
  DateTime? reportDateFilter;

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { jobCardFilter.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listQualityReports(
        reportDate: reportDateFilter,
        jobCardReference: jobCardFilter.text.trim(),
      );
      if (mounted) setState(() => reports = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: reportDateFilter ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => reportDateFilter = picked);
    await load();
  }

  Future<void> clearFilters() async {
    jobCardFilter.clear();
    setState(() => reportDateFilter = null);
    await load();
  }

  Future<void> create() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => _NewReportDialog(api: widget.api));
    if (saved == true) await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: jobCardFilter,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Search Job Card'),
                      suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: load),
                    ),
                    onSubmitted: (_) => load(),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(reportDateFilter == null
                      ? tr(context, 'Filter by date')
                      : reportDateFilter!.toIso8601String().substring(0, 10)),
                ),
                TextButton(onPressed: clearFilters, child: Text(tr(context, 'Clear filters'))),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? _ErrorPanel(message: error!, retry: load)
                    : reports.isEmpty
                        ? Center(child: Text(tr(context, 'No Quality reports found.')))
                        : RefreshIndicator(
                            onRefresh: load,
                            child: ListView.builder(
                              itemCount: reports.length,
                              itemBuilder: (context, index) {
                                final item = reports[index];
                                final observations = item['observations'] as List<dynamic>? ?? const [];
                                return ListTile(
                                  leading: Icon(item['status'] == 'FLAGGED' ? Icons.warning_amber : Icons.fact_check_outlined),
                                  title: Text(item['jobCardReference'].toString()),
                                  subtitle: Text(item['formType'].toString() + ' · ' + item['reportDate'].toString() + ' · ' + observations.length.toString() + ' observations'),
                                  trailing: Chip(label: Text(item['status'].toString())),
                                  onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(
                                    title: Text(item['jobCardReference'].toString()),
                                    content: SizedBox(width: 600, child: ListView(
                                      shrinkWrap: true,
                                      children: [
                                        if (item['remarks'] != null && item['remarks'].toString().isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 12),
                                            child: Text('Remarks: ${item['remarks']}'),
                                          ),
                                        ...observations.map((raw) {
                                          final row = Map<String, dynamic>.from(raw as Map);
                                          return ListTile(
                                            dense: true,
                                            title: Text(row['parameterLabel'].toString() + ' · Sample ' + row['observationSlot'].toString()),
                                            subtitle: Text(row['valueText']?.toString() ?? row['valueNumeric']?.toString() ?? ''),
                                            trailing: Text(row['deviationStatus']?.toString() ?? ''),
                                          );
                                        }),
                                      ],
                                    )),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Printing.layoutPdf(
                                          onLayout: (format) => QualitySourceFormPdf.buildJobReport(item, format),
                                        ),
                                        child: Text(tr(context, 'Print report')),
                                      ),
                                      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Close'))),
                                    ],
                                  )),
                                );
                              },
                            ),
                          ),
          ),
        ]),
        floatingActionButton: widget.canSubmit
            ? FloatingActionButton.extended(
                onPressed: loading ? null : create,
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'New inspection')),
              )
            : null,
      );
}

class _NewReportDialog extends StatefulWidget {
  const _NewReportDialog({required this.api});
  final ErpApiClient api;
  @override
  State<_NewReportDialog> createState() => _NewReportDialogState();
}

class _NewReportDialogState extends State<_NewReportDialog> {
  final formKey = GlobalKey<FormState>();
  final jobCard = TextEditingController();
  final jobName = TextEditingController();
  final batch = TextEditingController();
  final shift = TextEditingController();
  final reportTime = TextEditingController();
  final remarks = TextEditingController();
  final values = <String, TextEditingController>{};
  final deviations = <String, String>{};
  final sampleTimes = <int, DateTime?>{};
  List<Map<String, dynamic>> forms = const [];
  Map<String, dynamic>? selected;
  DateTime reportDate = DateTime.now();
  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() { super.initState(); loadForms(); }

  Future<void> loadForms() async {
    try {
      final all = await widget.api.listQualityForms();
      final eligible = all.where((f) => f['jobCardRequired'] == true && f['observationSlots'] == 5).toList();
      if (!mounted) return;
      setState(() {
        forms = eligible;
        selected = eligible.isEmpty ? null : eligible.first;
        shift.text = selected?['type'] == 'BOARD_LINE_INSPECTION' ? 'DAY' : '';
        loading = false;
      });
      resetFields();
    } on ApiException catch (e) {
      if (mounted) setState(() { error = e.message; loading = false; });
    }
  }

  void resetFields() {
    for (final c in values.values) { c.dispose(); }
    values.clear();
    deviations.clear();
    sampleTimes.clear();
    final params = selected?['parameters'] as List<dynamic>? ?? const [];
    for (final raw in params) {
      final field = Map<String, dynamic>.from(raw as Map);
      final code = field['code'].toString();
      for (int slot = 1; slot <= 5; slot++) {
        final key = code + ':' + slot.toString();
        values[key] = TextEditingController();
        deviations[key] = 'NOT_ASSESSED';
      }
    }
  }

  @override
  void dispose() {
    jobCard.dispose(); jobName.dispose(); batch.dispose(); shift.dispose(); reportTime.dispose(); remarks.dispose();
    for (final c in values.values) { c.dispose(); }
    super.dispose();
  }

  String dateOnly(DateTime d) => d.year.toString().padLeft(4, '0') + '-' +
      d.month.toString().padLeft(2, '0') + '-' + d.day.toString().padLeft(2, '0');

  Future<void> submit() async {
    if (!formKey.currentState!.validate() || selected == null) return;
    final orderedTimes = sampleTimes.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (int index = 1; index < orderedTimes.length; index++) {
      if (!orderedTimes[index].value!.isAfter(orderedTimes[index - 1].value!)) {
        setState(() => error = tr(context, 'Recorded sample times must be distinct and chronological.'));
        return;
      }
    }
    final observations = <Map<String, Object?>>[];
    final params = selected!['parameters'] as List<dynamic>? ?? const [];
    for (final raw in params) {
      final field = Map<String, dynamic>.from(raw as Map);
      final code = field['code'].toString();
      var groupTouched = false;
      for (int slot = 1; slot <= 5; slot++) {
        final key = code + ':' + slot.toString();
        final value = values[key]!.text.trim();
        final assessment = deviations[key] ?? 'NOT_ASSESSED';
        if (value.isNotEmpty || assessment != 'NOT_ASSESSED') groupTouched = true;
      }
      if (!groupTouched) continue;
      for (int slot = 1; slot <= 5; slot++) {
        final key = code + ':' + slot.toString();
        final value = values[key]!.text.trim();
        final assessment = deviations[key] ?? 'NOT_ASSESSED';
        if (value.isEmpty && assessment != 'NOT_APPLICABLE') {
          setState(() => error = 'Complete all five observations for ' + field['label'].toString() + ', or mark an empty slot N/A.');
          return;
        }
        observations.add(<String, Object?>{
          'parameterCode': code,
          'observationSlot': slot,
          'valueText': value.isEmpty ? 'N/A' : value,
          'deviationStatus': assessment,
          if (sampleTimes[slot] != null) 'observedAt': sampleTimes[slot]!.toUtc().toIso8601String(),
        });
      }
    }
    if (observations.isEmpty) {
      setState(() => error = 'Enter at least one complete parameter observation set.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await widget.api.submitQualityReport(<String, Object?>{
        'formType': selected!['type'],
        'reportDate': dateOnly(reportDate),
        'jobCardReference': jobCard.text.trim(),
        if (jobName.text.trim().isNotEmpty) 'jobName': jobName.text.trim(),
        if (batch.text.trim().isNotEmpty) 'batchReference': batch.text.trim(),
        if (shift.text.trim().isNotEmpty) 'shiftLabel': shift.text.trim(),
        if (reportTime.text.trim().isNotEmpty) 'reportTime': reportTime.text.trim(),
        if (remarks.text.trim().isNotEmpty) 'remarks': remarks.text.trim(),
        'observations': observations,
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
        child: SizedBox(
          width: 900, height: 760,
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Expanded(child: Text(tr(context, 'New Quality inspection'), style: Theme.of(context).textTheme.titleLarge)),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ]),
                  ),
                  Expanded(child: Form(
                    key: formKey,
                    child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
                      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      DropdownButtonFormField<String>(
                        value: selected?['type']?.toString(),
                        decoration: InputDecoration(labelText: tr(context, 'Inspection form')),
                        items: forms.map((f) => DropdownMenuItem(value: f['type'].toString(), child: Text(f['displayName'].toString()))).toList(),
                        onChanged: saving ? null : (v) {
                          setState(() {
                            selected = forms.firstWhere((f) => f['type'] == v);
                            // Only the source Board Line form is pre-labelled DAY.
                            shift.text = v == 'BOARD_LINE_INSPECTION' ? 'DAY' : '';
                            resetFields();
                          });
                        },
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Report date: ' + dateOnly(reportDate)),
                        trailing: IconButton(icon: const Icon(Icons.calendar_month), onPressed: saving ? null : () async {
                          final d = await showDatePicker(context: context, initialDate: reportDate, firstDate: DateTime(2000), lastDate: DateTime(2200));
                          if (d != null) setState(() { reportDate = d; sampleTimes.clear(); });
                        }),
                      ),
                      TextFormField(controller: jobCard, decoration: InputDecoration(labelText: tr(context, 'Job Card No.')), validator: (v) => v == null || v.trim().isEmpty ? tr(context, 'Required') : null),
                      TextFormField(controller: jobName, decoration: InputDecoration(labelText: tr(context, 'Job name'))),
                      TextFormField(controller: batch, decoration: InputDecoration(labelText: tr(context, 'Batch No.'))),
                      Row(children: [
                        Expanded(child: TextFormField(controller: shift, decoration: InputDecoration(labelText: tr(context, 'Shift')))),
                        const SizedBox(width: 12),
                        Expanded(child: TextFormField(controller: reportTime, decoration: InputDecoration(labelText: tr(context, 'Time'))),
                        ),
                      ]),
                      TextFormField(
                        controller: remarks,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 2000,
                        decoration: InputDecoration(labelText: tr(context, 'Remarks')),
                      ),
                      const SizedBox(height: 12),
                      Text(tr(context, 'Sample times (optional)'), style: Theme.of(context).textTheme.titleMedium),
                      for (int slot = 1; slot <= 5; slot++)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Sample ' + slot.toString()),
                          subtitle: Text(sampleTimes[slot] == null
                              ? tr(context, 'Time not recorded')
                              : sampleTimes[slot]!.toLocal().toString()),
                          trailing: IconButton(
                            icon: const Icon(Icons.schedule),
                            onPressed: saving ? null : () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.now(),
                              );
                              if (time != null) {
                                setState(() {
                                  sampleTimes[slot] = DateTime(
                                    reportDate.year, reportDate.month, reportDate.day,
                                    time.hour, time.minute,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(tr(context, 'Five separate observations for every parameter'), style: Theme.of(context).textTheme.titleMedium),
                      for (final raw in (selected?['parameters'] as List<dynamic>? ?? const []))
                        _ParameterEditor(
                          field: Map<String, dynamic>.from(raw as Map),
                          controllers: values,
                          deviations: deviations,
                          enabled: !saving,
                          onChanged: (key, value) => setState(() => deviations[key] = value),
                        ),
                    ]),
                  )),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: saving ? null : submit, child: Text(saving ? tr(context, 'Submitting…') : tr(context, 'Submit report'))),
                    ]),
                  ),
                ]),
        ),
      );
}

class _ParameterEditor extends StatelessWidget {
  const _ParameterEditor({required this.field, required this.controllers, required this.deviations, required this.enabled, required this.onChanged});
  final Map<String, dynamic> field;
  final Map<String, TextEditingController> controllers;
  final Map<String, String> deviations;
  final bool enabled;
  final void Function(String, String) onChanged;

  @override
  Widget build(BuildContext context) {
    final code = field['code'].toString();
    final specification = field['sourceSpecification']?.toString() ?? '';
    final method = field['testMethod']?.toString() ?? '';
    return Card(child: ExpansionTile(
      title: Text(field['label'].toString()),
      subtitle: Text([if (specification.isNotEmpty) specification, if (method.isNotEmpty) method].join(' · ')),
      children: [
        for (int slot = 1; slot <= 5; slot++)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              SizedBox(width: 24, child: Text(slot.toString())),
              Expanded(child: TextFormField(
                controller: controllers[code + ':' + slot.toString()],
                enabled: enabled,
                decoration: InputDecoration(labelText: 'Observation ' + slot.toString()),
              )),
              const SizedBox(width: 8),
              SizedBox(width: 145, child: DropdownButtonFormField<String>(
                value: deviations[code + ':' + slot.toString()] ?? 'NOT_ASSESSED',
                decoration: const InputDecoration(labelText: 'Assessment'),
                items: const [
                  DropdownMenuItem(value: 'NOT_ASSESSED', child: Text('Not assessed')),
                  DropdownMenuItem(value: 'PASS', child: Text('Pass')),
                  DropdownMenuItem(value: 'FAIL', child: Text('Fail')),
                  DropdownMenuItem(value: 'NOT_APPLICABLE', child: Text('N/A')),
                ],
                onChanged: enabled ? (v) => onChanged(code + ':' + slot.toString(), v ?? 'NOT_ASSESSED') : null,
              )),
            ]),
          ),
      ],
    ));
  }
}

class _AttentionTab extends StatefulWidget {
  const _AttentionTab({required this.api, required this.canRecordSecondary, required this.canAdminReview});
  final ErpApiClient api;
  final bool canRecordSecondary;
  final bool canAdminReview;
  @override
  State<_AttentionTab> createState() => _AttentionTabState();
}

class _AttentionTabState extends State<_AttentionTab> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> cases = const [];
  Map<String, dynamic>? monthly;
  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listQualitySpecialAttention();
      final summary = widget.canAdminReview
          ? await widget.api.getQualitySpecialAttentionMonthly(DateTime.now().year, DateTime.now().month)
          : null;
      if (mounted) setState(() { cases = result; monthly = summary; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> recordSecondary(Map<String, dynamic> item) async {
    final draft = await showDialog<_SecondaryDraft>(context: context, builder: (_) => const _SecondaryDialog());
    if (draft == null) return;
    try {
      await widget.api.recordQualitySecondaryInspection(
        caseId: item['caseId'].toString(),
        reportDetails: <String, Object?>{'findings': draft.findings},
        inspectorDecision: draft.decision,
        decisionReason: draft.reason,
      );
      await load();
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> recordAdminReview(Map<String, dynamic> item) async {
    try {
      final draft = await showDialog<_AdminReviewDraft>(context: context, builder: (_) => const _AdminReviewDialog());
      if (draft == null) return;
      String? secondaryInspectionId;
      if (draft.action != 'MARK_UNATTENDED') {
        final secondary = await widget.api.getLatestQualitySecondaryInspection(item['caseId'].toString());
        secondaryInspectionId = secondary['id'].toString();
      }
      await widget.api.recordQualityAdminReview(
        caseId: item['caseId'].toString(),
        secondaryInspectionId: secondaryInspectionId,
        action: draft.action,
        reason: draft.reason,
      );
      await load();
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => loading
      ? const Center(child: CircularProgressIndicator())
      : error != null
          ? _ErrorPanel(message: error!, retry: load)
          : RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    children: [
                      if (monthly != null)
                        Card(
                          margin: const EdgeInsets.all(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(tr(context, 'This month'), style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Wrap(spacing: 16, runSpacing: 8, children: [
                                Text('Total: ${monthly!['total']}'),
                                Text('Open: ${monthly!['open']}'),
                                Text('Secondary: ${monthly!['secondaryRecorded']}'),
                                Text('Passed: ${monthly!['passed']}'),
                                Text('Failed: ${monthly!['failed']}'),
                                Text('Unattended: ${monthly!['unattended']}'),
                              ]),
                            ]),
                          ),
                        ),
                      if (cases.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text(tr(context, 'No special-attention cases.'))),
                        ),
                      ...cases.map((item) {
                        final status = item['status'].toString();
                        return ListTile(
                          leading: const Icon(Icons.warning_amber, color: Colors.orange),
                          title: Text(item['jobCardReference'].toString()),
                          subtitle: Text(item['flaggedReason'].toString() + '\n' + item['formType'].toString() + ' · ' + item['reportDate'].toString() + ' · Hold: ' + item['holdScope'].toString()),
                          isThreeLine: true,
                          trailing: SizedBox(
                            width: 170,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Chip(label: Text(status)),
                                if (status == 'OPEN' && widget.canRecordSecondary)
                                  TextButton(onPressed: () => recordSecondary(item), child: Text(tr(context, 'Secondary inspect'))),
                                if ((status == 'SECONDARY_RECORDED' || status == 'OPEN') && widget.canAdminReview)
                                  TextButton(onPressed: () => recordAdminReview(item), child: Text(tr(context, 'Admin review'))),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
}

class _SecondaryDraft {
  const _SecondaryDraft(this.findings, this.decision, this.reason);
  final String findings;
  final String decision;
  final String reason;
}

class _SecondaryDialog extends StatefulWidget {
  const _SecondaryDialog();
  @override
  State<_SecondaryDialog> createState() => _SecondaryDialogState();
}

class _SecondaryDialogState extends State<_SecondaryDialog> {
  final findings = TextEditingController();
  final reason = TextEditingController();
  String decision = 'FURTHER_REVIEW';
  @override
  void dispose() { findings.dispose(); reason.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr(context, 'Secondary inspection')),
        content: SizedBox(
          width: 460,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: findings, maxLines: 3, decoration: InputDecoration(labelText: tr(context, 'Inspection findings'))),
            DropdownButtonFormField<String>(
              value: decision,
              decoration: InputDecoration(labelText: tr(context, 'Inspector recommendation')),
              items: const [
                DropdownMenuItem(value: 'RECOMMEND_PASS', child: Text('Recommend pass')),
                DropdownMenuItem(value: 'RECOMMEND_FAIL', child: Text('Recommend fail')),
                DropdownMenuItem(value: 'FURTHER_REVIEW', child: Text('Further review')),
              ],
              onChanged: (v) => setState(() => decision = v ?? 'FURTHER_REVIEW'),
            ),
            TextField(controller: reason, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(context, 'Reason'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
          FilledButton(
            onPressed: reason.text.trim().isEmpty ? null : () => Navigator.pop(context, _SecondaryDraft(findings.text.trim(), decision, reason.text.trim())),
            child: Text(tr(context, 'Record inspection')),
          ),
        ],
      );
}

class _AdminReviewDraft {
  const _AdminReviewDraft(this.action, this.reason);
  final String action;
  final String reason;
}

class _AdminReviewDialog extends StatefulWidget {
  const _AdminReviewDialog();
  @override
  State<_AdminReviewDialog> createState() => _AdminReviewDialogState();
}

class _AdminReviewDialogState extends State<_AdminReviewDialog> {
  final reason = TextEditingController();
  String action = 'ACCEPT_PASS';
  @override
  void dispose() { reason.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr(context, 'Admin Quality decision')),
        content: SizedBox(
          width: 460,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: action,
              decoration: InputDecoration(labelText: tr(context, 'Decision')),
              items: const [
                DropdownMenuItem(value: 'ACCEPT_PASS', child: Text('Accept pass')),
                DropdownMenuItem(value: 'ACCEPT_FAIL', child: Text('Accept fail')),
                DropdownMenuItem(value: 'OVERRIDE_PASS', child: Text('Override to pass')),
                DropdownMenuItem(value: 'OVERRIDE_FAIL', child: Text('Override to fail')),
                DropdownMenuItem(value: 'RETURN_FOR_REVIEW', child: Text('Return for review')),
                DropdownMenuItem(value: 'MARK_UNATTENDED', child: Text('Mark unattended')),
              ],
              onChanged: (v) => setState(() => action = v ?? 'ACCEPT_PASS'),
            ),
            TextField(controller: reason, onChanged: (_) => setState(() {}), maxLines: 3, decoration: InputDecoration(labelText: tr(context, 'Reason (required)'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
          FilledButton(
            onPressed: reason.text.trim().isEmpty ? null : () => Navigator.pop(context, _AdminReviewDraft(action, reason.text.trim())),
            child: Text(tr(context, 'Record decision')),
          ),
        ],
      );
}

class _InstrumentsTab extends StatefulWidget {
  const _InstrumentsTab({required this.api, required this.canManage});
  final ErpApiClient api;
  final bool canManage;
  @override
  State<_InstrumentsTab> createState() => _InstrumentsTabState();
}

class _InstrumentsTabState extends State<_InstrumentsTab> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> instruments = const [];
  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listQualityInstruments();
      if (mounted) setState(() => instruments = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> createInstrument() async {
    final draft = await showDialog<_InstrumentDraft>(context: context, builder: (_) => const _InstrumentDialog());
    if (draft == null) return;
    try {
      await widget.api.createQualityInstrument(
        instrumentName: draft.name,
        manufacturer: draft.manufacturer,
        instrumentLocation: draft.location,
      );
      await load();
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  Future<void> addCalibration(Map<String, dynamic> instrument) async {
    final draft = await showDialog<_CalibrationDraft>(context: context, builder: (_) => const _CalibrationDialog());
    if (draft == null) return;
    try {
      await widget.api.addQualityCalibration(
        instrumentId: instrument['id'].toString(),
        certificateNumber: draft.certificate,
        calibrationDate: draft.calibrationDate,
        dueDate: draft.dueDate,
        reviewDate: draft.reviewDate,
      );
      await load();
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? _ErrorPanel(message: error!, retry: load)
                : instruments.isEmpty
                    ? Center(child: Text(tr(context, 'No instruments registered.')))
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView.builder(
                          itemCount: instruments.length,
                          itemBuilder: (context, index) {
                            final item = instruments[index];
                            final calibrations = item['calibrations'] as List<dynamic>? ?? const [];
                            return ExpansionTile(
                              leading: const Icon(Icons.straighten),
                              title: Text(item['instrumentName'].toString()),
                              subtitle: Text((item['manufacturer'] ?? '').toString() + ' · ' + (item['instrumentLocation'] ?? '').toString()),
                              children: [
                                for (final raw in calibrations)
                                  ListTile(
                                    dense: true,
                                    title: Text('Certificate ' + raw['certificateNumber'].toString()),
                                    subtitle: Text('Calibrated ' + raw['calibrationDate'].toString() + ' · Due ' + raw['dueDate'].toString() +
                                        (raw['reviewedByUsername'] == null ? '' : ' · Reviewed by ' + raw['reviewedByUsername'].toString())),
                                  ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => Printing.layoutPdf(
                                      onLayout: (format) => QualitySourceFormPdf.buildInstrumentCalibrationRegister(item, format),
                                    ),
                                    icon: const Icon(Icons.print),
                                    label: Text(tr(context, 'Print record')),
                                  ),
                                ),
                                if (widget.canManage)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () => addCalibration(item),
                                      icon: const Icon(Icons.add),
                                      label: Text(tr(context, 'Add calibration')),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
        floatingActionButton: widget.canManage
            ? FloatingActionButton.extended(
                onPressed: loading ? null : createInstrument,
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'Register instrument')),
              )
            : null,
      );
}

class _InstrumentDraft {
  const _InstrumentDraft(this.name, this.manufacturer, this.location);
  final String name;
  final String manufacturer;
  final String location;
}

class _InstrumentDialog extends StatefulWidget {
  const _InstrumentDialog();
  @override
  State<_InstrumentDialog> createState() => _InstrumentDialogState();
}

class _InstrumentDialogState extends State<_InstrumentDialog> {
  final name = TextEditingController();
  final manufacturer = TextEditingController();
  final location = TextEditingController();
  @override
  void dispose() { name.dispose(); manufacturer.dispose(); location.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr(context, 'Register instrument')),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(context, 'Instrument name'))),
          TextField(controller: manufacturer, decoration: InputDecoration(labelText: tr(context, 'Manufacturer'))),
          TextField(controller: location, decoration: InputDecoration(labelText: tr(context, 'Instrument location'))),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
          FilledButton(
            onPressed: name.text.trim().isEmpty ? null : () => Navigator.pop(context, _InstrumentDraft(name.text.trim(), manufacturer.text.trim(), location.text.trim())),
            child: Text(tr(context, 'Save')),
          ),
        ],
      );
}

class _CalibrationDraft {
  const _CalibrationDraft(this.certificate, this.calibrationDate, this.dueDate, this.reviewDate);
  final String certificate;
  final DateTime calibrationDate;
  final DateTime dueDate;
  final DateTime? reviewDate;
}

class _CalibrationDialog extends StatefulWidget {
  const _CalibrationDialog();
  @override
  State<_CalibrationDialog> createState() => _CalibrationDialogState();
}

class _CalibrationDialogState extends State<_CalibrationDialog> {
  final certificate = TextEditingController();
  DateTime calibration = DateTime.now();
  DateTime? due;
  DateTime? review;
  @override
  void dispose() { certificate.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr(context, 'Record calibration')),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: certificate, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: tr(context, 'Certificate number'))),
          ListTile(
            title: Text('Calibration date: ' + calibration.toIso8601String().substring(0, 10)),
            trailing: const Icon(Icons.calendar_month),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: calibration, firstDate: DateTime(2000), lastDate: DateTime(2200));
              if (d != null) setState(() => calibration = d);
            },
          ),
          ListTile(
            title: Text(due == null ? tr(context, 'Due date (required)') : 'Due date: ' + due!.toIso8601String().substring(0, 10)),
            trailing: const Icon(Icons.event),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: due ?? calibration, firstDate: calibration, lastDate: DateTime(2200));
              if (d != null) setState(() => due = d);
            },
          ),
          ListTile(
            title: Text(review == null ? tr(context, 'Review date (optional)') : 'Review date: ' + review!.toIso8601String().substring(0, 10)),
            trailing: const Icon(Icons.rate_review_outlined),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: review ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime(2200));
              if (d != null) setState(() => review = d);
            },
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
          FilledButton(
            onPressed: certificate.text.trim().isEmpty || due == null || due!.isBefore(calibration) || (review != null && review!.isBefore(calibration))
                ? null
                : () => Navigator.pop(context, _CalibrationDraft(certificate.text.trim(), calibration, due!, review)),
            child: Text(tr(context, 'Save')),
          ),
        ],
      );
}

class _GlueTab extends StatefulWidget {
  const _GlueTab({required this.api});
  final ErpApiClient api;
  @override
  State<_GlueTab> createState() => _GlueTabState();
}

class _GlueTabState extends State<_GlueTab> {
  bool loading = true;
  bool saving = false;
  String? error;
  List<Map<String, dynamic>> reports = const [];

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listGlueInspections();
      if (mounted) setState(() => reports = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> create() async {
    final body = await showDialog<Map<String, Object?>>(context: context, builder: (_) => const _GlueDialog());
    if (body == null) return;
    setState(() { saving = true; error = null; });
    try {
      await widget.api.submitGlueInspection(body);
      await load();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? _ErrorPanel(message: error!, retry: load)
                : reports.isEmpty
                    ? Center(child: Text(tr(context, 'No Glue Inspection reports found.')))
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(tr(context, 'Glue Inspection is a separate hourly form with twelve rows.')),
                            ),
                            for (final report in reports)
                              ListTile(
                                leading: const Icon(Icons.science_outlined),
                                title: Text('Glue Inspection · ' + report['reportDate'].toString()),
                                subtitle: Text('Prepared by account ' + report['preparedByAccountId'].toString() +
                                    ' · ' + ((report['entries'] as List<dynamic>? ?? const []).length).toString() + ' hourly rows'),
                                onTap: () => showDialog<void>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: Text('Glue Inspection · ' + report['reportDate'].toString()),
                                    content: SizedBox(
                                      width: 650,
                                      child: ListView(
                                        shrinkWrap: true,
                                        children: [
                                          for (final raw in (report['entries'] as List<dynamic>? ?? const []))
                                            ListTile(
                                              dense: true,
                                              title: Text('Row ' + raw['rowNumber'].toString() + ' · ' + raw['timeLabel'].toString()),
                                              subtitle: Text([
                                                if (raw['starchValue'] != null) 'Starch: ' + raw['starchValue'].toString(),
                                                if (raw['casticValue'] != null) 'CASTIC: ' + raw['casticValue'].toString(),
                                                if (raw['borexValue'] != null) 'BOREX: ' + raw['borexValue'].toString(),
                                                if (raw['waterValue'] != null) 'Water: ' + raw['waterValue'].toString(),
                                                if (raw['tankViscosity'] != null) 'Tank viscosity: ' + raw['tankViscosity'].toString(),
                                                if (raw['jelPointValue'] != null) 'JEL POINT: ' + raw['jelPointValue'].toString(),
                                                if (raw['tankTemperature'] != null) 'Tank temperature: ' + raw['tankTemperature'].toString(),
                                                if (raw['corrugationViscosity'] != null) 'Corrugation viscosity: ' + raw['corrugationViscosity'].toString(),
                                                if (raw['panelTemperature'] != null) 'Panel temperature: ' + raw['panelTemperature'].toString(),
                                                if (raw['itemName'] != null) 'Item: ' + raw['itemName'].toString(),
                                                if (raw['productionValue'] != null) 'Production: ' + raw['productionValue'].toString(),
                                              ].join(' · ')),
                                            ),
                                        ],
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Printing.layoutPdf(
                                          onLayout: (format) => QualitySourceFormPdf.buildGlueInspection(report, format),
                                        ),
                                        child: Text(tr(context, 'Print report')),
                                      ),
                                      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Close'))),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: saving || loading ? null : create,
          icon: const Icon(Icons.add),
          label: Text(saving ? tr(context, 'Saving…') : tr(context, 'New Glue Inspection')),
        ),
      );
}

class _GlueDialog extends StatefulWidget {
  const _GlueDialog();
  @override
  State<_GlueDialog> createState() => _GlueDialogState();
}

class _GlueDialogState extends State<_GlueDialog> {
  final authBy = TextEditingController();
  final controllers = <String, TextEditingController>{};
  static const times = <String>[
    '9-10 AM', '10-11 AM', '11 AM-12 PM', '12-1 PM', '1-2 PM', '2-3 PM',
    '3-4 PM', '4-5 PM', '5-6 PM', '6-7 PM', '7-8 PM', '8-9 PM',
  ];
  static const fields = <String>[
    'starchValue', 'casticValue', 'borexValue', 'waterValue', 'tankViscosity',
    'jelPointValue', 'tankTemperature', 'corrugationViscosity', 'panelTemperature',
    'itemName', 'productionValue',
  ];

  @override
  void initState() {
    super.initState();
    for (int row = 1; row <= 12; row++) {
      for (final field in fields) {
        controllers[row.toString() + ':' + field] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    authBy.dispose();
    for (final c in controllers.values) { c.dispose(); }
    super.dispose();
  }

  String dateOnly(DateTime d) => d.year.toString().padLeft(4, '0') + '-' +
      d.month.toString().padLeft(2, '0') + '-' + d.day.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) => Dialog(
        child: SizedBox(
          width: 850, height: 740,
          child: Column(children: [
            Padding(padding: const EdgeInsets.all(16), child: Row(children: [
              Expanded(child: Text(tr(context, 'Glue Inspection'), style: Theme.of(context).textTheme.titleLarge)),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ])),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextField(controller: authBy, decoration: InputDecoration(labelText: tr(context, 'Auth. By (attribution only)')))),
            Expanded(child: ListView(children: [
              for (int row = 1; row <= 12; row++)
                ExpansionTile(
                  title: Text('Row ' + row.toString() + ' · ' + times[row - 1]),
                  children: [
                    for (final field in fields)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: TextField(controller: controllers[row.toString() + ':' + field], decoration: InputDecoration(labelText: field)),
                      ),
                  ],
                ),
            ])),
            Padding(padding: const EdgeInsets.all(16), child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
              FilledButton(onPressed: () {
                final entries = <Map<String, Object?>>[];
                for (int row = 1; row <= 12; row++) {
                  final entry = <String, Object?>{'rowNumber': row, 'timeLabel': times[row - 1]};
                  for (final field in fields) {
                    final value = controllers[row.toString() + ':' + field]!.text.trim();
                    if (value.isNotEmpty) entry[field] = value;
                  }
                  entries.add(entry);
                }
                Navigator.pop(context, <String, Object?>{
                  'reportDate': dateOnly(DateTime.now()),
                  if (authBy.text.trim().isNotEmpty) 'authorisedByLabel': authBy.text.trim(),
                  'entries': entries,
                });
              }, child: Text(tr(context, 'Submit report'))),
            ])),
          ]),
        ),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: retry, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
        ]),
      ));
}


class _PdiTab extends StatefulWidget {
  const _PdiTab({required this.api});
  final ErpApiClient api;
  @override
  State<_PdiTab> createState() => _PdiTabState();
}

class _PdiTabState extends State<_PdiTab> {
  bool loading = true;
  bool saving = false;
  String? error;
  DateTime? dispatchDateFilter;
  final searchController = TextEditingController();
  List<Map<String, dynamic>> reports = const [];
  @override
  void initState() { super.initState(); load(); }
  @override void dispose() { searchController.dispose(); super.dispose(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await widget.api.listQualityPdiReports(dispatchDate: dispatchDateFilter, search: searchController.text);
      if (mounted) setState(() => reports = rows);
    } on ApiException catch (e) { if (mounted) setState(() => error = e.message); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<void> pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: dispatchDateFilter ?? DateTime.now(),
        firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (picked == null) return;
    setState(() => dispatchDateFilter = picked);
    await load();
  }
  Future<void> clearDate() async { setState(() => dispatchDateFilter = null); await load(); }
  Future<void> create() async {
    final body = await showDialog<Map<String, Object?>>(context: context, builder: (_) => const _PdiDialog());
    if (body == null || saving) return;
    setState(() { saving = true; error = null; });
    try { await widget.api.submitQualityPdiReport(body); await load(); }
    on ApiException catch (e) { if (mounted) setState(() => error = e.message); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(onPressed: pickDate, icon: const Icon(Icons.calendar_today),
            label: Text(dispatchDateFilter == null ? tr(context, 'Filter by dispatch date') : dispatchDateFilter!.toIso8601String().substring(0,10))),
          TextButton(onPressed: clearDate, child: Text(tr(context, 'Clear date'))),
        ]),
        TextField(controller: searchController, textInputAction: TextInputAction.search,
          decoration: InputDecoration(labelText: tr(context, 'Search customer, product, invoice or truck'),
            suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: load)),
          onSubmitted: (_) => load()),
      ])),
      Expanded(child: loading ? const Center(child: CircularProgressIndicator())
        : error != null ? _ErrorPanel(message: error!, retry: load)
        : reports.isEmpty ? Center(child: Text(tr(context, 'No PDI reports found.')))
        : RefreshIndicator(onRefresh: load, child: ListView.builder(
            itemCount: reports.length,
            itemBuilder: (context, i) {
              final r = reports[i];
              final boxChecks = Map<String, dynamic>.from(r['boxChecks'] as Map? ?? const {});
              final vehicleChecks = Map<String, dynamic>.from(r['vehicleChecks'] as Map? ?? const {});
              final defectCounts = Map<String, dynamic>.from(r['defectCounts'] as Map? ?? const {});
              String label(String key) { final value=key.replaceAll('_',' '); return tr(context, value[0].toUpperCase()+value.substring(1)); }
              return ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text((r['customerName'] ?? 'PDI').toString() + ' · ' + (r['truckNumber'] ?? '').toString()),
                subtitle: Text((r['productName'] ?? '').toString() + ' · ' + r['dispatchDate'].toString()),
                onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(
                  title: Text(tr(context, 'PDI') + ' · ' + (r['invoiceNumber'] ?? '').toString()),
                  content: SizedBox(width: MediaQuery.sizeOf(context).width < 700 ? MediaQuery.sizeOf(context).width - 64 : 560, child: SingleChildScrollView(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'Customer') + ': ${r['customerName'] ?? ''}'),
                      Text(tr(context, 'Product') + ': ${r['productName'] ?? ''}'),
                      Text(tr(context, 'Production date') + ': ${r['productionDate'] ?? ''}'),
                      Text(tr(context, 'Dispatch date') + ': ${r['dispatchDate'] ?? ''}'),
                      Text(tr(context, 'Truck') + ': ${r['truckNumber'] ?? ''}'),
                      Text(tr(context, 'Checked by') + ': ${r['checkerUsername'] ?? ''}'),
                      const Divider(), Text(tr(context, 'Box quality checks')),
                      for (final e in boxChecks.entries) ListTile(dense: true,
                        title: Text(label(e.key)), trailing: Text(e.value.toString())),
                      const Divider(), Text(tr(context, 'Vehicle checks')),
                      for (final e in vehicleChecks.entries) ListTile(dense: true,
                        title: Text(label(e.key)), trailing: Text(e.value.toString())),
                      const Divider(), Text(tr(context, 'Production defects')),
                      for (final severity in defectCounts.entries) ...[
                        Text(tr(context, severity.key[0].toUpperCase()+severity.key.substring(1))),
                        if (severity.value is Map)
                          for (final e in Map<String, dynamic>.from(severity.value as Map).entries)
                            ListTile(dense: true, title: Text(label(e.key)), trailing: Text(e.value.toString()))
                        else
                          ListTile(dense: true, title: Text(tr(context, 'Total')), trailing: Text(severity.value.toString())),
                      ],
                    ],
                  ))),
                  actions: [
                    TextButton(
                      onPressed: () => Printing.layoutPdf(
                        onLayout: (format) => QualitySourceFormPdf.buildPdi(r, format),
                      ),
                      child: Text(tr(context, 'Print report')),
                    ),
                    TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Close'))),
                  ],
                )),
              );
            })),
      ),
    ]),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: loading || saving ? null : create, icon: const Icon(Icons.add),
      label: Text(tr(context, 'New PDI inspection')),
    ),
  );
}

class _PdiDialog extends StatefulWidget {
  const _PdiDialog();
  @override
  State<_PdiDialog> createState() => _PdiDialogState();
}

class _PdiDialogState extends State<_PdiDialog> {
  final fields = <String, TextEditingController>{
    'customerName': TextEditingController(), 'productName': TextEditingController(),
    'productionDate': TextEditingController(), 'dispatchDate': TextEditingController(),
    'invoiceNumber': TextEditingController(), 'truckNumber': TextEditingController(),
  };
  final box = <String, String>{'damaged_boxes':'NOT_ASSESSED','mixed_dirty_boxes':'NOT_ASSESSED',
    'bird_dropping_contamination':'NOT_ASSESSED','wet_boxes':'NOT_ASSESSED'};
  final vehicle = <String, String>{'truck_cleanliness':'NOT_ASSESSED','truck_condition':'NOT_ASSESSED','truck_dryness':'NOT_ASSESSED','vehicle_suitability':'NOT_ASSESSED','box_height':'NOT_ASSESSED','tarpaulin_condition':'NOT_ASSESSED','ropes_strapping_condition':'NOT_ASSESSED','rope_length':'NOT_ASSESSED'};
  String? error;
  // Rows transcribed from the supplied PDI sheet. Counts are recorded per
  // printed defect row, not collapsed into one severity total.
  final defectRows = <String, Map<String, TextEditingController>>{
    'critical': {
      'source_wording_unclear': TextEditingController(),
      'low_bursting_strength': TextEditingController(),
      'dimension_variation': TextEditingController(),
      'delamination': TextEditingController(),
    },
    'major': {
      'overlapping_flaps': TextEditingController(),
      'off_register_die_cutting': TextEditingController(),
      'mixed_boxes': TextEditingController(),
      'improper_creasing': TextEditingController(),
      'less_flute_height': TextEditingController(),
      'partition_plate_dimension_deviation': TextEditingController(),
    },
    'minor': {
      'off_centered_printing': TextEditingController(),
      'colour_or_shade_variation': TextEditingController(),
      'transit_scuffing': TextEditingController(),
      'dirty_boxes': TextEditingController(),
    },
  };
  @override
  void initState() { super.initState(); }
  @override
  void dispose() { for (final c in fields.values) { c.dispose(); } for (final rows in defectRows.values) { for (final c in rows.values) { c.dispose(); } } super.dispose(); }
  String dateOnly(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  String rowLabel(String key) { final value=key.replaceAll('_',' '); return tr(context, value[0].toUpperCase()+value.substring(1)+' count'); }
  bool validDate(String value) { final parsed=DateTime.tryParse(value); return parsed!=null && dateOnly(parsed)==value; }
  Widget check(String label, Map<String,String> target, String key) => DropdownButtonFormField<String>(
    value: target[key], decoration: InputDecoration(labelText: label),
    items: [
      DropdownMenuItem(value:'NOT_ASSESSED',child:Text(tr(context, 'Not assessed'))),
      DropdownMenuItem(value:'PASS',child:Text(tr(context, 'Pass'))),
      DropdownMenuItem(value:'FAIL',child:Text(tr(context, 'Fail'))),
    ],
    onChanged: (v) { if (v != null) setState(() => target[key] = v); },
  );
  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    return Dialog(child: SizedBox(width: viewport.width < 700 ? viewport.width - 32 : 620, height: viewport.height * 0.9, child:Column(children:[
    Padding(padding:const EdgeInsets.all(16),child:Text(tr(context, 'Pre-Dispatch Inspection Report (PDI)'),style:Theme.of(context).textTheme.titleLarge)),
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
      for (final item in <String,String>{'customerName':'Customer name','productName':'Product name','productionDate':'Production date (YYYY-MM-DD)','dispatchDate':'Dispatch date (YYYY-MM-DD)','invoiceNumber':'Invoice number','truckNumber':'Truck number'}.entries)
        TextField(controller:fields[item.key],decoration:InputDecoration(labelText:tr(context, item.value))),
      const SizedBox(height:12), Text(tr(context, 'Box quality checks')),
      check(tr(context, 'Damaged boxes'),box,'damaged_boxes'), check(tr(context, 'Mixed / dirty boxes'),box,'mixed_dirty_boxes'),
      check(tr(context, 'Bird-dropping contamination'),box,'bird_dropping_contamination'), check(tr(context, 'Wet boxes'),box,'wet_boxes'),
      const SizedBox(height:12), Text(tr(context, 'Truck checks')),
      check(tr(context, 'Truck cleanliness'),vehicle,'truck_cleanliness'), check(tr(context, 'Truck condition'),vehicle,'truck_condition'),
      check(tr(context, 'Truck dryness'),vehicle,'truck_dryness'), check(tr(context, 'Vehicle suitability'),vehicle,'vehicle_suitability'),
      check(tr(context, 'Box height'),vehicle,'box_height'), check(tr(context, 'Tarpaulin condition'),vehicle,'tarpaulin_condition'),
      check(tr(context, 'Ropes / strapping condition'),vehicle,'ropes_strapping_condition'), check(tr(context, 'Rope length'),vehicle,'rope_length'),
      const SizedBox(height:12), Text(tr(context, 'Production defect counts')),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      for (final severity in defectRows.entries) ...[
        Text(tr(context, severity.key[0].toUpperCase()+severity.key.substring(1))),
        for (final item in severity.value.entries)
          TextField(controller:item.value,keyboardType:TextInputType.number,
            decoration:InputDecoration(labelText:rowLabel(item.key))),
      ],
    ])),
    Padding(padding:const EdgeInsets.all(12),child:Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:8,children:[
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr(context,'Cancel'))),
      FilledButton(onPressed:(){
        final productionDate=fields['productionDate']!.text.trim();
        final dispatchDate=fields['dispatchDate']!.text.trim();
        if(productionDate.isEmpty){setState(()=>error=tr(context,'Enter the production date as YYYY-MM-DD.'));return;}
        if(!validDate(productionDate)){setState(()=>error=tr(context,'Enter the production date as YYYY-MM-DD.'));return;}
        if(dispatchDate.isEmpty){setState(()=>error=tr(context,'Enter the dispatch date as YYYY-MM-DD.'));return;}
        if(!validDate(dispatchDate)){setState(()=>error=tr(context,'Enter the dispatch date as YYYY-MM-DD.'));return;}
        if(productionDate.isNotEmpty&&dispatchDate.isNotEmpty&&DateTime.parse(dispatchDate).isBefore(DateTime.parse(productionDate))){setState(()=>error=tr(context,'Dispatch date cannot be before production date.'));return;}
        final counts=<String,Map<String,int>>{};
        for(final severity in defectRows.entries){
          final rows=<String,int>{};
          for(final item in severity.value.entries){
            final raw=item.value.text.trim();
            if(raw.isEmpty) continue;
            final parsed=int.tryParse(raw);
            if(parsed==null||parsed<0){
              setState(()=>error=tr(context,'Enter a valid non-negative whole-number defect count.'));
              return;
            }
            rows[item.key]=parsed;
          }
          counts[severity.key]=rows;
        }
        final body=<String,Object?>{
          'customerName':fields['customerName']!.text.trim(),'productName':fields['productName']!.text.trim(),
          if(fields['productionDate']!.text.trim().isNotEmpty)'productionDate':fields['productionDate']!.text.trim(),
          if(fields['dispatchDate']!.text.trim().isNotEmpty)'dispatchDate':fields['dispatchDate']!.text.trim(),
          'invoiceNumber':fields['invoiceNumber']!.text.trim(),'truckNumber':fields['truckNumber']!.text.trim(),
          'boxChecks':box,'vehicleChecks':vehicle,
          'defectCounts':counts,
        };
        Navigator.pop(context,body);
      },child:Text(tr(context,'Submit report'))),
    ])),
  ])));
  }
}

class _IncomingKraftTab extends StatefulWidget {
  const _IncomingKraftTab({required this.api});
  final ErpApiClient api;
  @override
  State<_IncomingKraftTab> createState() => _IncomingKraftTabState();
}
class _IncomingKraftTabState extends State<_IncomingKraftTab> {
  bool loading=true; bool saving=false; String? error; DateTime? receivedDateFilter;
  final searchController = TextEditingController();
  List<Map<String,dynamic>> reports=const [];
  @override void initState(){super.initState();load();}
  @override void dispose(){searchController.dispose();super.dispose();}
  Future<void> load() async {
    setState(() { loading=true; error=null; });
    try{final rows=await widget.api.listIncomingKraftPaperReports(receivedDate:receivedDateFilter,search:searchController.text);if(mounted)setState(()=>reports=rows);}
    on ApiException catch(e){if(mounted)setState(()=>error=e.message);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> pickDate() async {
    final picked=await showDatePicker(context:context,initialDate:receivedDateFilter??DateTime.now(),
      firstDate:DateTime(2000),lastDate:DateTime(2100));
    if(picked==null)return;setState(()=>receivedDateFilter=picked);await load();
  }
  Future<void> clearDate() async {setState(()=>receivedDateFilter=null);await load();}
  Future<void> create() async {
    final body=await showDialog<Map<String,Object?>>(context:context,builder:(_)=>const _IncomingKraftDialog());
    if(body==null||saving)return;
    setState(() { saving=true; error=null; });
    try{await widget.api.submitIncomingKraftPaperReport(body);await load();}
    on ApiException catch(e){if(mounted)setState(()=>error=e.message);}
    finally{if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(
    body:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(onPressed:pickDate,icon:const Icon(Icons.calendar_today),
            label:Text(receivedDateFilter==null?tr(context,'Filter by received date'):receivedDateFilter!.toIso8601String().substring(0,10))),
          TextButton(onPressed:clearDate,child:Text(tr(context,'Clear date'))),
        ]),
        TextField(controller:searchController,textInputAction:TextInputAction.search,
          decoration:InputDecoration(labelText:tr(context,'Search mill, invoice or reel number'),
            suffixIcon:IconButton(icon:const Icon(Icons.search),onPressed:load)),
          onSubmitted:(_)=>load()),
      ])),
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):error!=null?_ErrorPanel(message:error!,retry:load):
        reports.isEmpty?Center(child:Text(tr(context,'No incoming kraft paper reports found.'))):
        RefreshIndicator(onRefresh:load,child:ListView.builder(itemCount:reports.length,itemBuilder:(context,i){
          final r=reports[i];return ListTile(leading:const Icon(Icons.inventory_2_outlined),
            title:Text((r['millName']??tr(context,'Incoming kraft paper')).toString()),
            subtitle:Text((r['invoicePackingSlip']??'').toString()+' · '+r['receivedDate'].toString()+' · '+((r['reels'] as List?)?.length??0).toString()+' reels'),
            onTap:()=>showDialog<void>(context:context,builder:(_)=>AlertDialog(
              title:Text(r['millName'].toString()),
              content:SizedBox(width:MediaQuery.sizeOf(context).width < 700 ? MediaQuery.sizeOf(context).width - 64 : 650,child:ListView(shrinkWrap:true,children:[
                Text(tr(context,'Invoice / Packing Slip')+': ${r['invoicePackingSlip'] ?? ''}'),
                Text(tr(context,'Received date')+': ${r['receivedDate'] ?? ''}'),
                Text(tr(context,'Inspected by')+': ${r['inspectorUsername'] ?? ''}'),
                Text(tr(context,'Mentioned GSM')+': ${r['mentionedGsm'] ?? ''} · '+tr(context,'Mentioned BF')+': ${r['mentionedBf'] ?? ''}'),
                Text(tr(context,'Average GSM')+': ${r['averageGsm'] ?? ''} · '+tr(context,'Cobb')+': ${r['cobbValue'] ?? ''}'),
                Text(tr(context,'R.C.T.')+': ${r['rctValue'] ?? ''} · '+tr(context,'Ash Percentage')+': ${r['ashPercentage'] ?? ''}'),
                const Divider(),Text(tr(context,'Reel observations')),
                for(final raw in (r['reels'] as List<dynamic>? ?? const []))
                  ListTile(dense:true,title:Text(tr(context,'Reel')+' ${raw['rowNumber']}: ${raw['reelNumber'] ?? ''}'),
                    subtitle:Text(tr(context,'Size')+': ${raw['sizeInch'] ?? ''} in · '+tr(context,'Weight')+': ${raw['weightKg'] ?? ''} kg · GSM: ${raw['actualGsm'] ?? ''} · BF: ${raw['actualBf'] ?? ''}')),
              ])),
              actions:[
                TextButton(
                  onPressed:()=>Printing.layoutPdf(onLayout:(format)=>QualitySourceFormPdf.buildIncomingKraftPaper(r,format)),
                  child:Text(tr(context,'Print report')),
                ),
                TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr(context,'Close')))
              ])));
        })),
      ),
    ]),
    floatingActionButton:FloatingActionButton.extended(onPressed:loading||saving?null:create,icon:const Icon(Icons.add),label:Text(tr(context,'New kraft paper inspection'))),
  );
}

class _IncomingKraftDialog extends StatefulWidget { const _IncomingKraftDialog(); @override State<_IncomingKraftDialog> createState()=>_IncomingKraftDialogState(); }
class _IncomingKraftDialogState extends State<_IncomingKraftDialog>{
  final header=<String,TextEditingController>{for(final k in ['millName','invoicePackingSlip','receivedDate','mentionedGsm','mentionedBf','averageGsm','cobbValue','rctValue','ashPercentage'])k:TextEditingController()};
  final rows=<List<TextEditingController>>[];
  String? error;
  @override void initState(){super.initState();addRow();}
  void addRow(){if(rows.length<200)rows.add(List.generate(5,(_)=>TextEditingController()));}
  @override void dispose(){for(final c in header.values){c.dispose();}for(final row in rows){for(final c in row){c.dispose();}}super.dispose();}
  String dateOnly(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  bool validDate(String value){final parsed=DateTime.tryParse(value);return parsed!=null&&dateOnly(parsed)==value;}
  @override Widget build(BuildContext context) {
    final viewport=MediaQuery.sizeOf(context);
    return Dialog(child:SizedBox(width:viewport.width<820?viewport.width-32:760,height:viewport.height*0.9,child:Column(children:[
    Padding(padding:const EdgeInsets.all(16),child:Text(tr(context,'Quality Report of Incoming Kraft Paper'),style:Theme.of(context).textTheme.titleLarge)),
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
      for(final item in <String,String>{'millName':'Mill name','invoicePackingSlip':'Invoice / Packing Slip','receivedDate':'Received date (YYYY-MM-DD)','mentionedGsm':'Mentioned GSM','mentionedBf':'Mentioned BF','averageGsm':'Average GSM','cobbValue':'Cobb','rctValue':'R.C.T.','ashPercentage':'Ash Percentage'}.entries)
        TextField(controller:header[item.key],decoration:InputDecoration(labelText:tr(context,item.value))),
      const SizedBox(height:12),Text(tr(context,'Reel rows')),
      for(int i=0;i<rows.length;i++)ExpansionTile(title:Text(tr(context,'Reel row')+' ${i+1}'),children:[
        for(int j=0;j<5;j++)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:TextField(controller:rows[i][j],decoration:InputDecoration(labelText:tr(context,['Reel No.','Size (Inch)','Weight (K.G.)','Actual GSM','Actual B.F.'][j])))),
      ]),
      if(error!=null) Padding(padding:const EdgeInsets.all(8),child:Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:rows.length>=200?null:()=>setState(addRow),icon:const Icon(Icons.add),label:Text(tr(context,'Add reel row')))),
    ])),
    Padding(padding:const EdgeInsets.all(12),child:Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:8,children:[
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr(context,'Cancel'))),
      FilledButton(onPressed:(){
        final receivedDate=header['receivedDate']!.text.trim();
        if(receivedDate.isEmpty){setState(()=>error=tr(context,'Enter the received date as YYYY-MM-DD.'));return;}
        if(!validDate(receivedDate)){setState(()=>error=tr(context,'Enter the received date as YYYY-MM-DD.'));return;}
        final reels=<Map<String,Object?>>[];
        for(int i=0;i<rows.length;i++){final v=rows[i].map((c)=>c.text.trim()).toList();if(v.every((x)=>x.isEmpty))continue;
          reels.add({'rowNumber':i+1,'reelNumber':v[0],'sizeInch':v[1],'weightKg':v[2],'actualGsm':v[3],'actualBf':v[4]});}
        if(reels.isEmpty){setState(()=>error=tr(context,'Enter at least one reel row.'));return;}
        Navigator.pop(context,<String,Object?>{if(receivedDate.isNotEmpty)'receivedDate':receivedDate,
          for(final e in header.entries.where((e)=>e.key!='receivedDate'))e.key:e.value.text.trim(),'reels':reels});
      },child:Text(tr(context,'Submit report'))),
    ])),
  ])));
  }
}


class _PendingCustomerReturnsTab extends StatefulWidget {
  const _PendingCustomerReturnsTab({required this.api, required this.canInspect});
  final ErpApiClient api;
  final bool canInspect;

  @override
  State<_PendingCustomerReturnsTab> createState() => _PendingCustomerReturnsTabState();
}

class _PendingCustomerReturnsTabState extends State<_PendingCustomerReturnsTab> {
  bool loading = true;
  String? error;
  List<WarehouseCustomerReturnQualityItem> rows = const <WarehouseCustomerReturnQualityItem>[];

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listPendingCustomerReturnQuality();
      if (mounted) setState(() => rows = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> inspect(WarehouseCustomerReturnQualityItem item) async {
    String disposition = 'APPROVED';
    final notes = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? failure;
    final saved = await showDialog<bool>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Inspect returned box')),
        content: SizedBox(width: 480, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${item.originalBoxCode} · ${item.itemCode} · ${item.locationCode}'),
            Text('${tr(dialogContext, 'Customer return')}: ${item.salesCustomerReturnId}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: disposition, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Quality disposition')),
              items: <String>['APPROVED','HELD','REJECTED'].map((value) =>
                DropdownMenuItem<String>(value: value, child: Text(tr(dialogContext, value)))).toList(),
              onChanged: saving ? null : (value) => setDialogState(() => disposition = value ?? 'APPROVED'),
            ),
            const SizedBox(height: 8),
            TextFormField(controller: notes, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Returned-box inspection findings')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter returned-box inspection findings.') : null),
            if (failure != null) Text(failure!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; failure = null; });
            try {
              await widget.api.inspectCustomerReturn(
                receiptId: item.id,
                idempotencyKey: 'return-quality-${item.id}-${DateTime.now().microsecondsSinceEpoch}',
                disposition: disposition, inspectionNotes: notes.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => failure = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save Quality disposition'))),
        ],
      )));
    notes.dispose();
    if (saved == true) await load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Text(error!, textAlign: TextAlign.center), const SizedBox(height: 8),
      OutlinedButton(onPressed: load, child: Text(tr(context, 'Retry'))),
    ]));
    if (rows.isEmpty) return Center(child: Text(tr(context, 'No returned boxes are awaiting Quality.')));
    return RefreshIndicator(onRefresh: load, child: ListView.separated(
      padding: const EdgeInsets.all(16), itemCount: rows.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final item = rows[index];
        return ListTile(
          title: Text('${item.originalBoxCode} · ${item.itemCode}'),
          subtitle: Text('${item.itemName} · ${item.locationCode}\n${tr(context, 'Customer return')}: ${item.salesCustomerReturnId} · ${tr(context, item.receiptStatus)}'),
          isThreeLine: true,
          trailing: widget.canInspect ? IconButton(
            tooltip: tr(context, 'Inspect returned box'),
            onPressed: () => inspect(item), icon: const Icon(Icons.fact_check_outlined))
            : null,
        );
      },
    ));
  }
}


class _PendingCustomerReturnInspectionsTab extends StatefulWidget {
  const _PendingCustomerReturnInspectionsTab({required this.api, required this.canInspect});
  final ErpApiClient api;
  final bool canInspect;
  @override
  State<_PendingCustomerReturnInspectionsTab> createState() => _PendingCustomerReturnInspectionsTabState();
}

class _PendingCustomerReturnInspectionsTabState extends State<_PendingCustomerReturnInspectionsTab> {
  List<WarehouseCustomerReturnQualityItem> rows = const [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listPendingCustomerReturnQuality();
      if (mounted) setState(() => rows = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> inspect(WarehouseCustomerReturnQualityItem item) async {
    String disposition = 'APPROVED';
    final notes = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? failure;
    final saved = await showDialog<bool>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Inspect returned box')),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${item.originalBoxCode} · ${item.itemCode} · ${item.locationCode}'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: disposition, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Quality disposition')),
              items: <String>['APPROVED','HELD','REJECTED'].map((value) =>
                DropdownMenuItem<String>(value: value, child: Text(tr(dialogContext, value)))).toList(),
              onChanged: saving ? null : (value) => setDialogState(() => disposition = value ?? 'APPROVED'),
            ),
            const SizedBox(height: 8),
            TextFormField(controller: notes, minLines: 3, maxLines: 5,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Inspection findings')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter inspection findings.') : null),
            if (failure != null) Text(failure!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving || !widget.canInspect ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; failure = null; });
            try {
              final key = 'customer-return-${item.id}-${DateTime.now().microsecondsSinceEpoch}';
              await widget.api.inspectCustomerReturn(receiptId: item.id,
                idempotencyKey: key, disposition: disposition, inspectionNotes: notes.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => failure = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Record Quality inspection'))),
        ],
      )),
    );
    notes.dispose();
    if (saved == true) load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Text(error!), OutlinedButton(onPressed: load, child: Text(tr(context, 'Retry'))),
    ]));
    if (rows.isEmpty) return Center(child: Text(tr(context, 'No returned boxes awaiting Quality inspection.')));
    return RefreshIndicator(onRefresh: load, child: ListView.separated(
      padding: const EdgeInsets.all(16), itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = rows[index];
        return Card(child: ListTile(
          title: Text('${item.originalBoxCode} · ${item.itemName}'),
          subtitle: Text('${item.itemCode} · ${item.locationCode} · ${tr(context, item.receiptStatus)}'),
          trailing: widget.canInspect ? IconButton(
            tooltip: tr(context, 'Inspect returned box'),
            onPressed: () => inspect(item), icon: const Icon(Icons.fact_check_outlined))
            : null,
        ));
      },
    ));
  }
}
