import 'package:flutter/material.dart';
import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class PurchasesHomePage extends StatelessWidget {
  const PurchasesHomePage({required this.api, required this.canWrite, super.key});
  final ErpApiClient api;
  final bool canWrite;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Purchases Management')),
        actions: <Widget>[const LanguageMenuButton()],
        bottom: TabBar(tabs: <Widget>[
          Tab(text: tr(context, 'Suppliers')),
          Tab(text: tr(context, 'Purchase Orders')),
          Tab(text: tr(context, 'Goods Receipts')),
        ]),
      ),
      body: TabBarView(children: <Widget>[
        _SuppliersTab(api: api, canWrite: canWrite),
        _OrdersTab(api: api, canWrite: canWrite),
        _ReceiptsTab(api: api, canWrite: canWrite),
      ]),
    ),
  );
}

class _SuppliersTab extends StatefulWidget {
  const _SuppliersTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_SuppliersTab> createState() => _SuppliersTabState();
}
class _SuppliersTabState extends State<_SuppliersTab> {
  late Future<List<PurchaseSupplier>> _future;
  @override
  void initState() { super.initState(); _future = widget.api.listPurchaseSuppliers(); }
  void _refresh() => setState(() { _future = widget.api.listPurchaseSuppliers(); });
  Future<void> _edit([PurchaseSupplier? supplier]) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => _SupplierDialog(api: widget.api, supplier: supplier));
    if (ok == true) _refresh();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<PurchaseSupplier>>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return _ErrorView(error: snapshot.error, retry: _refresh);
      final rows = snapshot.data ?? const <PurchaseSupplier>[];
      return Scaffold(
        body: rows.isEmpty ? Center(child: Text(tr(context, 'No suppliers found.')))
          : RefreshIndicator(onRefresh: () async => _refresh(), child: ListView(
            padding: const EdgeInsets.all(12),
            children: rows.map((s) => Card(child: ListTile(
              title: Text(s.code + ' · ' + s.name),
              subtitle: Text([s.contactPerson, s.phone, s.email, if (!s.active) tr(context, 'Inactive')]
                .whereType<String>().where((v) => v.isNotEmpty).join(' · ')),
              trailing: widget.canWrite ? const Icon(Icons.edit_outlined) : null,
              onTap: widget.canWrite ? () => _edit(s) : null,
            ))).toList(),
          )),
        floatingActionButton: widget.canWrite ? FloatingActionButton.extended(
          onPressed: () => _edit(), icon: const Icon(Icons.add), label: Text(tr(context, 'Add supplier')),
        ) : null,
      );
    },
  );
}

class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog({required this.api, this.supplier});
  final ErpApiClient api;
  final PurchaseSupplier? supplier;
  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}
class _SupplierDialogState extends State<_SupplierDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController code, name, contact, phone, email, address, notes;
  late bool active;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final s = widget.supplier;
    code = TextEditingController(text: s?.code ?? '');
    name = TextEditingController(text: s?.name ?? '');
    contact = TextEditingController(text: s?.contactPerson ?? '');
    phone = TextEditingController(text: s?.phone ?? '');
    email = TextEditingController(text: s?.email ?? '');
    address = TextEditingController(text: s?.address ?? '');
    notes = TextEditingController(text: s?.notes ?? '');
    active = s?.active ?? true;
  }
  @override
  void dispose() { code.dispose(); name.dispose(); contact.dispose(); phone.dispose(); email.dispose(); address.dispose(); notes.dispose(); super.dispose(); }
  Future<void> save() async {
    if (!_form.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      if (widget.supplier == null) {
        await widget.api.createPurchaseSupplier(code: code.text, name: name.text, contactPerson: contact.text,
          phone: phone.text, email: email.text, address: address.text, notes: notes.text);
      } else {
        await widget.api.updatePurchaseSupplier(id: widget.supplier!.id, code: code.text, name: name.text,
          active: active, contactPerson: contact.text, phone: phone.text, email: email.text,
          address: address.text, notes: notes.text);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Widget input(TextEditingController c, String label, {bool required = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextFormField(controller: c, decoration: InputDecoration(labelText: tr(context, label), border: const OutlineInputBorder()),
      validator: (v) => required && (v == null || v.trim().isEmpty) ? 'Required' : null),
  );
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, widget.supplier == null ? 'Add supplier' : 'Edit supplier')),
    scrollable: true,
    content: SizedBox(width: 440, child: Form(key: _form, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      input(code, 'Supplier code', required: true), input(name, 'Supplier name', required: true),
      input(contact, 'Contact person'), input(phone, 'Phone'), input(email, 'Email'),
      input(address, 'Address'), input(notes, 'Notes'),
      if (widget.supplier != null) CheckboxListTile(value: active, title: Text(tr(context, 'Active supplier')),
        contentPadding: EdgeInsets.zero, onChanged: (v) => setState(() => active = v ?? false)),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ]))),
    actions: <Widget>[
      TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(onPressed: busy ? null : save, child: busy ? const CircularProgressIndicator() : Text(tr(context, 'Save supplier'))),
    ],
  );
}

