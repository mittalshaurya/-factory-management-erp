import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class WarehouseHomePage extends StatefulWidget {
  const WarehouseHomePage({required this.api, required this.canWrite, super.key});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<WarehouseHomePage> createState() => _WarehouseHomePageState();
}

class _WarehouseHomePageState extends State<WarehouseHomePage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<ItemMaster> _items = <ItemMaster>[];
  List<StorageLocation> _locations = <StorageLocation>[];
  List<WarehouseStockBalance> _balances = <WarehouseStockBalance>[];
  List<WarehouseStockMovement> _movements = <WarehouseStockMovement>[];
  String? _itemId;
  String? _locationId;
  String? _pendingStocktakeId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMasters();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadMasters() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(),
        widget.api.listLocations(),
      ]);
      final items = (results[0] as List<ItemMaster>).where((item) => item.active).toList();
      final locations = (results[1] as List<StorageLocation>).where((location) => location.active).toList();
      if (!mounted) return;
      setState(() {
        _items = items;
        _locations = locations;
        _itemId = items.isEmpty ? null : (_itemId ?? items.first.id);
        _locationId = locations.isEmpty ? null : (_locationId ?? locations.first.id);
      });
      await _refresh();
    } catch (error) {
      if (mounted) setState(() { _error = error.toString(); _loading = false; });
    }
  }

  Future<void> _refresh() async {
    if (_itemId == null) {
      if (mounted) setState(() { _balances = <WarehouseStockBalance>[]; _loading = false; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.getWarehouseStock(itemId: _itemId!, locationId: _locationId),
        widget.api.listWarehouseMovements(itemId: _itemId),
      ]);
      if (!mounted) return;
      setState(() {
        _balances = results[0] as List<WarehouseStockBalance>;
        _movements = results[1] as List<WarehouseStockMovement>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  ItemMaster? get _selectedItem {
    for (final item in _items) {
      if (item.id == _itemId) return item;
    }
    return null;
  }

  String _locationName(String? id) {
    for (final location in _locations) {
      if (location.id == id) return '${location.code} · ${location.name}';
    }
    return tr(context, 'Unknown location');
  }

  Future<void> _transfer() async {
    final itemId = _itemId;
    final sourceId = _locationId;
    if (itemId == null || sourceId == null || _locations.length < 2) return;
    String? destinationId = _locations.firstWhere((location) => location.id != sourceId).id;
    final quantity = TextEditingController();
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Transfer stock')),
        content: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          DropdownButtonFormField<String>(
            value: destinationId,
            decoration: InputDecoration(labelText: tr(context, 'Destination location')),
            items: _locations.where((location) => location.id != sourceId)
                .map((location) => DropdownMenuItem(value: location.id, child: Text('${location.code} · ${location.name}'))).toList(),
            onChanged: (value) => setDialogState(() => destinationId = value),
          ),
          TextField(controller: quantity, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: tr(context, 'Quantity in base unit'))),
          TextField(controller: reason, decoration: InputDecoration(labelText: tr(context, 'Reason'))),
        ]),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr(context, 'Transfer'))),
        ],
      )),
    );
    if (confirmed != true) return;
    final amount = double.tryParse(quantity.text.trim());
    if (amount == null || amount <= 0 || destinationId == null || reason.text.trim().isEmpty) {
      _message(tr(context, 'Enter a positive quantity and a reason.'));
      return;
    }
    await _run(() => widget.api.transferWarehouseStock(
      itemId: itemId, sourceLocationId: sourceId, destinationLocationId: destinationId!,
      quantityBase: amount, idempotencyKey: _key('transfer'), reason: reason.text.trim(),
    ));
  }

  Future<void> _adjust() async {
    final itemId = _itemId;
    final locationId = _locationId;
    if (itemId == null || locationId == null) return;
    final delta = TextEditingController();
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Stock adjustment')),
        content: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          TextField(controller: delta, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: InputDecoration(labelText: tr(context, 'Signed quantity (+/-)'))),
          TextField(controller: reason, decoration: InputDecoration(labelText: tr(context, 'Reason'))),
        ]),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr(context, 'Save adjustment'))),
        ],
      ),
    );
    if (confirmed != true) return;
    final amount = double.tryParse(delta.text.trim());
    if (amount == null || amount == 0 || reason.text.trim().isEmpty) {
      _message(tr(context, 'Enter a non-zero quantity and a reason.'));
      return;
    }
    await _run(() => widget.api.adjustWarehouseStock(
      itemId: itemId, locationId: locationId, deltaBase: amount,
      idempotencyKey: _key('adjust'), reason: reason.text.trim(),
    ));
  }

  Future<void> _stocktake() async {
    final itemId = _itemId;
    final locationId = _locationId;
    if (itemId == null || locationId == null) return;
    final physical = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Record physical count')),
        content: TextField(controller: physical, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: tr(context, 'Physical quantity in base unit'))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr(context, 'Create count'))),
        ],
      ),
    );
    if (confirmed != true) return;
    final amount = double.tryParse(physical.text.trim());
    if (amount == null || amount < 0) {
      _message(tr(context, 'Enter a valid non-negative count.'));
      return;
    }
    await _run(() async {
      final stocktake = await widget.api.createWarehouseStocktake(
        stocktakeDate: DateTime.now(), itemId: itemId, locationId: locationId,
        physicalQuantityBase: amount,
      );
      final submitted = await widget.api.submitWarehouseStocktake(stocktake.id);
      if (mounted) {
        setState(() => _pendingStocktakeId = submitted.id);
        _message(tr(context, 'Count submitted. An Admin must review it.'));
      }
    });
  }

  Future<void> _approveStocktake() async {
    final id = _pendingStocktakeId;
    if (id == null) return;
    await _run(() async {
      final reviewed = await widget.api.reviewWarehouseStocktake(
        id: id, approve: true, reviewNote: 'Reviewed in Warehouse POC',
      );
      if (mounted) {
        setState(() => _pendingStocktakeId = null);
        _message('${tr(context, 'Stocktake status')}: ${reviewed.status}');
      }
    });
  }

  Future<void> _run(Future<Object?> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
      await _refresh();
      if (mounted) _message(tr(context, 'Saved successfully.'));
    } catch (error) {
      if (mounted) _message(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _key(String prefix) => 'poc-$prefix-${DateTime.now().microsecondsSinceEpoch}';

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Warehouse Management')),
      actions: <Widget>[
        IconButton(onPressed: _loading || _saving ? null : _refresh,
          tooltip: tr(context, 'Refresh'), icon: const Icon(Icons.refresh)),
        const LanguageMenuButton(),
      ],
      bottom: TabBar(controller: _tabs, tabs: <Widget>[
        Tab(text: tr(context, 'Stock balances')),
        Tab(text: tr(context, 'Movement history')),
      ]),
    ),
    body: _loading && _items.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : Column(children: <Widget>[
            if (_error != null) MaterialBanner(
              content: Text(_error!), actions: <Widget>[
                TextButton(onPressed: _loadMasters, child: Text(tr(context, 'Retry'))),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(children: <Widget>[
                Expanded(child: DropdownButtonFormField<String>(
                  value: _itemId,
                  decoration: InputDecoration(labelText: tr(context, 'Item')),
                  items: _items.map((item) => DropdownMenuItem(value: item.id, child: Text('${item.code} · ${item.name}'))).toList(),
                  onChanged: (value) { setState(() => _itemId = value); _refresh(); },
                )),
                const SizedBox(width: 12),
                Expanded(child: DropdownButtonFormField<String>(
                  value: _locationId,
                  decoration: InputDecoration(labelText: tr(context, 'Location')),
                  items: _locations.map((location) => DropdownMenuItem(value: location.id, child: Text('${location.code} · ${location.name}'))).toList(),
                  onChanged: (value) { setState(() => _locationId = value); _refresh(); },
                )),
              ]),
            ),
            if (widget.canWrite) Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Wrap(spacing: 8, runSpacing: 4, children: <Widget>[
                OutlinedButton.icon(onPressed: _saving ? null : _transfer, icon: const Icon(Icons.swap_horiz), label: Text(tr(context, 'Transfer'))),
                OutlinedButton.icon(onPressed: _saving ? null : _adjust, icon: const Icon(Icons.tune), label: Text(tr(context, 'Adjustment'))),
                OutlinedButton.icon(onPressed: _saving ? null : _stocktake, icon: const Icon(Icons.fact_check_outlined), label: Text(tr(context, 'Stocktake'))),
                if (_pendingStocktakeId != null)
                  FilledButton.tonal(onPressed: _saving ? null : _approveStocktake, child: Text(tr(context, 'Approve stocktake'))),
              ]),
            ),
            if (_saving) const LinearProgressIndicator(),
            Expanded(child: TabBarView(controller: _tabs, children: <Widget>[
              _stockView(),
              _movementView(),
            ])),
          ]),
  );

  Widget _stockView() {
    final item = _selectedItem;
    if (item == null) return Center(child: Text(tr(context, 'Create an item in Master Data first.')));
    final rows = _balances.where((balance) => _locationId == null || balance.locationId == _locationId).toList();
    if (rows.isEmpty) return Center(child: Text(tr(context, 'No posted stock for this item and location.')));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: rows.map((balance) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(_locationName(balance.locationId), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _metric(tr(context, 'On hand'), balance.onHandBase, item.baseUnitCode),
            _metric(tr(context, 'Reserved'), balance.reservedBase, item.baseUnitCode),
            _metric(tr(context, 'Available'), balance.availableBase, item.baseUnitCode),
          ]),
        ),
      )).toList(),
    );
  }

  Widget _movementView() {
    if (_movements.isEmpty) return Center(child: Text(tr(context, 'No movements recorded for this item.')));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _movements.length,
      itemBuilder: (context, index) {
        final movement = _movements[index];
        final item = _selectedItem;
        return Card(child: ListTile(
          leading: const Icon(Icons.swap_horiz),
          title: Text('${movement.movementType} · ${movement.quantityBase.toStringAsFixed(3)} ${item?.baseUnitCode ?? ''}'),
          subtitle: Text('${_locationName(movement.sourceLocationId)} → ${_locationName(movement.destinationLocationId)}\n${movement.reason ?? ''}'),
          isThreeLine: true,
          trailing: Text(movement.occurredAt.toLocal().toString().substring(0, 16)),
        ));
      },
    );
  }

  Widget _metric(String label, double value, String unit) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: <Widget>[
      Expanded(child: Text(label)),
      Text('${value.toStringAsFixed(3)} $unit', style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );
}
