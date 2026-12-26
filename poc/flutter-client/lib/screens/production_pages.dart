import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class ProductionHomePage extends StatefulWidget {
  const ProductionHomePage({required this.api, required this.canManage, required this.canReadQuality, this.canDecideCancellations = false, this.canTransferWip = false, super.key});
  final ErpApiClient api;
  final bool canManage;
  final bool canReadQuality;
  final bool canDecideCancellations;
  final bool canTransferWip;

  @override
  State<ProductionHomePage> createState() => _ProductionHomePageState();
}

class _ProductionHomePageState extends State<ProductionHomePage> {
  List<ProductionJobCardView> _jobCards = <ProductionJobCardView>[];
  List<ProductionSalesOrderOption> _salesOrders = <ProductionSalesOrderOption>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final cards = await widget.api.listProductionJobCards();
      final salesOrders = widget.canManage
          ? await widget.api.listProductionSalesOrders()
          : <ProductionSalesOrderOption>[];
      if (mounted) setState(() {
        _jobCards = cards;
        _salesOrders = salesOrders;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createJobCard() async {
    if (_salesOrders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Create a Sales Order before creating a Production Job Card.')),
      ));
      return;
    }
    final number = TextEditingController();
    final plannedQuantity = TextEditingController();
    final form = GlobalKey<FormState>();
    String? selectedSalesOrderId = _salesOrders.first.id;
    bool saving = false;
    String? dialogError;

    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Create Production Job Card')),
        content: SizedBox(width: 520, child: Form(key: form, child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            _field(number, tr(dialogContext, 'Job Card number'), isRequired: true),
            DropdownButtonFormField<String>(
              value: selectedSalesOrderId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr(dialogContext, 'Sales Order'),
                border: const OutlineInputBorder(),
              ),
              items: _salesOrders.map((order) => DropdownMenuItem<String>(
                value: order.id,
                child: Text('${order.salesOrderNumber} · ${order.customerName}'),
              )).toList(growable: false),
              onChanged: saving ? null : (value) => setDialogState(() => selectedSalesOrderId = value),
              validator: (value) => value == null ? tr(dialogContext, 'Select a Sales Order.') : null,
            ),
            if (selectedSalesOrderId != null) ...<Widget>[
              const SizedBox(height: 8),
              Builder(builder: (context) {
                final order = _salesOrders.firstWhere((item) => item.id == selectedSalesOrderId);
                return Align(alignment: Alignment.centerLeft, child: Text(
                  '${tr(dialogContext, 'Specification')}: ${order.specificationCode} · ${order.specificationName} · v${order.specificationVersionNumber}\n'
                  '${tr(dialogContext, 'Sales Order quantity')}: ${order.orderQuantity} ${order.quantityUnitCode} · '
                  '${tr(dialogContext, 'Due date')}: ${order.dueDate}',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ));
              }),
            ],
            const SizedBox(height: 12),
            _field(plannedQuantity, tr(dialogContext, 'Planned quantity'),
              isRequired: true, numeric: true),
            Align(alignment: Alignment.centerLeft, child: Text(
              tr(dialogContext, 'Planned quantity is in BOX. Corrugated WIP is tracked separately in SHEETS.'),
              style: Theme.of(dialogContext).textTheme.bodySmall,
            )),
            Align(alignment: Alignment.centerLeft, child: Text(
              tr(dialogContext, 'One Sales Order can have multiple Production Job Cards. The selected specification version is snapshotted automatically.'),
              style: Theme.of(dialogContext).textTheme.bodySmall,
            )),
            if (dialogError != null) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(dialogError!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
            ),
          ]),
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate() || selectedSalesOrderId == null) return;
            setDialogState(() { saving = true; dialogError = null; });
            try {
              await widget.api.createProductionJobCard(
                jobCardNumber: number.text,
                salesOrderId: selectedSalesOrderId!,
                plannedQuantity: plannedQuantity.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Create'))),
        ],
      )),
    );
    number.dispose();
    plannedQuantity.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _acknowledgeSalesOrderReview(ProductionJobCardView jobCard) async {
    final note = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Review Sales Order amendment')),
        content: SizedBox(width: 460, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(tr(dialogContext, 'Review the latest Sales Order revision. This acknowledgement does not change the Job Card quantity or its original specification snapshot.')),
            const SizedBox(height: 12),
            TextFormField(controller: note, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Production review note'),
                border: const OutlineInputBorder()),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a review note.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.acknowledgeProductionSalesOrderReview(
                jobCardId: jobCard.id, reviewNote: note.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Mark reviewed'))),
        ],
      )),
    );
    note.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _decideSalesOrderCancellation(ProductionJobCardView jobCard) async {
    final cancellationId = jobCard.cancellationHoldId;
    if (cancellationId == null) return;
    final note = TextEditingController();
    final form = GlobalKey<FormState>();
    String decision = 'STOP_AND_TRANSFER_TO_BUFFER';
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Sales Order cancelled') + ' · ' + jobCard.salesOrderReference),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(tr(dialogContext, 'Choose whether to stop this Job Card or continue manufacturing as general buffer stock. No output will remain allocated to the cancelled Sales Order.')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: decision,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Production Manager decision')),
              items: <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'STOP_AND_TRANSFER_TO_BUFFER',
                  child: Text(tr(dialogContext, 'Stop production and transfer eligible stock to buffer'))),
                DropdownMenuItem(value: 'CONTINUE_AS_BUFFER_STOCK',
                  child: Text(tr(dialogContext, 'Continue production as buffer stock'))),
              ],
              onChanged: saving ? null : (value) {
                if (value != null) setDialogState(() => decision = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(controller: note, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Decision reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a decision reason.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.decideProductionSalesOrderCancellation(
                cancellationId: cancellationId, decision: decision, decisionNote: note.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Apply Production decision'))),
        ],
      )),
    );
    note.dispose();
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Production decision saved; eligible finished boxes are available as general stock subject to Quality.')),
      ));
      await _load();
    }
  }

  Future<void> _transferBufferWip(ProductionJobCardView source) async {
    final destinations = _jobCards.where((job) => job.id != source.id
      && job.quantityUnit == source.quantityUnit
      && job.salesBoxSpecificationVersionId == source.salesBoxSpecificationVersionId
      && job.specificationVersion == source.specificationVersion
      && job.cancellationHoldId == null
      && job.status != 'CANCELLED' && job.status != 'COMPLETED').toList(growable: false);
    if (destinations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'No open Job Card with a matching WIP unit is available as a transfer destination.'))));
      return;
    }
    String destinationId = destinations.first.id;
    final quantity = TextEditingController();
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Transfer buffer WIP') + ' · ' + source.jobCardNumber),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            DropdownButtonFormField<String>(
              value: destinationId, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Destination Job Card')),
              items: destinations.map((job) => DropdownMenuItem<String>(
                value: job.id, child: Text(job.jobCardNumber + ' · ' + job.salesOrderReference))).toList(growable: false),
              onChanged: saving ? null : (value) { if (value != null) setDialogState(() => destinationId = value); },
            ),
            const SizedBox(height: 12),
            TextFormField(controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(dialogContext, 'Transfer quantity') + ' (' + source.quantityUnit + ')'),
              validator: (value) {
                final text = (value ?? '').trim();
                final amount = num.tryParse(text);
                final decimals = text.contains('.') ? text.split('.').last.length : 0;
                return amount == null || amount <= 0 || decimals > 3 || text.contains('e') || text.contains('E')
                  ? tr(dialogContext, 'Enter a positive quantity with at most three decimal places.') : null;
              }),
            const SizedBox(height: 12),
            TextFormField(controller: reason, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Transfer reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a transfer reason.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.transferProductionBufferWip(
                sourceJobCardId: source.id, destinationJobCardId: destinationId,
                quantity: quantity.text, unit: source.quantityUnit, reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Transfer WIP'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _showMaterialPlan(ProductionJobCardView jobCard) async {
    try {
      final plan = await widget.api.getProductionMaterialPlan(jobCard.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Bill of Materials') + ' · ' + jobCard.jobCardNumber),
        content: SizedBox(width: 620, height: 460, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(tr(dialogContext, 'Planned finished boxes') + ': '
              + plan.plannedFinishedBoxQuantity + ' ' + plan.finishedBoxUnit),
            Text(tr(dialogContext, 'Corrugated WIP unit') + ': ' + plan.corrugatedWipUnit),
            if (plan.bufferStock) Text(tr(dialogContext, 'Buffer stock production')),
            if (!plan.masterDataValid) Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(tr(dialogContext, 'One or more BOM items no longer match active Raw Material Master Data.'),
                style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
            const SizedBox(height: 8),
            Expanded(child: ListView.separated(
              itemCount: plan.requirements.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final line = plan.requirements[index];
                return ListTile(
                  dense: true,
                  title: Text(line.itemCode + ' · ' + line.itemName),
                  subtitle: Text(tr(context, 'Per finished box') + ': ' + line.quantityPerFinishedBox + ' ' + line.unitCode
                    + '\n' + tr(context, 'Planned requirement') + ': ' + line.plannedQuantity + ' ' + line.unitCode
                    + '\n' + tr(context, 'Net issued') + ': ' + line.netIssuedQuantity + ' ' + line.unitCode
                    + '\n' + tr(context, 'Remaining to issue') + ': ' + line.remainingToIssue + ' ' + line.unitCode
                    + '\n' + tr(context, 'Master Data') + ': ' + tr(context, line.masterDataStatus)),
                );
              },
            )),
            Text(plan.issuedQuantityNote, style: Theme.of(dialogContext).textTheme.bodySmall),
          ],
        )),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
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

  Future<void> _completeJobCard(ProductionJobCardView jobCard) async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Complete Job Card?')),
      content: Text(tr(context,
        'Final completion is allowed only after Quality approves every finished box linked to this Job Card.')),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(tr(context, 'Complete Job Card'))),
      ],
    ));
    if (confirmed != true || !mounted) return;
    try {
      await widget.api.completeProductionJobCard(jobCard.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Job Card completed after Quality approval.')),
      ));
      await _load();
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
                + tr(context, 'Specification') + ': ' + job.specificationVersion + ' · '
                + tr(context, 'Planned quantity') + ': ' + job.plannedQuantity + ' ' + job.plannedQuantityUnit
                + '\n' + tr(context, 'Corrugated WIP unit') + ': ' + job.quantityUnit
                + ' · ' + tr(context, 'Material ready') + ': ' + (job.materialReady ? tr(context, 'Yes') : tr(context, 'No'))
                + (job.bufferStock ? ' · ' + tr(context, 'Buffer stock') : '')),
              children: <Widget>[
                if (job.cancellationHoldId != null) Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text(tr(context, 'Sales Order cancellation is awaiting the Production Manager decision. Production is paused.'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
                ),
                if (job.salesOrderReviewRequired) Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text(
                    tr(context, 'Sales Order amendment requires Production review')
                      + ' · ' + tr(context, 'Revision') + ' '
                      + (job.salesOrderRevisionPending?.toString() ?? '—'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                  if (widget.canDecideCancellations && job.cancellationHoldId != null
                      && _jobCards.indexWhere((candidate) => candidate.cancellationHoldId == job.cancellationHoldId) == _jobCards.indexOf(job))
                    FilledButton.icon(onPressed: () => _decideSalesOrderCancellation(job),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: Text(tr(context, 'Decide cancellation disposition'))),
                  if (widget.canManage && job.salesOrderReviewRequired)
                    OutlinedButton.icon(onPressed: () => _acknowledgeSalesOrderReview(job),
                      icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Mark reviewed'))),
                  OutlinedButton.icon(onPressed: () => _showMaterialIssues(job),
                    icon: const Icon(Icons.inventory_2_outlined), label: Text(tr(context, 'Warehouse material issues'))),
                  OutlinedButton.icon(onPressed: () => _showMaterialPlan(job),
                    icon: const Icon(Icons.list_alt_outlined), label: Text(tr(context, 'Bill of Materials'))),
                  if (widget.canTransferWip && job.bufferStock)
                    OutlinedButton.icon(onPressed: () => _transferBufferWip(job),
                      icon: const Icon(Icons.swap_horiz), label: Text(tr(context, 'Transfer buffer WIP'))),
                  if (widget.canReadQuality) OutlinedButton.icon(
                    onPressed: () => _showQualityReports(job),
                    icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Quality reports'))),
                  if (widget.canManage && !job.materialReady && job.status == 'PLANNED') FilledButton.icon(
                    onPressed: () => _confirmMaterialReady(job),
                    icon: const Icon(Icons.check_circle_outline), label: Text(tr(context, 'Confirm material ready'))),
                  if (widget.canManage && job.status == 'IN_PROGRESS')
                    FilledButton.icon(
                      onPressed: () => _completeJobCard(job),
                      icon: const Icon(Icons.verified_outlined), label: Text(tr(context, 'Complete Job Card'))),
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
).hasMatch(text)
                  ? tr(dialogContext, 'Enter a positive quantity with at most three decimal places.') : null;
              }),
            const SizedBox(height: 12),
            TextFormField(controller: reason, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Transfer reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a transfer reason.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.transferProductionBufferWip(
                sourceJobCardId: source.id, destinationJobCardId: destinationId,
                quantity: quantity.text, unit: source.quantityUnit, reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Transfer WIP'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _showMaterialPlan(ProductionJobCardView jobCard) async {
    try {
      final plan = await widget.api.getProductionMaterialPlan(jobCard.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Bill of Materials') + ' · ' + jobCard.jobCardNumber),
        content: SizedBox(width: 620, height: 460, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(tr(dialogContext, 'Planned finished boxes') + ': '
              + plan.plannedFinishedBoxQuantity + ' ' + plan.finishedBoxUnit),
            Text(tr(dialogContext, 'Corrugated WIP unit') + ': ' + plan.corrugatedWipUnit),
            if (plan.bufferStock) Text(tr(dialogContext, 'Buffer stock production')),
            if (!plan.masterDataValid) Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(tr(dialogContext, 'One or more BOM items no longer match active Raw Material Master Data.'),
                style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
            const SizedBox(height: 8),
            Expanded(child: ListView.separated(
              itemCount: plan.requirements.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final line = plan.requirements[index];
                return ListTile(
                  dense: true,
                  title: Text(line.itemCode + ' · ' + line.itemName),
                  subtitle: Text(tr(context, 'Per finished box') + ': ' + line.quantityPerFinishedBox + ' ' + line.unitCode
                    + '\n' + tr(context, 'Planned requirement') + ': ' + line.plannedQuantity + ' ' + line.unitCode
                    + '\n' + tr(context, 'Net issued') + ': ' + line.netIssuedQuantity + ' ' + line.unitCode
                    + '\n' + tr(context, 'Remaining to issue') + ': ' + line.remainingToIssue + ' ' + line.unitCode
                    + '\n' + tr(context, 'Master Data') + ': ' + tr(context, line.masterDataStatus)),
                );
              },
            )),
            Text(plan.issuedQuantityNote, style: Theme.of(dialogContext).textTheme.bodySmall),
          ],
        )),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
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

  Future<void> _completeJobCard(ProductionJobCardView jobCard) async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Complete Job Card?')),
      content: Text(tr(context,
        'Final completion is allowed only after Quality approves every finished box linked to this Job Card.')),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(tr(context, 'Complete Job Card'))),
      ],
    ));
    if (confirmed != true || !mounted) return;
    try {
      await widget.api.completeProductionJobCard(jobCard.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Job Card completed after Quality approval.')),
      ));
      await _load();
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
                + tr(context, 'Specification') + ': ' + job.specificationVersion + ' · '
                + tr(context, 'Planned quantity') + ': ' + job.plannedQuantity + ' ' + job.plannedQuantityUnit
                + '\n' + tr(context, 'Corrugated WIP unit') + ': ' + job.quantityUnit
                + ' · ' + tr(context, 'Material ready') + ': ' + (job.materialReady ? tr(context, 'Yes') : tr(context, 'No'))
                + (job.bufferStock ? ' · ' + tr(context, 'Buffer stock') : '')),
              children: <Widget>[
                if (job.cancellationHoldId != null) Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text(tr(context, 'Sales Order cancellation is awaiting the Production Manager decision. Production is paused.'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
                ),
                if (job.salesOrderReviewRequired) Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text(
                    tr(context, 'Sales Order amendment requires Production review')
                      + ' · ' + tr(context, 'Revision') + ' '
                      + (job.salesOrderRevisionPending?.toString() ?? '—'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                  if (widget.canDecideCancellations && job.cancellationHoldId != null
                      && _jobCards.indexWhere((candidate) => candidate.cancellationHoldId == job.cancellationHoldId) == _jobCards.indexOf(job))
                    FilledButton.icon(onPressed: () => _decideSalesOrderCancellation(job),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: Text(tr(context, 'Decide cancellation disposition'))),
                  if (widget.canManage && job.salesOrderReviewRequired)
                    OutlinedButton.icon(onPressed: () => _acknowledgeSalesOrderReview(job),
                      icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Mark reviewed'))),
                  OutlinedButton.icon(onPressed: () => _showMaterialIssues(job),
                    icon: const Icon(Icons.inventory_2_outlined), label: Text(tr(context, 'Warehouse material issues'))),
                  OutlinedButton.icon(onPressed: () => _showMaterialPlan(job),
                    icon: const Icon(Icons.list_alt_outlined), label: Text(tr(context, 'Bill of Materials'))),
                  if (widget.canTransferWip && job.bufferStock)
                    OutlinedButton.icon(onPressed: () => _transferBufferWip(job),
                      icon: const Icon(Icons.swap_horiz), label: Text(tr(context, 'Transfer buffer WIP'))),
                  if (widget.canReadQuality) OutlinedButton.icon(
                    onPressed: () => _showQualityReports(job),
                    icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Quality reports'))),
                  if (widget.canManage && !job.materialReady && job.status == 'PLANNED') FilledButton.icon(
                    onPressed: () => _confirmMaterialReady(job),
                    icon: const Icon(Icons.check_circle_outline), label: Text(tr(context, 'Confirm material ready'))),
                  if (widget.canManage && job.status == 'IN_PROGRESS')
                    FilledButton.icon(
                      onPressed: () => _completeJobCard(job),
                      icon: const Icon(Icons.verified_outlined), label: Text(tr(context, 'Complete Job Card'))),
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