class _OrdersTab extends StatefulWidget {
  const _OrdersTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}
class _OrdersTabState extends State<_OrdersTab> {
  late Future<List<PurchaseOrder>> future;
  @override
  void initState() { super.initState(); future = widget.api.listPurchaseOrders(); }
  void refresh() => setState(() { future = widget.api.listPurchaseOrders(); });
  Future<void> create() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => _OrderDialog(api: widget.api));
    if (ok == true) refresh();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<PurchaseOrder>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return _ErrorView(error: snapshot.error, retry: refresh);
      final rows = snapshot.data ?? const <PurchaseOrder>[];
      return Scaffold(
        body: rows.isEmpty ? Center(child: Text(tr(context, 'No purchase orders found.')))
          : RefreshIndicator(onRefresh: () async => refresh(), child: ListView(
            padding: const EdgeInsets.all(12),
            children: rows.map((o) => Card(child: ListTile(
              title: Text(o.orderNumber),
              subtitle: Text(o.supplierName + ' · ' + _date(o.orderDate) + ' · ' + o.lines.length.toString() + ' lines'),
              trailing: o.lines.any((l) => l.overReceived) ? const Icon(Icons.warning_amber_rounded) : const Icon(Icons.chevron_right),
              onTap: () => showDialog<void>(context: context, builder: (_) => _OrderDetails(order: o)),
            ))).toList(),
          )),
        floatingActionButton: widget.canWrite ? FloatingActionButton.extended(
          onPressed: create, icon: const Icon(Icons.add), label: Text(tr(context, 'Create purchase order')),
        ) : null,
      );
    },
  );
}

