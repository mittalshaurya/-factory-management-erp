import 'dart:convert';

import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

String _salesDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

class SalesOrdersPage extends StatefulWidget {
  const SalesOrdersPage({required this.api, required this.group, required this.canWrite, super.key});
  final ErpApiClient api;
  final String group;
  final bool canWrite;

  @override
  State<SalesOrdersPage> createState() => _SalesOrdersPageState();
}

class _SalesOrdersPageState extends State<SalesOrdersPage> {
  List<SalesOrder> _orders = <SalesOrder>[];
  List<SalesCustomer> _customers = <SalesCustomer>[];
  List<BoxSpecification> _specifications = <BoxSpecification>[];
  String _status = '';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.listSalesOrders(group: widget.group, status: _status),
        widget.api.listSalesCustomers(category: widget.group, active: null),
        widget.api.listBoxSpecifications(active: true),
      ]);
      if (!mounted) return;
      setState(() {
        _orders = results[0] as List<SalesOrder>;
        _customers = results[1] as List<SalesCustomer>;
        _specifications = results[2] as List<BoxSpecification>;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr(context, 'Sales Orders could not be loaded.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createOrder() async {
    final customers = _customers.where((value) => value.active).toList(growable: false);
    final specifications = _specifications.where((value) =>
      value.active && value.latestVersionId != null).toList(growable: false);
    List<UnitOfMeasure> units;
    try {
      units = (await widget.api.listUnits()).where((value) => value.active).toList(growable: false);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    if (!mounted) return;
    if (customers.isEmpty || specifications.isEmpty || units.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Add an active customer, Box Specification and unit before creating an order.')),
      ));
      return;
    }

    final number = TextEditingController();
    final quantity = TextEditingController();
    final notes = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? customerId = customers.first.id;
    String? specificationVersionId = specifications.first.latestVersionId;
    String? unitId = units.first.id;
    DateTime dueDate = DateTime.now().add(const Duration(days: 7));
    bool saving = false;
    String? dialogError;

    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Create Sales Order')),
        content: SizedBox(width: 520, child: SingleChildScrollView(child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            TextFormField(controller: number, decoration: InputDecoration(
              labelText: tr(dialogContext, 'Sales Order number'), border: const OutlineInputBorder()),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a Sales Order number.') : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: customerId, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Customer')),
              items: customers.map((customer) => DropdownMenuItem<String>(
                value: customer.id, child: Text('${customer.name} · ${tr(dialogContext, customer.category)}'),
              )).toList(growable: false),
              onChanged: saving ? null : (value) => setDialogState(() => customerId = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: specificationVersionId, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Box Specification')),
              items: specifications.map((specification) => DropdownMenuItem<String>(
                value: specification.latestVersionId,
                child: Text('${specification.specificationCode} · ${specification.name} · v${specification.latestVersionNumber}'),
              )).toList(growable: false),
              onChanged: saving ? null : (value) => setDialogState(() => specificationVersionId = value),
            ),
            const SizedBox(height: 12),
            Row(children: <Widget>[
              Expanded(child: TextFormField(controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: tr(dialogContext, 'Order quantity')),
                validator: (value) {
                  final parsed = num.tryParse(value ?? '');
                  return parsed == null || parsed <= 0 ? tr(dialogContext, 'Enter a positive quantity.') : null;
                })),
              const SizedBox(width: 12),
              Expanded(child: DropdownButtonFormField<String>(
                value: unitId, isExpanded: true,
                decoration: InputDecoration(labelText: tr(dialogContext, 'Unit')),
                items: units.map((unit) => DropdownMenuItem<String>(
                  value: unit.id, child: Text('${unit.code} · ${unit.name}'),
                )).toList(growable: false),
                onChanged: saving ? null : (value) => setDialogState(() => unitId = value),
              )),
            ]),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(dialogContext, 'Due date')),
              subtitle: Text(_salesDate(dueDate)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: saving ? null : () async {
                final selected = await showDatePicker(
                  context: dialogContext, initialDate: dueDate,
                  firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (selected != null) setDialogState(() => dueDate = selected);
              },
            ),
            TextFormField(controller: notes, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Notes (optional)'))),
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
            if (!formKey.currentState!.validate() || customerId == null ||
                specificationVersionId == null || unitId == null) return;
            setDialogState(() { saving = true; dialogError = null; });
            try {
              final customer = customers.firstWhere((value) => value.id == customerId);
              await widget.api.createSalesOrder(
                salesOrderNumber: number.text, customerId: customer.id,
                salesGroup: customer.category, boxSpecificationVersionId: specificationVersionId!,
                quantity: quantity.text, quantityUnitId: unitId!, dueDate: _salesDate(dueDate),
                notes: notes.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } on ApiException catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.message);
            } catch (_) {
              if (dialogContext.mounted) setDialogState(
                () => dialogError = tr(dialogContext, 'Sales Order could not be saved.'));
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Create'))),
        ],
      )),
    );
    number.dispose(); quantity.dispose(); notes.dispose();
    if (saved == true) await _load();
  }

  Future<void> _amendOrder(SalesOrder order) async {
    final quantity = TextEditingController(text: order.quantity);
    final reason = TextEditingController();
    String selectedSpecificationVersionId = order.boxSpecificationVersionId;
    DateTime dueDate = DateTime.parse(order.dueDate);
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? dialogError;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Amend Sales Order') + ' · ' + order.salesOrderNumber),
        content: SizedBox(width: 460, child: Form(key: formKey, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            DropdownButtonFormField<String>(
              value: selectedSpecificationVersionId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr(dialogContext, 'Box Specification version'),
                helperText: tr(dialogContext, 'Changing the specification creates a revision that Production must review.')),
              items: <DropdownMenuItem<String>>[
                DropdownMenuItem(value: order.boxSpecificationVersionId,
                  child: Text(tr(dialogContext, 'Current specification') + ' · ' + order.boxSpecificationVersionId.substring(0, 8))),
                ..._specifications.where((spec) => spec.active && spec.latestVersionId != null
                    && spec.latestVersionId != order.boxSpecificationVersionId)
                  .map((spec) => DropdownMenuItem<String>(
                    value: spec.latestVersionId!,
                    child: Text(spec.specificationCode + ' · ' + spec.name + ' · v' + (spec.latestVersionNumber ?? 0).toString()))),
              ],
              onChanged: saving ? null : (value) {
                if (value != null) setDialogState(() => selectedSpecificationVersionId = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(dialogContext, 'Order quantity')),
              validator: (value) {
                final parsed = num.tryParse(value ?? '');
                return parsed == null || parsed <= 0 ? tr(dialogContext, 'Enter a positive quantity.') : null;
              }),
            ListTile(contentPadding: EdgeInsets.zero, title: Text(tr(dialogContext, 'Due date')),
              subtitle: Text(_salesDate(dueDate)), trailing: const Icon(Icons.calendar_today_outlined),
              onTap: saving ? null : () async {
                final selected = await showDatePicker(context: dialogContext,
                  initialDate: dueDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (selected != null) setDialogState(() => dueDate = selected);
              }),
            TextFormField(controller: reason, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Amendment reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter an amendment reason.') : null),
            if (dialogError != null) Text(dialogError!,
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!formKey.currentState!.validate()) return;
            setDialogState(() { saving = true; dialogError = null; });
            try {
              await widget.api.amendSalesOrder(orderId: order.id, version: order.version,
                changeReason: reason.text, quantity: quantity.text,
                boxSpecificationVersionId: selectedSpecificationVersionId == order.boxSpecificationVersionId ? null : selectedSpecificationVersionId,
                dueDate: _salesDate(dueDate));
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } on ApiException catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.message);
            } catch (_) {
              if (dialogContext.mounted) setDialogState(
                () => dialogError = tr(dialogContext, 'Sales Order amendment failed.'));
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save amendment'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose();
    if (saved == true) await _load();
  }

  Future<void> _cancelSalesOrder(SalesOrder order) async {
    String reasonText = '';
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Cancel Sales Order') + ' · ' + order.salesOrderNumber),
        content: SizedBox(width: 480, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(tr(dialogContext, 'Sales cancellation is allowed before or after Production starts. If a Job Card exists, the Production Manager decides whether to stop it or continue as buffer stock.')),
            const SizedBox(height: 8),
            Text(tr(dialogContext, 'When a Job Card exists, its WIP and finished boxes are held until the Production Manager decides. If no Job Card exists, pre-exit Dispatch shipments are cancelled and their Warehouse reservations are released.')),
            const SizedBox(height: 8),
            Text(tr(dialogContext, 'The Production Manager must decide whether to stop production or continue as buffer stock. Until then, affected stock remains unavailable.')),
            const SizedBox(height: 12),
            TextFormField(initialValue: '', onChanged: (value) => reasonText = value, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Cancellation reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a cancellation reason.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Keep Sales Order'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.cancelSalesOrder(salesOrderId: order.id, reason: reasonText);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } on ApiException catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.message);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Place cancellation hold'))),
        ],
      )),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Sales Order cancelled; Production Manager decision is pending and affected stock remains unavailable.')),
      ));
      await _load();
    }
  }

  Future<void> _createDispatchRequest(SalesOrder order) async {
    final quantity = TextEditingController(text: order.quantity);
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<SalesDispatchRequestView>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Create Dispatch Request')),
        content: SizedBox(width: 440, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${order.salesOrderNumber} · ${tr(dialogContext, 'Order quantity')}: ${order.quantity}'),
            const SizedBox(height: 12),
            TextFormField(controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(dialogContext, 'Planned shipment quantity'),
                border: const OutlineInputBorder(),
                helperText: tr(dialogContext, 'Each Dispatch Request represents one shipment. Partial shipments require a separate Admin approval in Dispatch.')),
              validator: (value) {
                final parsed = num.tryParse(value ?? '');
                return parsed == null || parsed <= 0
                  ? tr(dialogContext, 'Enter a positive quantity.') : null;
              }),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              final request = await widget.api.createSalesDispatchRequest(
                salesOrderId: order.id, plannedShipmentQuantity: quantity.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, request);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Assign to Dispatch'))),
        ],
      )),
    );
    quantity.dispose();
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Dispatch Request assigned to Dispatch') + ': ' + saved.requestReference),
      ));
    }
  }

  Future<void> _cancelDispatchRequest(SalesOrder order, SalesDispatchRequestView request) async {
    final reference = TextEditingController();
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Cancel Dispatch Request')),
        content: SizedBox(width: 460, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${order.salesOrderNumber} · ${request.requestReference}'),
            const SizedBox(height: 12),
            TextFormField(controller: reference,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Sales cancellation reference')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a cancellation reference.') : null),
            const SizedBox(height: 8),
            TextFormField(controller: reason, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Cancellation reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a cancellation reason.') : null),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Keep request'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.cancelSalesDispatchRequest(
                salesOrderId: order.id, requestId: request.id,
                cancellationReference: reference.text, reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Cancel request'))),
        ],
      )),
    );
    reference.dispose(); reason.dispose();
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Dispatch Request cancelled.')),
      ));
      await _showDispatchRequests(order);
    }
  }

  Future<SalesDeliveryConfirmation?> _recordCustomerDelivery(
      SalesOrder order, SalesDispatchRequestView request, String initialQuantity) {
    return showDialog<SalesDeliveryConfirmation>(
      context: context,
      builder: (_) => _SalesDeliveryConfirmationDialog(
        api: widget.api,
        order: order,
        request: request,
        initialQuantity: initialQuantity,
      ),
    );
  }

  Future<SalesDeliveryConfirmation?> _resolveDeliveryDiscrepancy(
      SalesOrder order, SalesDispatchRequestView request) async {
    final disposition = TextEditingController();
    final quantity = TextEditingController(text: '0');
    final reason = TextEditingController();
    final evidence = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<SalesDeliveryConfirmation>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Admin delivery discrepancy disposition')),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${order.salesOrderNumber} · ${request.dispatchReference ?? request.requestReference}'),
            const SizedBox(height: 12),
            TextFormField(controller: disposition,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Disposition')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter the Admin disposition.') : null),
            const SizedBox(height: 8),
            TextFormField(controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(dialogContext, 'Quantity explicitly accounted for'),
                helperText: tr(dialogContext, 'Use zero when the shortfall still requires follow-up.')),
              validator: (value) {
                final parsed = num.tryParse(value ?? '');
                return parsed == null || parsed < 0
                  ? tr(dialogContext, 'Enter a valid non-negative quantity.') : null;
              }),
            const SizedBox(height: 8),
            TextFormField(controller: reason, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Admin resolution reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter the Admin resolution reason.') : null),
            const SizedBox(height: 8),
            TextFormField(controller: evidence,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Reviewed evidence reference'))),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              final value = await widget.api.resolveSalesDeliveryDiscrepancy(
                salesOrderId: order.id, requestId: request.id,
                disposition: disposition.text, accountedQuantity: quantity.text,
                reason: reason.text, reviewedEvidenceReference: evidence.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, value);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save Admin disposition'))),
        ],
      )),
    );
    disposition.dispose(); quantity.dispose(); reason.dispose(); evidence.dispose();
    return saved;
  }

  Future<SalesCustomerReturn?> _reportCustomerReturn(
      SalesOrder order, SalesDispatchRequestView request) async {
    final quantity = TextEditingController(text: '1');
    final findings = TextEditingController();
    final evidence = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<SalesCustomerReturn>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Report customer return')),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${order.salesOrderNumber} · ${request.dispatchReference ?? request.requestReference}'),
            const SizedBox(height: 12),
            TextFormField(controller: quantity,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Returned box quantity')),
              validator: (value) {
                final parsed = num.tryParse(value ?? '');
                return parsed == null || parsed <= 0 || parsed != parsed.truncateToDouble()
                  ? tr(dialogContext, 'Enter a positive whole number of returned boxes.') : null;
              }),
            const SizedBox(height: 8),
            TextFormField(controller: findings, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Customer return findings')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter the customer return findings.') : null),
            const SizedBox(height: 8),
            TextFormField(controller: evidence,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Return evidence reference'))),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              final value = await widget.api.reportSalesCustomerReturn(
                salesOrderId: order.id, requestId: request.id,
                requestedQuantity: quantity.text, customerFindings: findings.text,
                evidenceReference: evidence.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, value);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save return report'))),
        ],
      )),
    );
    quantity.dispose(); findings.dispose(); evidence.dispose();
    return saved;
  }

  Future<SalesCustomerReturn?> _resolveCustomerReturn(
      SalesOrder order, SalesCustomerReturn customerReturn) async {
    String disposition = 'REDELIVER';
    final quantity = TextEditingController(text: '0');
    final reason = TextEditingController();
    final evidence = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<SalesCustomerReturn>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Admin customer return disposition')),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${customerReturn.returnReference} · ${customerReturn.receivedBoxCount}/${customerReturn.requestedQuantity}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: disposition, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Return disposition')),
              items: <String>['REDELIVER','CREDIT'].map((value) =>
                DropdownMenuItem<String>(
                  value: value,
                  enabled: value != 'REDELIVER'
                    || customerReturn.qualityApprovedCount == customerReturn.receivedBoxCount,
                  child: Text(tr(dialogContext, value)))).toList(),
              onChanged: saving ? null : (value) => setDialogState(() {
                disposition = value ?? 'REDELIVER';
                quantity.text = disposition == 'CREDIT' ? customerReturn.requestedQuantity : '0';
              }),
            ),
            const SizedBox(height: 8),
            TextFormField(controller: quantity, readOnly: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Quantity accounted for'))),
            const SizedBox(height: 8),
            TextFormField(controller: reason, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Admin return resolution reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter the Admin return resolution reason.') : null),
            const SizedBox(height: 8),
            TextFormField(controller: evidence,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Reviewed evidence reference'))),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            setDialogState(() { saving = true; error = null; });
            try {
              final value = await widget.api.resolveSalesCustomerReturn(
                salesOrderId: order.id, returnId: customerReturn.id,
                disposition: disposition, accountedQuantity: quantity.text,
                reason: reason.text, reviewedEvidenceReference: evidence.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, value);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save Admin return disposition'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose(); evidence.dispose();
    return saved;
  }

  Future<void> _showDispatchRequests(SalesOrder order) async {
    try {
      final requests = await widget.api.listSalesDispatchRequests(order.id);
      final returns = await widget.api.listSalesCustomerReturns(order.id);
      final Map<String, List<SalesCustomerReturn>> returnsByRequest = <String, List<SalesCustomerReturn>>{};
      for (final value in returns) {
        returnsByRequest.putIfAbsent(value.salesDispatchRequestId, () => <SalesCustomerReturn>[]).add(value);
      }
      final Map<String, DispatchShipmentView> shipmentById = <String, DispatchShipmentView>{};
      try {
        for (final shipment in await widget.api.listDispatchShipments()) {
          shipmentById[shipment.id] = shipment;
        }
      } catch (_) {
        // Sales read access can exist without Dispatch read access; the backend
        // still enforces the factory-exit gate on the confirmation endpoint.
      }
      final Map<String, SalesDeliveryConfirmation?> deliveryByRequest = <String, SalesDeliveryConfirmation?>{};
      for (final request in requests.where((value) => value.status == 'DISPATCH_CREATED')) {
        try {
          deliveryByRequest[request.id] = await widget.api.getSalesDeliveryConfirmation(
            salesOrderId: order.id, requestId: request.id);
        } on ApiException catch (error) {
          if (error.statusCode != 404) rethrow;
          deliveryByRequest[request.id] = null;
        }
      }
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) =>
        StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tr(dialogContext, 'Dispatch Requests') + ' · ' + order.salesOrderNumber),
          content: SizedBox(width: 680, height: 460,
            child: requests.isEmpty
              ? Center(child: Text(tr(dialogContext, 'No Dispatch Requests found.')))
              : ListView.separated(itemCount: requests.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    final shipment = request.dispatchShipmentId == null
                      ? null : shipmentById[request.dispatchShipmentId];
                    final confirmation = deliveryByRequest[request.id];
                    final orderOpen = order.status != 'CLOSED' && order.status != 'CANCELLED';
                    final canConfirm = orderOpen && request.status == 'DISPATCH_CREATED'
                      && (shipment == null || shipment.status == 'DISPATCH_COMPLETED');
                    final canReportReturn = widget.canWrite && order.status != 'CANCELLED'
                      && request.status == 'DISPATCH_CREATED' && confirmation != null
                      && (confirmation.outcome == 'DELIVERED' || confirmation.outcome == 'PARTIAL_DELIVERY')
                      && (shipment == null || shipment.status == 'DISPATCH_COMPLETED');
                    final requestReturns = returnsByRequest[request.id] ?? <SalesCustomerReturn>[];
                    final canResolve = orderOpen && widget.canWrite && confirmation != null
                      && (confirmation.outcome == 'PARTIAL_DELIVERY'
                        || confirmation.outcome == 'DISCREPANCY_REPORTED'
                        || confirmation.outcome == 'FAILED'
                        || confirmation.outcome == 'REFUSED');
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                      ListTile(
                        title: Text('${request.requestReference} · ${tr(context, request.status)}'),
                        subtitle: Text('${request.customerName}\n${request.plannedShipmentQuantity} / ${request.orderQuantity} ${request.quantityUnitCode} · ${request.productReference}'
                          + (request.dispatchReference == null ? '' : '\n${request.dispatchReference}')
                          + (shipment == null ? '' : '\n${tr(context, 'Actual loaded quantity')}: ${shipment.actualLoadedQuantity}')
                          + (request.cancellationReason == null ? '' : '\n${request.cancellationReason}')),
                        trailing: (request.status == 'ASSIGNED' || request.status == 'DISPATCH_CREATED')
                          ? IconButton(tooltip: tr(context, 'Cancel Dispatch Request'),
                              onPressed: () => _cancelDispatchRequest(order, request),
                              icon: const Icon(Icons.cancel_outlined))
                          : null,
                      ),
                      if (confirmation != null)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Text('${tr(context, 'Customer delivery')}: ${tr(context, confirmation.outcome)} · ${confirmation.deliveredQuantity}'
                            + (confirmation.resolution == null ? '' : '\n${tr(context, 'Admin disposition')}: ${confirmation.resolution!.disposition} · ${confirmation.resolution!.accountedQuantity}'))),
                      for (final customerReturn in requestReturns)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                            Text('${tr(context, 'Customer return')}: ${customerReturn.returnReference} · ${tr(context, customerReturn.status)} · ${customerReturn.receivedBoxCount}/${customerReturn.requestedQuantity}'),
                            Text(customerReturn.customerFindings),
                            if (customerReturn.evidenceReference != null && customerReturn.evidenceReference!.isNotEmpty)
                              Text('${tr(context, 'Return evidence reference')}: ${customerReturn.evidenceReference}'),
                            Text('${tr(context, 'Quality approved')}: ${customerReturn.qualityApprovedCount} · ${tr(context, 'Quality rejected')}: ${customerReturn.qualityRejectedCount} · ${tr(context, 'Quality pending')}: ${customerReturn.pendingQualityCount}'),
                            if (customerReturn.resolution != null)
                              Text('${tr(context, 'Admin disposition')}: ${tr(context, customerReturn.resolution!.disposition)} · ${customerReturn.resolution!.accountedQuantity}'
                                + (customerReturn.resolution!.followUpDispatchRequestId == null ? ''
                                  : '\n${tr(context, 'Follow-up Dispatch Request')}: ${customerReturn.resolution!.followUpDispatchRequestId}')),
                            if (widget.canWrite && customerReturn.resolution == null
                                && customerReturn.receivedBoxCount == num.tryParse(customerReturn.requestedQuantity)
                                && customerReturn.pendingQualityCount == 0)
                              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                                onPressed: () async {
                                  final saved = await _resolveCustomerReturn(order, customerReturn);
                                  if (saved != null && dialogContext.mounted) {
                                    setDialogState(() {
                                      final list = returnsByRequest[request.id] ?? <SalesCustomerReturn>[];
                                      final at = list.indexWhere((value) => value.id == saved.id);
                                      if (at >= 0) list[at] = saved;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.assignment_turned_in_outlined),
                                label: Text(tr(context, 'Resolve customer return')),
                              )),
                          ])),
                      if (canReportReturn)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                            onPressed: () async {
                              final saved = await _reportCustomerReturn(order, request);
                              if (saved != null && dialogContext.mounted) {
                                setDialogState(() => returnsByRequest.putIfAbsent(request.id, () => <SalesCustomerReturn>[]).insert(0, saved));
                              }
                            },
                            icon: const Icon(Icons.assignment_return_outlined),
                            label: Text(tr(context, 'Report customer return')),
                          ))),
                      if (canConfirm)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                            onPressed: () async {
                              final initial = shipment == null || shipment.actualLoadedQuantity == '0'
                                ? request.plannedShipmentQuantity : shipment.actualLoadedQuantity;
                              final saved = await _recordCustomerDelivery(order, request, initial);
                              if (saved != null && dialogContext.mounted) {
                                setDialogState(() => deliveryByRequest[request.id] = saved);
                              }
                            },
                            icon: const Icon(Icons.fact_check_outlined),
                            label: Text(tr(context, confirmation == null
                              ? 'Record customer delivery' : 'Add delivery confirmation revision')),
                          ))),
                      if (canResolve)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                            onPressed: () async {
                              final saved = await _resolveDeliveryDiscrepancy(order, request);
                              if (saved != null && dialogContext.mounted) {
                                setDialogState(() => deliveryByRequest[request.id] = saved);
                              }
                            },
                            icon: const Icon(Icons.rule_folder_outlined),
                            label: Text(tr(context, confirmation.resolution == null
                              ? 'Resolve delivery discrepancy' : 'Revise Admin disposition')),
                          ))),
                      if (request.status == 'DISPATCH_CREATED' && shipment != null
                          && shipment.status != 'DISPATCH_COMPLETED' && confirmation == null)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Text(tr(context, 'Awaiting Dispatch factory exit'))),
                    ]);
                  })),
          actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Close')))],
        )));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showHistory(SalesOrder order) async {
    try {
      final versions = await widget.api.listSalesOrderVersions(order.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Order revision history') + ' · ' + order.salesOrderNumber),
        content: SizedBox(width: 620, height: 420, child: versions.isEmpty
          ? Center(child: Text(tr(dialogContext, 'No order revisions found.')))
          : ListView.separated(itemCount: versions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final version = versions[index];
              return ListTile(
                title: Text('${tr(context, 'Revision')} ${version.versionNumber} · ${version.changeReason}'),
                subtitle: Text('${version.changedAt.toLocal()}\n${jsonEncode(version.snapshot)}'),
              );
            })),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, widget.group == 'PARAS' ? 'Paras Sales Orders' : 'Others Sales Orders')),
      actions: <Widget>[
        PopupMenuButton<String>(
          tooltip: tr(context, 'Filter orders'),
          initialValue: _status,
          onSelected: (value) { setState(() => _status = value); _load(); },
          itemBuilder: (_) => <PopupMenuEntry<String>>[
            PopupMenuItem(value: '', child: Text(tr(context, 'All statuses'))),
            PopupMenuItem(value: 'DRAFT', child: Text(tr(context, 'DRAFT'))),
            PopupMenuItem(value: 'CLOSED', child: Text(tr(context, 'CLOSED'))),
            PopupMenuItem(value: 'CANCELLED', child: Text(tr(context, 'CANCELLED'))),
          ],
          icon: const Icon(Icons.filter_list),
        ),
        IconButton(tooltip: tr(context, 'Refresh'), onPressed: _load, icon: const Icon(Icons.refresh)),
        const LanguageMenuButton(),
      ],
    ),
    floatingActionButton: widget.canWrite
      ? FloatingActionButton.extended(onPressed: _createOrder,
          icon: const Icon(Icons.add), label: Text(tr(context, 'Create Sales Order')))
      : null,
    body: _loading ? const Center(child: CircularProgressIndicator())
      : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh),
              label: Text(tr(context, 'Retry'))),
          ])))
      : _orders.isEmpty ? Center(child: Text(tr(context, 'No Sales Orders found.')))
      : RefreshIndicator(onRefresh: _load, child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: _orders.length, separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final order = _orders[index];
            final matchingCustomers = _customers.where((value) => value.id == order.customerId);
            final matchingSpecifications = _specifications.where((value) => value.latestVersionId == order.boxSpecificationVersionId);
            final customer = matchingCustomers.isEmpty ? null : matchingCustomers.first;
            final spec = matchingSpecifications.isEmpty ? null : matchingSpecifications.first;
            return Card(child: Padding(padding: const EdgeInsets.all(8), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Row(children: <Widget>[
                  Expanded(child: Text(order.salesOrderNumber,
                    style: Theme.of(context).textTheme.titleMedium)),
                  Chip(label: Text(tr(context, order.status))),
                ]),
                Text('${customer?.name ?? order.customerId} · ${tr(context, order.salesGroup)}'),
                Text('${tr(context, 'Box Specification')}: ${spec?.name ?? order.boxSpecificationVersionId}'),
                Text('${tr(context, 'Quantity')}: ${order.quantity} · ${tr(context, 'Due date')}: ${order.dueDate}'),
                if (order.notes != null && order.notes!.isNotEmpty) Text(order.notes!),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: <Widget>[
                  OutlinedButton.icon(onPressed: () => _showHistory(order),
                    icon: const Icon(Icons.history), label: Text(tr(context, 'History'))),
                  OutlinedButton.icon(onPressed: () => _showDispatchRequests(order),
                    icon: const Icon(Icons.local_shipping_outlined), label: Text(tr(context, 'Dispatch Requests'))),
                  if (widget.canWrite && order.status != 'CLOSED' && order.status != 'CANCELLED')
                    OutlinedButton.icon(onPressed: () => _createDispatchRequest(order),
                      icon: const Icon(Icons.assignment_turned_in_outlined),
                      label: Text(tr(context, 'Create Dispatch Request'))),
                  if (widget.canWrite && order.status != 'CLOSED' && order.status != 'CANCELLED')
                    OutlinedButton.icon(onPressed: () => _amendOrder(order),
                      icon: const Icon(Icons.edit_outlined), label: Text(tr(context, 'Amend'))),
                  if (widget.canWrite && order.status != 'CLOSED' && order.status != 'CANCELLED')
                    OutlinedButton.icon(onPressed: () => _cancelSalesOrder(order),
                      icon: const Icon(Icons.pause_circle_outline),
                      label: Text(tr(context, 'Cancel Sales Order'))),
                ]),
              ],
            )));
          },
        )),
  );
}

