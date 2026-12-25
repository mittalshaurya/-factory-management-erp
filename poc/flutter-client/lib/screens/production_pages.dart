import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class ProductionHomePage extends StatefulWidget {
  const ProductionHomePage({required this.api, required this.canManage, required this.canReadQuality, super.key});
  final ErpApiClient api;
  final bool canManage;
  final bool canReadQuality;

  @override
  State<ProductionHomePage> createState() => _ProductionHomePageState();
}

class _ProductionHomePageState extends State<ProductionHomePage> {
  List<ProductionJobCardView> _jobCards = <ProductionJobCardView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final cards = await widget.api.listProductionJobCards();
      if (mounted) setState(() => _jobCards = cards);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createJobCard() async {
    final number = TextEditingController();
    final salesOrder = TextEditingController();
    final specificationVersion = TextEditingController(text: '1');
    final specificationSnapshot = TextEditingController(text: '{}');
    final plannedQuantity = TextEditingController();
    final unit = TextEditingController(text: 'BOX');
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Create Production Job Card')),
      content: SizedBox(width: 460, child: Form(key: form, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _field(number, tr(context, 'Job Card number'), isRequired: true),
          _field(salesOrder, tr(context, 'Sales order reference'), isRequired: true),
          _field(specificationVersion, tr(context, 'Specification version'), isRequired: true),
          _field(plannedQuantity, tr(context, 'Planned quantity'), isRequired: true, numeric: true),
          _field(unit, tr(context, 'Quantity unit'), isRequired: true),
          _field(specificationSnapshot, tr(context, 'Specification snapshot JSON'), isRequired: true, maxLines: 4),
        ],
      )))),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!form.currentState!.validate()) return;
          try {
            await widget.api.createProductionJobCard(
              jobCardNumber: number.text, salesOrderReference: salesOrder.text,
              specificationVersion: specificationVersion.text,
              specificationSnapshot: specificationSnapshot.text,
              plannedQuantity: plannedQuantity.text, quantityUnit: unit.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) {
            if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
              SnackBar(content: Text(error.toString())));
          }
        }, child: Text(tr(context, 'Create'))),
      ],
    ));
    number.dispose(); salesOrder.dispose(); specificationVersion.dispose();
    specificationSnapshot.dispose(); plannedQuantity.dispose(); unit.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _showMaterialIssues(ProductionJobCardView jobCard) async {
    try {
      final issues = await widget.api.listProductionMaterialIssues(jobCard.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Warehouse material issues') + ' · ' + jobCard.jobCardNumber),
        content: SizedBox(width: 560, height: 420, child: issues.isEmpty
          ? Center(child: Text(tr(context, 'No Warehouse material issues are recorded for this Job Card.')))
          : ListView.separated(
              itemCount: issues.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final issue = issues[index];
                return ListTile(
                  dense: true,
                  title: Text(issue.itemCode + ' · ' + tr(context, issue.movementType)),
                  subtitle: Text(tr(context, 'Quantity') + ': ' + issue.quantity
                    + ' · ' + tr(context, 'Reel') + ': ' + (issue.reelId ?? '—')
                    + '\n' + (issue.reason ?? '')
                    + (issue.occurredAt == null ? '' : '\n' + issue.occurredAt!.toLocal().toString())),
                );
              },
            )),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }


  Future<void> _showQualityReports(ProductionJobCardView jobCard) async {
    try {
      final reports = await widget.api.listQualityReports(jobCardReference: jobCard.jobCardNumber);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Quality reports') + ' · ' + jobCard.jobCardNumber),
        content: SizedBox(width: 560, height: 440, child: reports.isEmpty
          ? Center(child: Text(tr(context, 'No Quality reports are linked to this Job Card.')))
          : ListView.separated(
              itemCount: reports.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final report = reports[index];
                final observations = report['observations'] is List
                  ? report['observations'] as List<dynamic> : <dynamic>[];
                return ExpansionTile(
                  title: Text((report['formType'] ?? '').toString() + ' · '
                    + tr(context, (report['status'] ?? 'UNKNOWN').toString())),
                  subtitle: Text((report['reportDate'] ?? '').toString() + ' · '
                    + tr(context, 'Observations') + ': ' + observations.length.toString()
                    + ' · ' + tr(context, 'Inspector') + ': '
                    + (report['inspectorAccountId'] ?? '—').toString()),
                  children: observations.map((raw) {
                    final observation = Map<String, dynamic>.from(raw as Map);
                    return ListTile(
                      dense: true,
                      title: Text((observation['parameterLabel'] ?? observation['parameterCode'] ?? '').toString()),
                      subtitle: Text((observation['valueText'] ?? observation['valueNumeric'] ?? '—').toString()
                        + ' · ' + tr(context, (observation['deviationStatus'] ?? 'NOT_ASSESSED').toString())
                        + ((observation['deviationNote'] ?? '').toString().isEmpty
                          ? '' : ' · ' + observation['deviationNote'].toString())),
                    );
                  }).toList(),
                );
              },
            )),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _confirmMaterialReady(ProductionJobCardView jobCard) async {
    try {
      final issues = await widget.api.listProductionMaterialIssues(jobCard.id);
      final issueCount = issues.where((issue) => issue.movementType == 'ISSUE').length;
      final reversalCount = issues.where((issue) => issue.movementType == 'REVERSAL').length;
      final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Confirm material readiness')),
        content: Text(tr(context, 'Warehouse record') + ': ' + issueCount.toString() + ' '
          + tr(context, 'issues') + ', ' + reversalCount.toString() + ' ' + tr(context, 'reversals')
          + '.\n\n' + (issueCount == 0
            ? tr(context, 'No Warehouse issue movements are recorded. Confirm readiness only if the materials are available through an approved process.')
            : tr(context, 'Confirm that the materials issued by Warehouse are ready for this Job Card.'))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr(context, 'Confirm ready'))),
        ],
      ));
      if (confirmed != true || !mounted) return;
      await widget.api.confirmProductionMaterialReady(jobCard.id);
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Production Management')),
      actions: <Widget>[IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)), const LanguageMenuButton()],
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!), const SizedBox(height: 8), OutlinedButton(onPressed: _load, child: Text(tr(context, 'Retry'))),
          ]))
        : ListView(children: <Widget>[
            Row(children: <Widget>[
              Expanded(child: Text(tr(context, 'Production Job Cards'), style: Theme.of(context).textTheme.titleMedium)),
              if (widget.canManage) FilledButton.icon(onPressed: _createJobCard,
                icon: const Icon(Icons.add), label: Text(tr(context, 'Create Job Card'))),
            ]),
            const SizedBox(height: 8),
            if (_jobCards.isEmpty) Center(child: Text(tr(context, 'No Production Job Cards are recorded.'))),
            ..._jobCards.map((job) => Card(child: ExpansionTile(
              title: Text(job.jobCardNumber + ' · ' + tr(context, job.status)),
              subtitle: Text(tr(context, 'Sales order') + ': ' + job.salesOrderReference + ' · '
                + tr(context, 'Planned quantity') + ': ' + job.plannedQuantity + ' ' + job.quantityUnit
                + ' · ' + tr(context, 'Material ready') + ': ' + (job.materialReady ? tr(context, 'Yes') : tr(context, 'No'))),
              children: <Widget>[
                Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                  OutlinedButton.icon(onPressed: () => _showMaterialIssues(job),
                    icon: const Icon(Icons.inventory_2_outlined), label: Text(tr(context, 'Warehouse material issues'))),
                  if (widget.canReadQuality) OutlinedButton.icon(
                    onPressed: () => _showQualityReports(job),
                    icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Quality reports'))),
                  if (widget.canManage && !job.materialReady && job.status == 'PLANNED') FilledButton.icon(
                    onPressed: () => _confirmMaterialReady(job),
                    icon: const Icon(Icons.check_circle_outline), label: Text(tr(context, 'Confirm material ready'))),
                ])),
              ],
            ))),
          ]),
    ),
  );

  Widget _field(TextEditingController controller, String label, {
    bool isRequired = false, bool numeric = false, int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) return tr(context, 'Required');
        if (numeric && value != null && value.trim().isNotEmpty) {
          final parsed = num.tryParse(value.trim());
          if (parsed == null || parsed <= 0) return tr(context, 'Enter a positive quantity.');
        }
        return null;
      },
    ),
  );
}