class _OrderDialog extends StatefulWidget {
  const _OrderDialog({required this.api});
  final ErpApiClient api;
  @override
  State<_OrderDialog> createState() => _OrderDialogState();
}
class _OrderDialogState extends State<_OrderDialog> {
  final _form = GlobalKey<FormState>();
  final notes = TextEditingController();
  final List<_LineDraft> lines = <_LineDraft>[_LineDraft()];
  List<PurchaseSupplier> suppliers = <PurchaseSupplier>[];
  List<UnitOfMeasure> units = <UnitOfMeasure>[];
  List<ItemMaster> items = <ItemMaster>[];
  String? supplierId;
  DateTime orderDate = DateTime.now();
  DateTime? expectedDate;
  bool loading = true, busy = false;
  String? error;
  @override
  void initState() { super.initState(); loadOptions(); }
  Future<void> loadOptions() async {
    try {
      final s = await widget.api.listPurchaseSuppliers();
      final u = await widget.api.listUnits();
      final itemMasters = await widget.api.listItems();
      if (!mounted) return;
      setState(() {
        suppliers = s.where((v) => v.active).toList();
        units = u.where((v) => v.active).toList();
        items = itemMasters.where((v) => v.active).toList();
        supplierId = suppliers.isEmpty ? null : suppliers.first.id;
        for (final line in lines) { line.unitId = units.isEmpty ? null : units.first.id; }
        loading = false;
      });
    } catch (e) { if (mounted) setState(() { error = e.toString(); loading = false; }); }
  }
  @override
  void dispose() { notes.dispose(); for (final line in lines) { line.dispose(); } super.dispose(); }
  Future<void> pickDate(bool expected) async {
    final start = expected ? (expectedDate ?? orderDate) : orderDate;
    final picked = await showDatePicker(context: context, initialDate: start,
      firstDate: DateTime(DateTime.now().year - 10), lastDate: DateTime(DateTime.now().year + 10));
    if (picked != null) setState(() { if (expected) { expectedDate = picked; } else { orderDate = picked; } });
  }
  Future<void> save() async {
    if (!_form.currentState!.validate()) return;
    if (supplierId == null || units.isEmpty || lines.any((l) => l.unitId == null)) {
      setState(() => error = tr(context, 'No active suppliers or units are available.')); return;
    }
    if (expectedDate != null && expectedDate!.isBefore(orderDate)) {
      setState(() => error = tr(context, 'Delivery date cannot be before the order date.')); return;
    }
    setState(() { busy = true; error = null; });
    try {
      final data = lines.map((l) => <String, Object?>{
        'category': l.category, 'description': l.description.text.trim(),
        if (l.itemId != null) 'itemId': l.itemId,
        'unitId': l.unitId!, 'orderedQuantity': l.quantity.text.trim(),
      }).toList();
      await widget.api.createPurchaseOrder(supplierId: supplierId!, orderDate: orderDate,
        expectedDeliveryDate: expectedDate, notes: notes.text, lines: data);
      if (mounted) Navigator.pop(context, true);
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Widget lineCard(int index, _LineDraft line) => Card(
    child: Padding(padding: const EdgeInsets.all(8), child: Column(children: <Widget>[
      Row(children: <Widget>[
        Expanded(child: Text(tr(context, 'Line') + ' ' + (index + 1).toString())),
        if (lines.length > 1) IconButton(onPressed: () => setState(() => lines.removeAt(index).dispose()), icon: const Icon(Icons.delete_outline)),
      ]),
      DropdownButtonFormField<String>(
        value: line.category, decoration: InputDecoration(labelText: tr(context, 'Line category')),
        items: <DropdownMenuItem<String>>[
          DropdownMenuItem(value: 'STANDARD_GOODS', child: Text(tr(context, 'Standard goods'))),
          DropdownMenuItem(value: 'PAPER_OR_OTHER_DIRECT_COST', child: Text(tr(context, 'Paper / other direct cost'))),
        ],
        onChanged: (v) => setState(() => line.category = v ?? 'STANDARD_GOODS'),
      ),
      TextFormField(controller: line.description, decoration: InputDecoration(labelText: tr(context, 'Description')),
        validator: (v) => v == null || v.trim().isEmpty ? tr(context, 'Enter a description.') : null),
      DropdownButtonFormField<String>(
        value: line.itemId ?? '',
        decoration: InputDecoration(labelText: tr(context, 'Master item (optional)')),
        items: <DropdownMenuItem<String>>[
          DropdownMenuItem(value: '', child: Text(tr(context, 'No linked item'))),
          ...items.map((item) => DropdownMenuItem(
            value: item.id, child: Text(item.code + ' · ' + item.name))),
        ],
        onChanged: (value) => setState(() {
          line.itemId = value == null || value.isEmpty ? null : value;
          if (line.itemId != null) {
            for (final item in items) {
              if (item.id == line.itemId) { line.unitId = item.baseUnitId; break; }
            }
          }
        }),
      ),
      DropdownButtonFormField<String>(
        value: line.unitId, decoration: InputDecoration(labelText: tr(context, 'Unit')),
        items: units.where((unit) {
          if (line.itemId == null) return true;
          for (final item in items) {
            if (item.id == line.itemId) return unit.id == item.baseUnitId;
          }
          return false;
        }).map((u) => DropdownMenuItem(value: u.id, child: Text(u.code + ' · ' + u.name))).toList(),
        onChanged: line.itemId == null ? (v) => setState(() => line.unitId = v) : null,
        validator: (v) => v == null ? tr(context, 'Select a unit.') : null,
      ),
      TextFormField(controller: line.quantity, decoration: InputDecoration(labelText: tr(context, 'Quantity')),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (v) { final q = num.tryParse(v?.trim() ?? ''); return q == null || q <= 0 ? tr(context, 'Enter a positive quantity.') : null; }),
    ])),
  );
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'New purchase order')), scrollable: true,
    content: SizedBox(width: 560, child: loading ? const Center(child: CircularProgressIndicator())
      : Form(key: _form, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
        if (suppliers.isEmpty || units.isEmpty) Text(tr(context, 'No active suppliers or units are available.'))
        else ...[
          DropdownButtonFormField<String>(
            value: supplierId, decoration: InputDecoration(labelText: tr(context, 'Supplier')),
            items: suppliers.map((s) => DropdownMenuItem(value: s.id, child: Text(s.code + ' · ' + s.name))).toList(),
            onChanged: (v) => setState(() => supplierId = v),
            validator: (v) => v == null ? tr(context, 'Select a supplier.') : null,
          ),
          OutlinedButton(onPressed: () => pickDate(false), child: Text(tr(context, 'Order date') + ': ' + _date(orderDate))),
          OutlinedButton(onPressed: () => pickDate(true), child: Text(tr(context, 'Expected delivery') + ': ' + (expectedDate == null ? '—' : _date(expectedDate!)))),
          for (var i = 0; i < lines.length; i++) lineCard(i, lines[i]),
          TextButton.icon(
            onPressed: () => setState(() => lines.add(_LineDraft(unitId: units.first.id))),
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'Add line')),
          ),
          Text(tr(context, 'Item master and units are shared Master Data.'), style: Theme.of(context).textTheme.bodySmall),
          TextFormField(controller: notes, decoration: InputDecoration(labelText: tr(context, 'Notes')), maxLines: 2),
        ],
        if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]))),
    actions: <Widget>[
      TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(onPressed: loading || busy || suppliers.isEmpty || units.isEmpty ? null : save,
        child: busy ? const CircularProgressIndicator() : Text(tr(context, 'Create order'))),
    ],
  );
}
class _LineDraft {
  _LineDraft({this.unitId});
  String category = 'STANDARD_GOODS';
  String? unitId;
  String? itemId;
  final description = TextEditingController();
  final quantity = TextEditingController();
  void dispose() { description.dispose(); quantity.dispose(); }
}

