import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../android_camera_qr_scanner.dart';
import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../api/warehouse_models.dart';
import '../app_localization.dart';

class DispatchHomePage extends StatefulWidget {
  const DispatchHomePage({required this.api, required this.canWrite, required this.canReadQuality, this.canApprove = false, super.key});
  final ErpApiClient api;
  final bool canWrite;
  final bool canReadQuality;
  final bool canApprove;

  @override
  State<DispatchHomePage> createState() => _DispatchHomePageState();
}

class _DispatchHomePageState extends State<DispatchHomePage> {
  List<DispatchShipmentView> _shipments = <DispatchShipmentView>[];
  List<SalesDispatchRequestView> _salesRequests = <SalesDispatchRequestView>[];
  List<Map<String, dynamic>> _pdiReports = <Map<String, dynamic>>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final shipments = await widget.api.listDispatchShipments();
      final salesRequests = await widget.api.listDispatchSalesRequests();
      final pdis = widget.canReadQuality ? await widget.api.listQualityPdiReports() : <Map<String, dynamic>>[];
      if (mounted) setState(() {
        _shipments = shipments;
        _salesRequests = salesRequests;
        _pdiReports = pdis;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<DispatchShipmentView> Function() action) async {
    try {
      await action();
      if (mounted) await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _createShipment() async {
    if (_salesRequests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'No Sales Dispatch Requests are waiting for Dispatch.')),
      ));
      return;
    }
    String? selectedRequestId = _salesRequests.first.id;
    final approval = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Create Dispatch shipment from Sales Request')),
        content: SizedBox(width: 500, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            DropdownButtonFormField<String>(
              value: selectedRequestId, isExpanded: true,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Sales Dispatch Request')),
              items: _salesRequests.map((request) => DropdownMenuItem<String>(
                value: request.id,
                child: Text('${request.salesOrderNumber} · ${request.customerName}'),
              )).toList(growable: false),
              onChanged: saving ? null : (value) => setDialogState(() => selectedRequestId = value),
              validator: (value) => value == null ? tr(dialogContext, 'Select a Sales Dispatch Request.') : null,
            ),
            if (selectedRequestId != null) ...<Widget>[
              const SizedBox(height: 8),
              Builder(builder: (context) {
                final request = _salesRequests.firstWhere((item) => item.id == selectedRequestId);
                return Align(alignment: Alignment.centerLeft, child: Text(
                  '${request.requestReference}\n${request.productReference}\n'
                  '${tr(dialogContext, 'Shipment quantity')}: ${request.plannedShipmentQuantity} / '
                  '${request.orderQuantity} ${request.quantityUnitCode}',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ));
              }),
              const SizedBox(height: 12),
              TextFormField(controller: approval, minLines: 2, maxLines: 3,
                decoration: InputDecoration(labelText: tr(dialogContext, 'Admin reason if shipment is partial'),
                  border: const OutlineInputBorder()),
                validator: (value) {
                  final request = _salesRequests.firstWhere((item) => item.id == selectedRequestId);
                  final partial = num.parse(request.plannedShipmentQuantity) < num.parse(request.orderQuantity);
                  return partial && (value == null || value.trim().isEmpty)
                    ? tr(dialogContext, 'An Admin approval reason is required for a partial shipment.') : null;
                }),
            ],
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error))),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate() || selectedRequestId == null) return;
            setDialogState(() { saving = true; error = null; });
            try {
              await widget.api.createDispatchShipmentFromSalesRequest(
                salesDispatchRequestId: selectedRequestId!, approvalReason: approval.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Create shipment'))),
        ],
      )),
    );
    approval.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _changeAllocatedQuantity(DispatchShipmentView shipment) async {
    final quantity = TextEditingController(text: shipment.plannedShipmentQuantity);
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Approve allocated shipment quantity change')),
        content: SizedBox(width: 480, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(tr(dialogContext, 'Current allocation') + ': '
              + shipment.warehouseAllocatedQuantity + ' ' + tr(dialogContext, 'boxes')),
            const SizedBox(height: 12),
            TextFormField(controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(decimal: false),
              decoration: InputDecoration(labelText: tr(dialogContext, 'Revised shipment quantity (whole boxes)')),
              validator: (value) {
                final amount = num.tryParse(value ?? '');
                final order = num.tryParse(shipment.orderQuantity) ?? 0;
                final current = num.tryParse(shipment.plannedShipmentQuantity) ?? 0;
                if (amount == null || amount <= 0 || amount % 1 != 0 || amount > order) {
                  return tr(dialogContext, 'Enter a positive whole-box quantity no greater than the Sales Order.');
                }
                return amount == current ? tr(dialogContext, 'Enter a quantity different from the current shipment plan.') : null;
              }),
            const SizedBox(height: 12),
            TextFormField(controller: reason, minLines: 2, maxLines: 3,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Admin approval reason')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'An Admin approval reason is required.') : null),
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
              await widget.api.approveDispatchAllocatedQuantityChange(
                shipmentId: shipment.id, revisedQuantity: quantity.text, reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => error = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Approve and reallocate'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _assignTransport(DispatchShipmentView shipment) async {
    final transporterRef = TextEditingController();
    final transporterName = TextEditingController();
    final transporterContact = TextEditingController();
    final vehicleRef = TextEditingController();
    final vehicleRegistration = TextEditingController();
    final vehicleType = TextEditingController();
    final driverRef = TextEditingController();
    final driverName = TextEditingController();
    final driverPhone = TextEditingController();
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Assign transporter and vehicle')),
      content: SizedBox(width: 480, child: Form(key: form, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _field(transporterRef, tr(context, 'Transporter reference'), isRequired: true),
          _field(transporterName, tr(context, 'Transporter name'), isRequired: true),
          _field(transporterContact, tr(context, 'Transporter contact')),
          const Divider(),
          _field(vehicleRef, tr(context, 'Vehicle reference'), isRequired: true),
          _field(vehicleRegistration, tr(context, 'Vehicle registration'), isRequired: true),
          _field(vehicleType, tr(context, 'Vehicle type')),
          const Divider(),
          _field(driverRef, tr(context, 'Driver reference'), isRequired: true),
          _field(driverName, tr(context, 'Driver name'), isRequired: true),
          _field(driverPhone, tr(context, 'Driver phone')),
        ],
      )))),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!form.currentState!.validate()) return;
          try {
            await widget.api.assignDispatchTransport(
              shipmentId: shipment.id,
              transporterReference: transporterRef.text,
              transporterSnapshot: <String, String>{
                'name': transporterName.text.trim(),
                if (transporterContact.text.trim().isNotEmpty) 'contact': transporterContact.text.trim(),
              },
              vehicleReference: vehicleRef.text,
              vehicleSnapshot: <String, String>{
                'registrationNumber': vehicleRegistration.text.trim(),
                if (vehicleType.text.trim().isNotEmpty) 'type': vehicleType.text.trim(),
              },
              driverReference: driverRef.text,
              driverSnapshot: <String, String>{
                'name': driverName.text.trim(),
                if (driverPhone.text.trim().isNotEmpty) 'phone': driverPhone.text.trim(),
              },
            );
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) {
            if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
          }
        }, child: Text(tr(context, 'Save assignment'))),
      ],
    ));
    for (final controller in <TextEditingController>[transporterRef, transporterName, transporterContact,
      vehicleRef, vehicleRegistration, vehicleType, driverRef, driverName, driverPhone]) {
      controller.dispose();
    }
    if (saved == true && mounted) await _load();
  }

  Future<void> _recordChallan(DispatchShipmentView shipment) async {
    final challan = TextEditingController(text: shipment.deliveryChallanReference ?? '');
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Record Delivery Challan')),
      content: Form(key: form, child: _field(challan, tr(context, 'Delivery Challan reference'), isRequired: true)),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!form.currentState!.validate()) return;
          try {
            await widget.api.recordDispatchDeliveryChallan(shipment.id, challan.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) {
            if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
          }
        }, child: Text(tr(context, 'Save'))),
      ],
    ));
    challan.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _attachPdi(DispatchShipmentView shipment) async {
    if (!widget.canReadQuality) return;
    if (_pdiReports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'No Quality PDI reports are available.'))));
      return;
    }
    String selected = _pdiReports.first['id'].toString();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Attach Quality PDI')),
        content: SizedBox(width: 460, child: DropdownButtonFormField<String>(
          value: selected,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'Quality PDI report')),
          items: _pdiReports.map((report) {
            final label = (report['truckNumber'] ?? '') .toString() + ' · '
              + (report['dispatchDate'] ?? '').toString() + ' · '
              + (report['customerName'] ?? '').toString();
            return DropdownMenuItem<String>(value: report['id'].toString(), child: Text(label, overflow: TextOverflow.ellipsis));
          }).toList(),
          onChanged: (value) { if (value != null) setDialogState(() => selected = value); },
        )),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            try {
              await widget.api.attachDispatchQualityPdi(shipment.id, selected);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Attach report'))),
        ],
      )));
    if (saved == true && mounted) await _load();
  }

  Future<void> _overrideQuality(DispatchShipmentView shipment) async {
    String inspectionType = shipment.finalBoxQualityResult == 'FAILED' && shipment.finalBoxQualitySeverity == 'MINOR'
      ? 'BOX' : 'VEHICLE';
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Admin quality override')),
        content: SizedBox(width: 420, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              value: inspectionType,
              decoration: InputDecoration(labelText: tr(context, 'Inspection')),
              items: <String>['BOX', 'VEHICLE'].map((value) => DropdownMenuItem(
                value: value, child: Text(tr(context, value)))).toList(),
              onChanged: (value) { if (value != null) setDialogState(() => inspectionType = value); },
            ),
            _field(reason, tr(context, 'Reason for overriding a Minor failure'), isRequired: true, maxLines: 3),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!form.currentState!.validate()) return;
            try {
              await widget.api.overrideDispatchQuality(shipmentId: shipment.id,
                inspectionType: inspectionType, reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Approve override'))),
        ],
      )));
    reason.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _scanBox(DispatchShipmentView shipment) async {
    final boxCode = TextEditingController();
    final form = GlobalKey<FormState>();
    final bool android = Platform.isAndroid;
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Scan finished-box QR')),
      content: SizedBox(width: 460, height: android ? 420 : 160,
        child: android
          ? AndroidCameraQrScanner(onScan: (value) async {
              try {
                await widget.api.scanDispatchBox(shipment.id, value);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(error.toString())));
              }
            })
          : Form(key: form, child: _field(boxCode, tr(context, 'Box QR code'), isRequired: true)),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        if (!android) FilledButton(onPressed: () async {
          if (!form.currentState!.validate()) return;
          try {
            await widget.api.scanDispatchBox(shipment.id, boxCode.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) {
            if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
              SnackBar(content: Text(error.toString())));
          }
        }, child: Text(tr(context, 'Record scan'))),
      ],
    ));
    boxCode.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _showAllocatedBoxes(DispatchShipmentView shipment) async {
    try {
      final boxes = await widget.api.listDispatchAllocatedBoxes(shipment.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(context, 'Warehouse allocated QR boxes')),
        content: SizedBox(width: 460, height: 380, child: boxes.isEmpty
          ? Center(child: Text(tr(context, 'No boxes are allocated to this shipment.')))
          : ListView.builder(itemCount: boxes.length, itemBuilder: (context, index) => ListTile(
              dense: true,
              leading: SizedBox(width: 52, height: 52, child: QrImageView(data: boxes[index].boxCode, size: 52)),
              title: SelectableText(boxes[index].boxCode),
              subtitle: Text(tr(context, boxes[index].status)),
            ))),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close')))],
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }


  Future<void> _updateDeliveryStatus(DispatchShipmentView shipment) async {
    String selected = 'UPDATE_RECORDED';
    final evidence = TextEditingController();
    final notes = TextEditingController();
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Transporter delivery update')),
        content: SizedBox(width: 440, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              value: selected,
              decoration: InputDecoration(labelText: tr(context, 'Delivery status')),
              items: <String>['UPDATE_RECORDED', 'DELIVERY_REPORTED', 'DISCREPANCY_REPORTED']
                .map((value) => DropdownMenuItem(value: value, child: Text(tr(context, value)))).toList(),
              onChanged: (value) { if (value != null) setDialogState(() => selected = value); },
            ),
            _field(evidence, tr(context, 'Evidence reference'),
              isRequired: selected == 'DELIVERY_REPORTED' || selected == 'DISCREPANCY_REPORTED'),
            _field(notes, tr(context, 'Delivery notes'), maxLines: 3),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!form.currentState!.validate()) return;
            try {
              await widget.api.recordDispatchTransporterDeliveryStatus(
                shipmentId: shipment.id, status: selected,
                evidenceReference: evidence.text, notes: notes.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Save update'))),
        ],
      )));
    evidence.dispose(); notes.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _cancel(DispatchShipmentView shipment) async {
    final salesRef = TextEditingController();
    final reason = TextEditingController();
    final inProgress = shipment.status == 'LOADING';
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Cancel Dispatch shipment')),
      content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
        if (!inProgress) _field(salesRef, tr(context, 'Sales cancellation reference'), isRequired: true),
        if (inProgress) _field(reason, tr(context, 'Admin approval reason'), isRequired: true, maxLines: 3),
        if (inProgress) Text(tr(context, 'Cancellation is blocked after any box has been scanned until Warehouse records a return.')),
      ])),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Keep shipment'))),
        FilledButton(onPressed: () async {
          if (!form.currentState!.validate()) return;
          try {
            await widget.api.cancelDispatchShipment(shipmentId: shipment.id,
              salesCancellationReference: salesRef.text, approvalReason: reason.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) {
            if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
          }
        }, child: Text(tr(context, 'Cancel shipment'))),
      ],
    ));
    salesRef.dispose(); reason.dispose();
    if (saved == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Dispatch Management')),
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
              Expanded(child: Text(tr(context, 'Dispatch shipments'), style: Theme.of(context).textTheme.titleMedium)),
              if (widget.canWrite) FilledButton.icon(onPressed: _createShipment,
                icon: const Icon(Icons.add), label: Text(tr(context, 'Create shipment'))),
            ]),
            const SizedBox(height: 8),
            if (_shipments.isEmpty) Center(child: Text(tr(context, 'No Dispatch shipments are recorded.'))),
            ..._shipments.map((shipment) => Card(child: ExpansionTile(
              title: Text(shipment.dispatchReference + ' · ' + tr(context, shipment.status)),
              subtitle: Text(tr(context, 'Sales order') + ': ' + shipment.salesOrderReference + ' · '
                + tr(context, 'Planned') + ': ' + shipment.plannedShipmentQuantity + ' · '
                + tr(context, 'Loaded') + ': ' + shipment.actualLoadedQuantity),
              children: <Widget>[
                ListTile(title: Text(tr(context, 'Warehouse allocation')),
                  subtitle: Text((shipment.warehouseAllocationReference ?? tr(context, 'Not allocated'))
                    + ' · ' + shipment.warehouseAllocatedQuantity)),
                ListTile(title: Text(tr(context, 'Quality clearance')),
                  subtitle: Text(tr(context, 'Box') + ': ' + tr(context, shipment.finalBoxQualityResult)
                    + ' (' + tr(context, shipment.finalBoxQualitySeverity) + ') · '
                    + tr(context, 'Vehicle') + ': ' + tr(context, shipment.vehicleQualityResult)
                    + ' (' + tr(context, shipment.vehicleQualitySeverity) + ')')),
                ListTile(title: Text(tr(context, 'Transport')),
                  subtitle: Text((shipment.transporterReference ?? '—') + ' · '
                    + (shipment.vehicleReference ?? '—') + ' · '
                    + (shipment.driverReference ?? '—') + ' · '
                    + (shipment.deliveryChallanReference ?? tr(context, 'No Delivery Challan')))),
                if (shipment.status == 'DISPATCH_COMPLETED') ListTile(
                  title: Text(tr(context, 'Transporter delivery status')),
                  subtitle: Text(tr(context, shipment.transporterDeliveryStatus))),
                Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, runSpacing: 8, children: <Widget>[
                  if (widget.canWrite && shipment.status == 'ASSIGNED') OutlinedButton(
                    onPressed: () => _assignTransport(shipment), child: Text(tr(context, 'Assign transport'))),
                  if (widget.canApprove && shipment.status == 'ASSIGNED'
                      && shipment.warehouseAllocationReference != null
                      && shipment.salesDispatchRequestReference.isNotEmpty
                      && shipment.finalBoxQualityReference == null
                      && shipment.deliveryChallanReference == null)
                    OutlinedButton(
                      onPressed: () => _changeAllocatedQuantity(shipment),
                      child: Text(tr(context, 'Approve quantity change'))),
                  if (widget.canWrite && shipment.status == 'ASSIGNED') OutlinedButton(
                    onPressed: () => _recordChallan(shipment), child: Text(tr(context, 'Delivery Challan'))),
                  if (widget.canWrite && widget.canReadQuality && shipment.status == 'ASSIGNED') OutlinedButton(
                    onPressed: () => _attachPdi(shipment), child: Text(tr(context, 'Attach PDI'))),
                  if (widget.canWrite && shipment.status == 'ASSIGNED'
                      && (shipment.finalBoxQualityResult == 'FAILED' && shipment.finalBoxQualitySeverity == 'MINOR'
                        || shipment.vehicleQualityResult == 'FAILED' && shipment.vehicleQualitySeverity == 'MINOR'))
                    OutlinedButton(onPressed: () => _overrideQuality(shipment), child: Text(tr(context, 'Minor quality override'))),
                  if (widget.canWrite && shipment.status == 'ASSIGNED') FilledButton(
                    onPressed: () => _run(() => widget.api.markDispatchReadyToLoad(shipment.id)),
                    child: Text(tr(context, 'Ready to load'))),
                  if (widget.canWrite && shipment.status == 'READY_TO_LOAD') FilledButton(
                    onPressed: () => _run(() => widget.api.startDispatchLoading(shipment.id)),
                    child: Text(tr(context, 'Start loading'))),
                  if (widget.canWrite && shipment.status == 'LOADING') OutlinedButton(
                    onPressed: () => _scanBox(shipment), child: Text(tr(context, 'Scan box QR'))),
                  if (widget.canWrite && shipment.status == 'DISPATCH_COMPLETED') OutlinedButton(
                    onPressed: () => _updateDeliveryStatus(shipment), child: Text(tr(context, 'Update delivery status'))),
                  if (shipment.warehouseAllocationReference != null) OutlinedButton(
                    onPressed: () => _showAllocatedBoxes(shipment), child: Text(tr(context, 'Allocated boxes'))),
                  if (widget.canWrite && shipment.status == 'LOADING'
                      && num.tryParse(shipment.actualLoadedQuantity) != null
                      && num.tryParse(shipment.actualLoadedQuantity) == num.tryParse(shipment.plannedShipmentQuantity)) FilledButton(
                    onPressed: () => _run(() => widget.api.completeDispatchFactoryExit(shipment.id)),
                    child: Text(tr(context, 'Factory exit'))),
                  if (widget.canWrite && <String>['ASSIGNED', 'READY_TO_LOAD', 'LOADING'].contains(shipment.status))
                    TextButton(onPressed: () => _cancel(shipment), child: Text(tr(context, 'Cancel shipment'))),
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