class _BomDraft {
  _BomDraft({this.itemId, String quantity = ''}) : quantity = TextEditingController(text: quantity);
  String? itemId;
  final TextEditingController quantity;
}

class BoxSpecificationsPage extends StatefulWidget {
  const BoxSpecificationsPage({required this.api, required this.canWrite, super.key});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<BoxSpecificationsPage> createState() => _BoxSpecificationsPageState();
}

class _BoxSpecificationsPageState extends State<BoxSpecificationsPage> {
  final TextEditingController _search = TextEditingController();
  List<BoxSpecification> _specifications = <BoxSpecification>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await widget.api.listBoxSpecifications(active: null, query: _search.text);
      if (mounted) setState(() => _specifications = values);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr(context, 'Box Specifications could not be loaded.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _decodeAttributes(String value) {
    try {
      final decoded = jsonDecode(value.isEmpty ? '{}' : value);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) { return null; }
  }

  Future<void> _showSpecificationEditor({BoxSpecification? specification}) async {
    final code = TextEditingController(text: specification?.specificationCode ?? '');
    final name = TextEditingController(text: specification?.name ?? '');
    final attributes = TextEditingController(text: const JsonEncoder.withIndent('  ').convert(specification?.attributes ?? <String, dynamic>{}));
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? dialogError;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, specification == null ? 'Create Box Specification' : 'Add specification version')),
        content: SizedBox(width: 560, child: SingleChildScrollView(child: Form(
          key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            if (specification == null) ...<Widget>[
              TextFormField(controller: code, decoration: InputDecoration(
                labelText: tr(dialogContext, 'Specification code')),
                validator: (value) => value == null || value.trim().isEmpty
                  ? tr(dialogContext, 'Enter a specification code.') : null),
              TextFormField(controller: name, decoration: InputDecoration(
                labelText: tr(dialogContext, 'Specification name')),
                validator: (value) => value == null || value.trim().isEmpty
                  ? tr(dialogContext, 'Enter a specification name.') : null),
            ],
            TextFormField(controller: attributes, minLines: 5, maxLines: 10,
              decoration: InputDecoration(
                labelText: tr(dialogContext, 'Specification attributes (JSON object)'),
                helperText: tr(dialogContext, 'Use only the dimensions and values supplied by the factory.')),
              validator: (value) => _decodeAttributes(value ?? '') == null
                ? tr(dialogContext, 'Enter a valid JSON object.') : null),
            TextFormField(controller: reason, decoration: InputDecoration(
              labelText: tr(dialogContext, 'Change reason'),
              helperText: specification == null ? tr(dialogContext, 'Optional for the first version.') : null),
              validator: (value) => specification != null && (value == null || value.trim().isEmpty)
                ? tr(dialogContext, 'Enter a change reason.') : null),
            if (dialogError != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(dialogError!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ]),
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!formKey.currentState!.validate()) return;
            final decoded = _decodeAttributes(attributes.text)!;
            setDialogState(() { saving = true; dialogError = null; });
            try {
              if (specification == null) {
                await widget.api.createBoxSpecification(specificationCode: code.text, name: name.text,
                  attributes: decoded, changeReason: reason.text);
              } else {
                await widget.api.addBoxSpecificationVersion(specificationId: specification.id,
                  attributes: decoded, changeReason: reason.text, version: specification.version);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } on ApiException catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.message);
            } catch (_) {
              if (dialogContext.mounted) setDialogState(
                () => dialogError = tr(dialogContext, 'Box Specification could not be saved.'));
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save'))),
        ],
      )),
    );
    code.dispose(); name.dispose(); attributes.dispose(); reason.dispose();
    if (saved == true) await _load();
  }

  Future<void> _configureProductionMapping(BoxSpecification specification) async {
    List<ItemMaster> items;
    try {
      items = (await widget.api.listItems()).where((item) => item.active && item.itemType != null).toList();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    final finishedGoods = items.where((item) => item.itemType == 'FINISHED_GOOD' && item.baseUnitCode.toUpperCase() == 'BOX').toList();
    final rawMaterials = items.where((item) => item.itemType == 'RAW_MATERIAL').toList();
    if (finishedGoods.isEmpty || rawMaterials.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Classify active Finished Good and Raw Material items in Master Data first.'))));
      return;
    }
    final existingFinishedGood = specification.attributes['finishedGoodItemId']?.toString();
    String selectedFinishedGood = finishedGoods.any((item) => item.id == existingFinishedGood)
      ? existingFinishedGood! : finishedGoods.first.id;
    final rawBom = specification.attributes['billOfMaterials'];
    final lines = <_BomDraft>[];
    if (rawBom is List) {
      for (final value in rawBom) {
        if (value is Map) {
          final itemId = value['rawMaterialItemId']?.toString();
          final qty = value['quantityPerFinishedBox']?.toString() ?? '';
          if (rawMaterials.any((item) => item.id == itemId)) {
            lines.add(_BomDraft(itemId: itemId, quantity: qty));
          }
        }
      }
    }
    if (lines.isEmpty) lines.add(_BomDraft(itemId: rawMaterials.first.id));
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? dialogError;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Finished Good and Bill of Materials')),
        content: SizedBox(width: 620, child: SingleChildScrollView(child: Form(
          key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            DropdownButtonFormField<String>(
              value: selectedFinishedGood, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Finished Good inventory item')),
              items: finishedGoods.map((item) => DropdownMenuItem<String>(
                value: item.id, child: Text(item.code + ' · ' + item.name))).toList(growable: false),
              onChanged: saving ? null : (value) { if (value != null) setDialogState(() => selectedFinishedGood = value); },
            ),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft,
              child: Text(tr(dialogContext, 'Raw materials required per finished box'))),
            ...lines.asMap().entries.map((entry) {
              final index = entry.key;
              final line = entry.value;
              final selectedItem = rawMaterials.where((item) => item.id == line.itemId).firstOrNull;
              return Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: <Widget>[
                Expanded(flex: 3, child: DropdownButtonFormField<String>(
                  value: line.itemId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr(dialogContext, 'Raw Material')),
                  items: rawMaterials.map((item) => DropdownMenuItem<String>(
                    value: item.id, child: Text(item.code + ' · ' + item.name, overflow: TextOverflow.ellipsis))).toList(growable: false),
                  onChanged: saving ? null : (value) { if (value != null) setDialogState(() => line.itemId = value); },
                )),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: TextFormField(
                  controller: line.quantity,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: tr(dialogContext, 'Quantity per box')
                    + (selectedItem == null ? '' : ' (' + selectedItem.baseUnitCode + ')')),
                  validator: (value) {
                    final amount = num.tryParse(value ?? '');
                    return amount == null || amount <= 0 ? tr(dialogContext, 'Enter a positive quantity.') : null;
                  },
                )),
                IconButton(tooltip: tr(dialogContext, 'Remove material'),
                  onPressed: saving || lines.length == 1 ? null : () => setDialogState(() {
                    final removed = lines.removeAt(index);
                    removed.quantity.dispose();
                  }), icon: const Icon(Icons.delete_outline)),
              ]));
            }),
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(
              onPressed: saving || lines.length >= 100 ? null : () => setDialogState(() =>
                lines.add(_BomDraft(itemId: rawMaterials.first.id))),
              icon: const Icon(Icons.add), label: Text(tr(dialogContext, 'Add raw material')))),
            const SizedBox(height: 8),
            TextFormField(controller: reason, decoration: InputDecoration(
              labelText: tr(dialogContext, 'Change reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a change reason.') : null),
            if (dialogError != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(dialogError!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ]),
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!formKey.currentState!.validate()) return;
            final ids = lines.map((line) => line.itemId).toList();
            if (ids.any((id) => id == null) || ids.toSet().length != ids.length) {
              setDialogState(() => dialogError = tr(dialogContext, 'Select a different Raw Material for each line.'));
              return;
            }
            final bom = lines.map((line) {
              final item = rawMaterials.firstWhere((candidate) => candidate.id == line.itemId);
              return <String, Object?>{
                'rawMaterialItemId': item.id,
                'quantityPerFinishedBox': line.quantity.text.trim(),
                'unitCode': item.baseUnitCode,
              };
            }).toList(growable: false);
            setDialogState(() { saving = true; dialogError = null; });
            try {
              await widget.api.updateBoxSpecificationProductionMapping(
                specificationId: specification.id,
                finishedGoodItemId: selectedFinishedGood,
                billOfMaterials: bom,
                changeReason: reason.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } on ApiException catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.message);
            } catch (error) {
              if (dialogContext.mounted) setDialogState(() => dialogError = error.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Save production mapping'))),
        ],
      )),
    );
    reason.dispose();
    for (final line in lines) { line.quantity.dispose(); }
    if (saved == true && mounted) await _load();
  }

  Future<void> _showHistory(BoxSpecification specification) async {
    try {
      final versions = await widget.api.listBoxSpecificationVersions(specification.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Specification version history') + ' · ' + specification.specificationCode),
        content: SizedBox(width: 620, height: 420, child: versions.isEmpty
          ? Center(child: Text(tr(dialogContext, 'No specification versions found.')))
          : ListView.separated(itemCount: versions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final version = versions[index];
              return ListTile(
                title: Text('${tr(context, 'Version')} ${version.versionNumber} · ${version.changeReason}'),
                subtitle: Text('${version.createdAt.toLocal()}\n${jsonEncode(version.attributes)}'),
              );
            })),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'Box Specifications')),
      actions: <Widget>[
        IconButton(tooltip: tr(context, 'Refresh'), onPressed: _load, icon: const Icon(Icons.refresh)),
        const LanguageMenuButton(),
      ]),
    floatingActionButton: widget.canWrite ? FloatingActionButton.extended(
      onPressed: () => _showSpecificationEditor(),
      icon: const Icon(Icons.add), label: Text(tr(context, 'Create specification'))) : null,
    body: Column(children: <Widget>[
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: TextField(
        controller: _search, textInputAction: TextInputAction.search,
        decoration: InputDecoration(labelText: tr(context, 'Search specifications'),
          prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
        onSubmitted: (_) => _load())),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(_error!), const SizedBox(height: 8),
            OutlinedButton(onPressed: _load, child: Text(tr(context, 'Retry'))),
          ]))
        : _specifications.isEmpty ? Center(child: Text(tr(context, 'No Box Specifications found.')))
        : RefreshIndicator(onRefresh: _load, child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            itemCount: _specifications.length, separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final specification = _specifications[index];
              return Card(child: ListTile(
                title: Text('${specification.specificationCode} · ${specification.name}'),
                subtitle: Text('${tr(context, 'Version')}: ${specification.latestVersionNumber ?? '—'}\n${jsonEncode(specification.attributes)}'),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'history') _showHistory(specification);
                    if (value == 'version') _showSpecificationEditor(specification: specification);
                    if (value == 'mapping') _configureProductionMapping(specification);
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    PopupMenuItem(value: 'history', child: Text(tr(context, 'History'))),
                    if (widget.canWrite && specification.active)
                      PopupMenuItem(value: 'version', child: Text(tr(context, 'Add version'))),
                    if (widget.canWrite && specification.active)
                      PopupMenuItem(value: 'mapping', child: Text(tr(context, 'Configure Finished Good and BOM'))),
                  ],
                ),
              ));
            },
          ))),
    ]),
  );
}