class _OrderDetails extends StatelessWidget {
  const _OrderDetails({required this.order});
  final PurchaseOrder order;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(order.orderNumber), scrollable: true,
    content: SizedBox(width: 520, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      Text(tr(context, 'Supplier') + ': ' + order.supplierName + ' (' + order.supplierCode + ')'),
      Text(tr(context, 'Order date') + ': ' + _date(order.orderDate)),
      if (order.expectedDeliveryDate != null) Text(tr(context, 'Expected delivery') + ': ' + _date(order.expectedDeliveryDate!)),
      const Divider(),
      for (final l in order.lines) Card(child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Text(l.lineNumber.toString() + '. ' + l.description),
        Text(l.category + ' · ' + l.orderedQuantity + ' ' + l.unitCode),
        if (l.itemCode != null) Text(l.itemCode! + ' · ' + (l.itemName ?? '')),
        Text(tr(context, 'Received') + ': ' + l.receivedQuantity + ' · ' + tr(context, 'Outstanding') + ': ' + l.outstandingQuantity),
        if (l.overReceived) Text(tr(context, 'Over-received'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]))),
      if (order.notes?.isNotEmpty == true) Text(order.notes!),
    ])),
    actions: <Widget>[TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel')))],
  );
}

class _ReceiptsTab extends StatefulWidget {
  const _ReceiptsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_ReceiptsTab> createState() => _ReceiptsTabState();
}
class _ReceiptsTabState extends State<_ReceiptsTab> {
  List<GoodsReceipt> receipts = <GoodsReceipt>[];
  List<PurchaseOrder> orders = <PurchaseOrder>[];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    setState(() { loading = true; error = null; });
    try {
      final r = await widget.api.listGoodsReceipts();
      final o = await widget.api.listPurchaseOrders();
      if (mounted) setState(() { receipts = r; orders = o; });
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<void> create() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => _ReceiptDialog(api: widget.api, orders: orders));
    if (ok == true) refresh();
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return _ErrorView(error: error, retry: refresh);
    return Scaffold(
      body: receipts.isEmpty ? Center(child: Text(tr(context, 'No goods receipts found.')))
        : RefreshIndicator(onRefresh: refresh, child: ListView(
          padding: const EdgeInsets.all(12),
          children: receipts.map((r) => Card(child: ListTile(
            title: Text(r.receiptNumber),
            subtitle: Text(r.purchaseOrderNumber + ' · ' + _date(r.receiptDate) + ' · ' + r.stage),
            onTap: () => showDialog<void>(context: context, builder: (_) => _ReceiptDetails(receipt: r)),
          ))).toList(),
        )),
      floatingActionButton: widget.canWrite && orders.isNotEmpty ? FloatingActionButton.extended(
        onPressed: create, icon: const Icon(Icons.add), label: Text(tr(context, 'Record goods receipt')),
      ) : null,
    );
  }
}