class _SalesDeliveryConfirmationDialog extends StatefulWidget {
  const _SalesDeliveryConfirmationDialog({
    required this.api,
    required this.order,
    required this.request,
    required this.initialQuantity,
  });

  final ErpApiClient api;
  final SalesOrder order;
  final SalesDispatchRequestView request;
  final String initialQuantity;

  @override
  State<_SalesDeliveryConfirmationDialog> createState() =>
      _SalesDeliveryConfirmationDialogState();
}

class _SalesDeliveryConfirmationDialogState
    extends State<_SalesDeliveryConfirmationDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _quantity =
      TextEditingController(text: widget.initialQuantity);
  final _confirmer = TextEditingController();
  final _evidence = TextEditingController();
  final _findings = TextEditingController();
  String _outcome = 'DELIVERED';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _quantity.dispose();
    _confirmer.dispose();
    _evidence.dispose();
    _findings.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    var closed = false;
    try {
      final value = await widget.api.confirmSalesDelivery(
        salesOrderId: widget.order.id,
        requestId: widget.request.id,
        outcome: _outcome,
        deliveredQuantity: _quantity.text,
        customerConfirmer: _confirmer.text,
        evidenceReference: _evidence.text,
        customerFindings: _findings.text,
      );
      if (mounted) {
        Navigator.of(context).pop(value);
        closed = true;
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (!closed && mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'Record customer delivery')),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${widget.order.salesOrderNumber} · '
                '${widget.request.dispatchReference ?? widget.request.requestReference}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _outcome,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr(context, 'Customer delivery outcome')),
              items: <String>[
                'DELIVERED', 'PARTIAL_DELIVERY', 'DISCREPANCY_REPORTED', 'FAILED', 'REFUSED',
              ].map((value) => DropdownMenuItem<String>(
                value: value, child: Text(tr(context, value)),
              )).toList(growable: false),
              onChanged: _saving ? null : (value) {
                if (value != null) setState(() => _outcome = value);
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(context, 'Customer-confirmed delivered quantity')),
              validator: (value) {
                final parsed = num.tryParse(value ?? '');
                return parsed == null || parsed < 0
                    ? tr(context, 'Enter a valid non-negative quantity.') : null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _confirmer,
              decoration: InputDecoration(labelText: tr(context, 'Customer confirmer')),
              validator: (value) => value == null || value.trim().isEmpty
                  ? tr(context, 'Enter the customer confirmer.') : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _evidence,
              decoration: InputDecoration(labelText: tr(context, 'Customer delivery evidence reference')),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _findings,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: tr(context, 'Customer-side findings'),
                helperText: _outcome == 'DELIVERED' ? null
                    : tr(context, 'Required for discrepancies, failed, refused or returned deliveries.'),
              ),
              validator: (value) {
                final hasFindings = value != null && value.trim().isNotEmpty;
                if (_outcome == 'DELIVERED' && hasFindings) {
                  return tr(context, 'Clear customer findings or choose a discrepancy outcome.');
                }
                if (_outcome != 'DELIVERED' && !hasFindings) {
                  return tr(context, 'Enter the customer-side findings.');
                }
                return null;
              },
            ),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ]),
        ),
      ),
    ),
    actions: <Widget>[
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: Text(tr(context, 'Cancel')),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(tr(context, 'Save customer confirmation')),
      ),
    ],
  );
}