class _ReceiptDialog extends StatefulWidget {
  const _ReceiptDialog({required this.api, required this.orders});
  final ErpApiClient api;
  final List<PurchaseOrder> orders;
  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}
class _ReceiptDialogState extends State<_ReceiptDialog> {
  final _form = GlobalKey<FormState>();
  final document = TextEditingController();
  final notes = TextEditingController();
  final List<_ReceiptLineDraft> lines = <_ReceiptLineDraft>[];
  String? orderId;
  DateTime receiptDate = DateTime.now();
  bool busy = false;
  String? error;

  PurchaseOrder? get order {
    for (final value in widget.orders) { if (value.id == orderId) return value; }
    return null;
  }
  List<PurchaseOrderLine> get orderLines => order?.lines ?? const <PurchaseOrderLine>[];

  @override
  void initState() {
    super.initState();
    orderId = widget.orders.isEmpty ? null : widget.orders.first.id;
    _resetLines();
  }

  void _resetLines() {
    for (final draft in lines) { draft.dispose(); }
    lines.clear();
    if (orderLines.isNotEmpty) {
      lines.add(_ReceiptLineDraft(lineId: orderLines.first.id));
    }
  }

  @override
  void dispose() {
    document.dispose();
    notes.dispose();
    for (final draft in lines) { draft.dispose(); }
    super.dispose();
  }

  Future<void> save() async {
    if (!_form.currentState!.validate()) return;
    final selectedOrder = order;
    if (selectedOrder == null || lines.isEmpty) {
      setState(() => error = tr(context, 'Add at least one received quantity.'));
      return;
    }
    if (receiptDate.isBefore(selectedOrder.orderDate)) {
      setState(() => error = tr(context, 'Receipt date cannot be before the order date.'));
      return;
    }
    final selectedIds = lines.map((line) => line.lineId).whereType<String>().toList();
    if (selectedIds.toSet().length != selectedIds.length) {
      setState(() => error = tr(context, 'A purchase-order line can appear only once in a receipt.'));
      return;
    }
    final data = <Map<String, Object?>>[];
    for (final draft in lines) {
      final quantity = num.tryParse(draft.quantity.text.trim());
      if (draft.lineId == null || quantity == null || quantity <= 0) {
        setState(() => error = tr(context, 'Enter a positive quantity.'));
        return;
      }
      data.add(<String, Object?>{
        'purchaseOrderLineId': draft.lineId!,
        'receivedQuantity': draft.quantity.text.trim(),
      });
    }

    setState(() { busy = true; error = null; });
    try {
      await widget.api.createGoodsReceipt(
        purchaseOrderId: selectedOrder.id,
        receiptDate: receiptDate,
        supplierDocumentNumber: document.text,
        notes: notes.text,
        lines: data,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _receiptLineRow(_ReceiptLineDraft draft, int index) {
    final available = orderLines.where((candidate) =>
      candidate.id == draft.lineId ||
      !lines.any((other) => !identical(other, draft) && other.lineId == candidate.id)
    ).toList(growable: false);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: <Widget>[
          Row(children: <Widget>[
            Expanded(child: Text(tr(context, 'Line') + ' ' + (index + 1).toString())),
            if (lines.length > 1)
              IconButton(
                tooltip: tr(context, 'Remove line'),
                onPressed: busy ? null : () => setState(() { lines.remove(draft); draft.dispose(); }),
                icon: const Icon(Icons.delete_outline),
              ),
          ]),
          DropdownButtonFormField<String>(
            value: draft.lineId,
            decoration: InputDecoration(labelText: tr(context, 'Purchase order line')),
            items: available.map((line) => DropdownMenuItem<String>(
              value: line.id,
              child: Text(line.description + ' · ' + line.outstandingQuantity + ' ' + line.unitCode),
            )).toList(),
            onChanged: busy ? null : (value) => setState(() => draft.lineId = value),
            validator: (value) => value == null ? tr(context, 'Select a purchase order line.') : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: draft.quantity,
            decoration: InputDecoration(labelText: tr(context, 'Received quantity')),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              final q = num.tryParse(value?.trim() ?? '');
              return q == null || q <= 0 ? tr(context, 'Enter a positive quantity.') : null;
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'New goods receipt')),
    scrollable: true,
    content: SizedBox(width: 540, child: Form(
      key: _form,
      child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
        DropdownButtonFormField<String>(
          value: orderId,
          decoration: InputDecoration(labelText: tr(context, 'Purchase order')),
          items: widget.orders.map((o) => DropdownMenuItem<String>(
            value: o.id, child: Text(o.orderNumber + ' · ' + o.supplierName),
          )).toList(),
          onChanged: busy ? null : (value) => setState(() { orderId = value; _resetLines(); }),
          validator: (value) => value == null ? tr(context, 'Select a purchase order.') : null,
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: busy ? null : () async {
            final p = await showDatePicker(
              context: context,
              initialDate: receiptDate,
              firstDate: DateTime(DateTime.now().year - 10),
              lastDate: DateTime(DateTime.now().year + 10),
            );
            if (p != null) setState(() => receiptDate = p);
          },
          child: Text(tr(context, 'Receipt date') + ': ' + _date(receiptDate)),
        ),
        for (var i = 0; i < lines.length; i++) _receiptLineRow(lines[i], i),
        TextButton.icon(
          onPressed: busy || lines.length >= orderLines.length ? null : () {
            final used = lines.map((line) => line.lineId).toSet();
            final available = orderLines.where((line) => !used.contains(line.id)).toList();
            if (available.isNotEmpty) {
              setState(() => lines.add(_ReceiptLineDraft(lineId: available.first.id)));
            }
          },
          icon: const Icon(Icons.add),
          label: Text(tr(context, 'Add line')),
        ),
        TextFormField(
          controller: document,
          decoration: InputDecoration(labelText: tr(context, 'Supplier document number')),
        ),
        Text(tr(context, 'This screen records the delivery only; Warehouse posts stock separately.'),
          style: Theme.of(context).textTheme.bodySmall),
        TextFormField(
          controller: notes,
          decoration: InputDecoration(labelText: tr(context, 'Notes')),
          maxLines: 2,
        ),
        if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]),
    )),
    actions: <Widget>[
      TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(
        onPressed: busy || widget.orders.isEmpty || orderLines.isEmpty ? null : save,
        child: busy ? const CircularProgressIndicator() : Text(tr(context, 'Record receipt')),
      ),
    ],
  );
}

class _ReceiptLineDraft {
  _ReceiptLineDraft({this.lineId});
  String? lineId;
  final TextEditingController quantity = TextEditingController();
  void dispose() => quantity.dispose();
}

class _ReceiptDetails extends StatelessWidget {
  const _ReceiptDetails({required this.receipt});
  final GoodsReceipt receipt;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(receipt.receiptNumber), scrollable: true,
    content: SizedBox(width: 500, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      Text(tr(context, 'Purchase order') + ': ' + receipt.purchaseOrderNumber),
      Text(tr(context, 'Receipt date') + ': ' + _date(receipt.receiptDate)),
      Text(tr(context, 'Supplier document number') + ': ' + (receipt.supplierDocumentNumber ?? '—')),
      Text(tr(context, 'Stage') + ': ' + receipt.stage),
      const Divider(),
      for (final l in receipt.lines) ListTile(
        contentPadding: EdgeInsets.zero, title: Text(l.description),
        subtitle: Text(tr(context, 'Received') + ': ' + l.receivedQuantity + ' ' + l.unitCode + ' · ' + tr(context, 'Outstanding') + ': ' + l.outstandingQuantity),
        trailing: l.overReceived ? const Icon(Icons.warning_amber_rounded) : null,
      ),
      if (receipt.notes?.isNotEmpty == true) Text(receipt.notes!),
    ])),
    actions: <Widget>[TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel')))],
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({this.error, required this.retry});
  final Object? error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Text(error.toString(), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: retry, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
    ]),
  ));
}
String _date(DateTime date) =>
  date.day.toString().padLeft(2, '0') + '/' +
  date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
