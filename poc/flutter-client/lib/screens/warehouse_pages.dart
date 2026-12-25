import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../api/warehouse_models.dart';
import '../app_localization.dart';

class WarehouseHomePage extends StatelessWidget {
  const WarehouseHomePage({required this.api, required this.canWrite, super.key});
  final ErpApiClient api;
  final bool canWrite;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 7,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Warehouse Management')),
        actions: const <Widget>[LanguageMenuButton()],
        bottom: TabBar(tabs: <Widget>[
          Tab(text: tr(context, 'Stock')),
          Tab(text: tr(context, 'Inwards')),
          Tab(text: tr(context, 'Material issues')),
          Tab(text: tr(context, 'Stocktakes')),
          Tab(text: tr(context, 'Finished boxes')),
          Tab(text: tr(context, 'Dispatch allocations')),
          Tab(text: tr(context, 'Customer returns')),
          Tab(text: tr(context, 'Customer returns')),
        ]),
      ),
      body: TabBarView(children: <Widget>[
        _WarehouseStockTab(api: api, canWrite: canWrite),
        _WarehouseInwardsTab(api: api, canWrite: canWrite),
        _WarehouseMaterialIssuesTab(api: api, canWrite: canWrite),
        _WarehouseStocktakeTab(api: api, canWrite: canWrite),
        _FinishedBoxBatchesTab(api: api, canWrite: canWrite),
        _WarehouseDispatchAllocationsTab(api: api, canWrite: canWrite),
        _WarehouseCustomerReturnsTab(api: api, canWrite: canWrite),
        _WarehouseCustomerReturnsTab(api: api, canWrite: canWrite),
      ]),
    ),
  );
}

class _WarehouseInwardsTab extends StatefulWidget {
  const _WarehouseInwardsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_WarehouseInwardsTab> createState() => _WarehouseInwardsTabState();
}

class _WarehouseInwardsTabState extends State<_WarehouseInwardsTab> {
  List<WarehouseInwardView> _rows = <WarehouseInwardView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await widget.api.listWarehouseInwards();
      if (mounted) setState(() => _rows = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  Future<void> _manageReels(WarehouseInwardView inward) async {
    try {
      final existing = await widget.api.listWarehouseInwardReels(inward.id);
      if (existing.isNotEmpty) {
        if (!mounted) return;
        await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
          title: Text(tr(context, 'Registered reels')),
          content: SizedBox(width: 420, child: ListView(
            shrinkWrap: true,
            children: existing.map((reel) => ListTile(
              dense: true,
              title: Text(reel.reelLabel),
              subtitle: Text('${reel.initialQuantity} ${reel.baseUnitCode} · ${reel.itemCode}'),
            )).toList(),
          )),
          actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close')))],
        ));
        return;
      }
      if (!widget.canWrite || inward.status != 'AWAITING_QUALITY') {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'No reels are registered for this inward.'))));
        return;
      }
      final rows = <_ReelInputControllers>[_ReelInputControllers()];
      final formKey = GlobalKey<FormState>();
      final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
        StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Register physical reels')),
          content: SizedBox(width: 460, height: 340, child: Form(key: formKey, child: Column(
            children: <Widget>[
              Text('${tr(context, 'Total checked')}: ${inward.checkedQuantity} ${inward.checkedUnitCode}'),
              Expanded(child: ListView(children: rows.asMap().entries.map((entry) => Row(
                children: <Widget>[
                  Expanded(flex: 3, child: TextFormField(controller: entry.value.label,
                    decoration: InputDecoration(labelText: tr(context, 'Reel label')),
                    validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a reel label.') : null)),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: TextFormField(controller: entry.value.quantity,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: tr(context, 'Quantity')),
                    validator: (value) => double.tryParse(value ?? '') == null || double.parse(value!) <= 0
                      ? tr(context, 'Enter a positive quantity.') : null)),
                  IconButton(onPressed: rows.length > 1 ? () {
                    setDialogState(() => rows.removeAt(entry.key).dispose());
                  } : null, icon: const Icon(Icons.remove_circle_outline)),
                ],
              )).toList())),
              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: rows.length >= 200 ? null : () => setDialogState(() => rows.add(_ReelInputControllers())),
                icon: const Icon(Icons.add), label: Text(tr(context, 'Add reel row')))),
            ],
          ))),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
            FilledButton(onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final total = rows.fold<double>(0, (sum, row) => sum + double.parse(row.quantity.text.trim()));
              final expected = double.parse(inward.checkedQuantity);
              if ((total - expected).abs() > 0.000001) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr(context, 'Reel quantities must equal the checked inward quantity.'))));
                return;
              }
              try {
                await widget.api.registerWarehouseInwardReels(inwardId: inward.id,
                  reels: rows.map((row) => WarehouseReelInput(reelLabel: row.label.text, quantity: row.quantity.text)).toList());
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
              }
            }, child: Text(tr(context, 'Register reels'))),
          ],
        )));
      for (final row in rows) { row.dispose(); }
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'Reels registered.'))));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: <Widget>[
      Row(children: <Widget>[
        Expanded(child: Text(tr(context, 'Physical inward checks'), style: Theme.of(context).textTheme.titleMedium)),
        IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      Text(tr(context, 'A receipt stays unavailable until its Quality decision is integrated and recorded.')),
      const SizedBox(height: 12),
      Expanded(child: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
          ? _WarehouseError(message: _error!, onRetry: _load)
          : _rows.isEmpty
            ? Center(child: Text(tr(context, 'No physical inward checks have been recorded.')))
            : ListView.separated(
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final row = _rows[index];
                  return ListTile(
                    title: Text('${row.itemCode} · ${row.itemName}'),
                    subtitle: Text('${tr(context, 'Receipt')}: ${row.goodsReceiptId}\n'
                      '${tr(context, 'Checked')}: ${row.checkedQuantity} ${row.checkedUnitCode} · '
                      '${tr(context, 'Location')}: ${row.locationCode}'
                      '${row.discrepancyNote == null ? '' : '\n${row.discrepancyNote}'}'),
                    trailing: Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: <Widget>[
                      Chip(label: Text(tr(context, row.status))),
                      TextButton.icon(
                        onPressed: ((widget.canWrite && row.status == 'AWAITING_QUALITY') || row.status == 'ACCEPTED') ? () => _manageReels(row) : null,
                        icon: const Icon(Icons.inventory_2_outlined), label: Text(tr(context, 'Reels')),
                      ),
                    ]),
                  );
                },
              )),
    ]),
  );
}

class _WarehouseStockTab extends StatefulWidget {
  const _WarehouseStockTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_WarehouseStockTab> createState() => _WarehouseStockTabState();
}

class _WarehouseStockTabState extends State<_WarehouseStockTab> {
  List<ItemMaster> _items = <ItemMaster>[];
  List<StorageLocation> _locations = <StorageLocation>[];
  String? _itemId;
  String? _locationId;
  WarehouseStockBalance? _balance;
  List<WarehouseMovementView> _movements = <WarehouseMovementView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _loadMasters(); }

  Future<void> _loadMasters() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(), widget.api.listLocations(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = (results[0] as List<ItemMaster>).where((item) => item.active).toList();
        _locations = (results[1] as List<StorageLocation>).where((location) => location.active).toList();
        _itemId ??= _items.isEmpty ? null : _items.first.id;
        _locationId ??= _locations.isEmpty ? null : _locations.first.id;
      });
      await _loadBalance();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadBalance() async {
    if (_itemId == null || _locationId == null) {
      if (mounted) setState(() { _balance = null; _movements = <WarehouseMovementView>[]; });
      return;
    }
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.getWarehouseStock(itemId: _itemId!, locationId: _locationId!),
        widget.api.listWarehouseMovements(_itemId!),
      ]);
      if (mounted) setState(() {
        _balance = results[0] as WarehouseStockBalance;
        _movements = results[1] as List<WarehouseMovementView>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _transfer() async {
    if (_itemId == null || _locationId == null || _balance == null) return;
    final destinations = _locations.where((location) => location.id != _locationId).toList();
    if (destinations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'Add another active location first.'))));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final quantity = TextEditingController();
    final reason = TextEditingController();
    String destinationId = destinations.first.id;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Transfer stock')),
        content: SizedBox(width: 420, child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          DropdownButtonFormField<String>(
            value: destinationId,
            decoration: InputDecoration(labelText: tr(context, 'Destination location')),
            items: destinations.map((location) => DropdownMenuItem(value: location.id, child: Text('${location.code} · ${location.name}'))).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => destinationId = value); },
          ),
          TextFormField(controller: quantity, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '${tr(context, 'Quantity')} (${_balance!.baseUnitCode})'),
            validator: (value) {
              final parsed = double.tryParse(value ?? '');
              return parsed == null || parsed <= 0 || parsed > double.parse(_balance!.available)
                ? tr(context, 'Enter a quantity within available stock.') : null;
            }),
          TextFormField(controller: reason, decoration: InputDecoration(labelText: tr(context, 'Reason')),
            validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a reason.') : null),
        ]))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              await widget.api.transferWarehouseStock(itemId: _itemId!, sourceLocationId: _locationId!,
                destinationLocationId: destinationId, quantity: quantity.text.trim(),
                idempotencyKey: 'ui-transfer-${DateTime.now().microsecondsSinceEpoch}', reason: reason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Transfer'))),
        ],
      )),
    );
    quantity.dispose(); reason.dispose();
    if (result == true) { await _loadBalance(); }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
      ? _WarehouseError(message: _error!, onRetry: _loadMasters)
      : _items.isEmpty || _locations.isEmpty
        ? Center(child: Text(tr(context, 'Add active items and storage locations in Master Data first.')))
        : ListView(children: <Widget>[
            DropdownButtonFormField<String>(
              value: _itemId, decoration: InputDecoration(labelText: tr(context, 'Item')),
              items: _items.map((item) => DropdownMenuItem(value: item.id, child: Text('${item.code} · ${item.name}'))).toList(),
              onChanged: (value) { setState(() => _itemId = value); _loadBalance(); },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _locationId, decoration: InputDecoration(labelText: tr(context, 'Location')),
              items: _locations.map((location) => DropdownMenuItem(value: location.id, child: Text('${location.code} · ${location.name}'))).toList(),
              onChanged: (value) { setState(() => _locationId = value); _loadBalance(); },
            ),
            const SizedBox(height: 16),
            if (_balance != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Text('${_balance!.itemCode} · ${_balance!.locationCode}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _BalanceValue(label: tr(context, 'On hand'), value: '${_balance!.onHand} ${_balance!.baseUnitCode}'),
              _BalanceValue(label: tr(context, 'Reserved'), value: '${_balance!.reserved} ${_balance!.baseUnitCode}'),
              _BalanceValue(label: tr(context, 'Available'), value: '${_balance!.available} ${_balance!.baseUnitCode}'),
              if (widget.canWrite) Align(alignment: Alignment.centerRight,
                child: FilledButton.icon(onPressed: _transfer, icon: const Icon(Icons.swap_horiz), label: Text(tr(context, 'Transfer stock')))),
            ]))),
            const SizedBox(height: 12),
            Text(tr(context, 'Movement history'), style: Theme.of(context).textTheme.titleMedium),
            if (_movements.isEmpty) Text(tr(context, 'No stock movements have been posted.')),
            ..._movements.map((movement) => ListTile(
              dense: true,
              title: Text('${movement.movementType} · ${movement.quantity}'),
              subtitle: Text('${movement.reason ?? movement.sourceSystem}'),
            )),
          ]),
  );
}

class _WarehouseStocktakeTab extends StatefulWidget {
  const _WarehouseStocktakeTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_WarehouseStocktakeTab> createState() => _WarehouseStocktakeTabState();
}

class _WarehouseStocktakeTabState extends State<_WarehouseStocktakeTab> {
  List<ItemMaster> _items = <ItemMaster>[];
  List<StorageLocation> _locations = <StorageLocation>[];
  String? _itemId, _locationId;
  WarehouseStocktakeView? _stocktake;
  List<WarehouseStocktakeView> _stocktakes = <WarehouseStocktakeView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _loadMasters(); }

  Future<void> _loadMasters() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(), widget.api.listLocations(), widget.api.listWarehouseStocktakes(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = (values[0] as List<ItemMaster>).where((value) => value.active).toList();
        _locations = (values[1] as List<StorageLocation>).where((value) => value.active).toList();
        _itemId ??= _items.isEmpty ? null : _items.first.id;
        _locationId ??= _locations.isEmpty ? null : _locations.first.id;
        _stocktakes = values[2] as List<WarehouseStocktakeView>;
        if (_stocktake != null) {
          final matches = _stocktakes.where((value) => value.id == _stocktake!.id).toList();
          if (matches.isNotEmpty) _stocktake = matches.first;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    try {
      final value = await widget.api.createWarehouseStocktake();
      if (mounted) setState(() {
        _stocktake = value;
        _stocktakes = <WarehouseStocktakeView>[value, ..._stocktakes];
      });
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
  }

  Future<void> _addLine() async {
    if (_stocktake == null || _itemId == null || _locationId == null) return;
    final quantity = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Record physical count')),
      content: Form(key: formKey, child: TextFormField(controller: quantity,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: tr(context, 'Physical quantity (base unit)')),
        validator: (value) => double.tryParse(value ?? '') == null || double.parse(value!) < 0
          ? tr(context, 'Enter zero or a positive quantity.') : null)),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          try {
            final updated = await widget.api.addWarehouseStocktakeLine(stocktakeId: _stocktake!.id,
              itemId: _itemId!, locationId: _locationId!, physicalQuantity: quantity.text.trim());
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            if (mounted) setState(() {
              _stocktake = updated;
              _stocktakes = _stocktakes.map((value) => value.id == updated.id ? updated : value).toList();
            });
          } catch (error) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
        }, child: Text(tr(context, 'Add count'))),
      ],
    ));
    quantity.dispose();
    if (result == true && mounted) setState(() {});
  }

  Future<void> _submit() async {
    if (_stocktake == null) return;
    try {
      final updated = await widget.api.submitWarehouseStocktake(_stocktake!.id);
      if (mounted) setState(() {
        _stocktake = updated;
        _stocktakes = _stocktakes.map((value) => value.id == updated.id ? updated : value).toList();
      });
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
  }

  Future<void> _review(bool approve) async {
    if (_stocktake == null) return;
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, approve ? 'Approve stocktake' : 'Reject stocktake')),
      content: Form(key: formKey, child: TextFormField(controller: reason, maxLines: 3,
        decoration: InputDecoration(labelText: tr(context, 'Reason')),
        validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a reason.') : null)),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          try {
            final updated = await widget.api.reviewWarehouseStocktake(
              stocktakeId: _stocktake!.id, reason: reason.text, approve: approve);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            if (mounted) setState(() {
              _stocktake = updated;
              _stocktakes = _stocktakes.map((value) => value.id == updated.id ? updated : value).toList();
            });
          } catch (error) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
        }, child: Text(tr(context, approve ? 'Approve' : 'Reject'))),
      ],
    ));
    reason.dispose();
    if (result == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
      ? _WarehouseError(message: _error!, onRetry: _loadMasters)
      : ListView(children: <Widget>[
          Row(children: <Widget>[
            Expanded(child: Text(tr(context, 'Stocktake workflow'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: tr(context, 'Refresh'), onPressed: _loadMasters, icon: const Icon(Icons.refresh)),
            if (widget.canWrite) FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add), label: Text(tr(context, 'New stocktake'))),
          ]),
          if (_stocktakes.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _stocktake?.id,
              decoration: InputDecoration(labelText: tr(context, 'Select stocktake')),
              items: _stocktakes.map((value) => DropdownMenuItem(
                value: value.id, child: Text('${value.reference} · ${tr(context, value.status)}'))).toList(),
              onChanged: (value) {
                if (value == null) return;
                final matches = _stocktakes.where((entry) => entry.id == value).toList();
                if (matches.isNotEmpty) setState(() => _stocktake = matches.first);
              },
            ),
          if (_stocktake == null) Padding(padding: const EdgeInsets.only(top: 24),
            child: Text(tr(context, 'Create a stocktake to record physical quantities and submit them for review.')))
          else ...[
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Text(_stocktake!.reference, style: Theme.of(context).textTheme.titleMedium),
              Text('${tr(context, 'Status')}: ${tr(context, _stocktake!.status)}'),
              const SizedBox(height: 12),
              if (_stocktake!.status == 'DRAFT' && widget.canWrite && _items.isNotEmpty && _locations.isNotEmpty) ...[
                DropdownButtonFormField<String>(value: _itemId, decoration: InputDecoration(labelText: tr(context, 'Item')),
                  items: _items.map((v) => DropdownMenuItem(value: v.id, child: Text('${v.code} · ${v.name}'))).toList(),
                  onChanged: (v) => setState(() => _itemId = v)),
                DropdownButtonFormField<String>(value: _locationId, decoration: InputDecoration(labelText: tr(context, 'Location')),
                  items: _locations.map((v) => DropdownMenuItem(value: v.id, child: Text('${v.code} · ${v.name}'))).toList(),
                  onChanged: (v) => setState(() => _locationId = v)),
                const SizedBox(height: 8),
                OutlinedButton.icon(onPressed: _addLine, icon: const Icon(Icons.playlist_add), label: Text(tr(context, 'Add count line'))),
              ],
              ..._stocktake!.lines.map((line) => ListTile(
                dense: true,
                title: Text('${line.itemCode} · ${line.locationCode}'),
                subtitle: Text('${tr(context, 'Book')}: ${line.bookQuantity} · ${tr(context, 'Physical')}: ${line.physicalQuantity} ${line.baseUnitCode}'),
                trailing: Text('${tr(context, 'Variance')}: ${line.variance}'),
              )),
              if (_stocktake!.status == 'DRAFT' && _stocktake!.lines.isNotEmpty && widget.canWrite)
                FilledButton(onPressed: _submit, child: Text(tr(context, 'Submit stocktake'))),
              if (_stocktake!.status == 'SUBMITTED' && widget.canWrite) Wrap(spacing: 8, children: <Widget>[
                FilledButton(onPressed: () => _review(true), child: Text(tr(context, 'Approve'))),
                OutlinedButton(onPressed: () => _review(false), child: Text(tr(context, 'Reject'))),
              ]),
            ]))),
          ],
        ]),
  );
}

class _BalanceValue extends StatelessWidget {
  const _BalanceValue({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: <Widget>[Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))]),
  );
}

class _WarehouseError extends StatelessWidget {
  const _WarehouseError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
    Text(message, textAlign: TextAlign.center),
    const SizedBox(height: 12),
    OutlinedButton(onPressed: onRetry, child: Text(tr(context, 'Retry'))),
  ]));
}


class _FinishedBoxBatchesTab extends StatefulWidget {
  const _FinishedBoxBatchesTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_FinishedBoxBatchesTab> createState() => _FinishedBoxBatchesTabState();
}

class _FinishedBoxBatchesTabState extends State<_FinishedBoxBatchesTab> {
  List<ItemMaster> _items = <ItemMaster>[];
  List<StorageLocation> _locations = <StorageLocation>[];
  List<WarehouseFinishedBoxBatchView> _batches = <WarehouseFinishedBoxBatchView>[];
  final Map<String, WarehouseFinishedBoxBatchView> _batchDetails = <String, WarehouseFinishedBoxBatchView>{};
  final Set<String> _loadingBatchDetails = <String>{};
  WarehouseFinishedBoxView? _scannedBox;
  bool _loading = true;
  String? _error;
  final TextEditingController _scanController = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _scanController.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(), widget.api.listLocations(),
        widget.api.listWarehouseFinishedBoxBatches(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = (values[0] as List<ItemMaster>).where((value) => value.active).toList();
        _locations = (values[1] as List<StorageLocation>).where((value) => value.active).toList();
        _batches = values[2] as List<WarehouseFinishedBoxBatchView>;
        _batchDetails.clear();
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _receiveBatch() async {
    if (_items.isEmpty || _locations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'Add active items and storage locations in Master Data first.'))));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final batch = TextEditingController();
    final job = TextEditingController();
    final count = TextEditingController(text: '1');
    String itemId = _items.first.id;
    String locationId = _locations.first.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Receive finished-box batch')),
        content: SizedBox(width: 460, child: Form(key: formKey, child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            TextFormField(controller: batch, decoration: InputDecoration(labelText: tr(context, 'Batch reference')),
              validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a batch reference.') : null),
            TextFormField(controller: job, decoration: InputDecoration(labelText: tr(context, 'Production Job Card reference')),
              validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a Job Card reference.') : null),
            DropdownButtonFormField<String>(
              value: itemId, decoration: InputDecoration(labelText: tr(context, 'Finished-box item')),
              items: _items.map((value) => DropdownMenuItem(value: value.id, child: Text('${value.code} · ${value.name}'))).toList(),
              onChanged: (value) { if (value != null) setDialogState(() => itemId = value); },
            ),
            DropdownButtonFormField<String>(
              value: locationId, decoration: InputDecoration(labelText: tr(context, 'Storage location')),
              items: _locations.map((value) => DropdownMenuItem(value: value.id, child: Text('${value.code} · ${value.name}'))).toList(),
              onChanged: (value) { if (value != null) setDialogState(() => locationId = value); },
            ),
            TextFormField(controller: count, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr(context, 'Number of boxes')),
              validator: (value) {
                final parsed = int.tryParse(value ?? '');
                return parsed == null || parsed < 1 || parsed > 5000
                  ? tr(context, 'Enter a whole number from 1 to 5000.') : null;
              }),
          ]),
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              await widget.api.receiveWarehouseFinishedBoxBatch(
                batchReference: batch.text, productionJobCardReference: job.text,
                itemId: itemId, locationId: locationId, boxCount: int.parse(count.text));
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Receive batch'))),
        ],
      )),
    );
    batch.dispose(); job.dispose(); count.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _loadBatchDetails(String batchId) async {
    if (_batchDetails.containsKey(batchId) || _loadingBatchDetails.contains(batchId)) return;
    setState(() => _loadingBatchDetails.add(batchId));
    try {
      final details = await widget.api.getWarehouseFinishedBoxBatch(batchId);
      if (mounted) setState(() => _batchDetails[batchId] = details);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _loadingBatchDetails.remove(batchId));
    }
  }

  Future<void> _scanBox() async {
    final code = _scanController.text.trim();
    if (code.isEmpty) return;
    try {
      final result = await widget.api.scanWarehouseFinishedBox(code);
      if (mounted) setState(() => _scannedBox = result);
    } catch (error) {
      if (mounted) {
        setState(() => _scannedBox = null);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: _loading ? const Center(child: CircularProgressIndicator())
      : _error != null ? _WarehouseError(message: _error!, onRetry: _load)
      : ListView(children: <Widget>[
          Row(children: <Widget>[
            Expanded(child: Text(tr(context, 'Finished-box batches'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
            if (widget.canWrite) FilledButton.icon(
              onPressed: _receiveBatch, icon: const Icon(Icons.add), label: Text(tr(context, 'Receive batch'))),
          ]),
          Text(tr(context, 'Boxes remain unavailable until Quality records approval.')),
          const SizedBox(height: 12),
          TextField(controller: _scanController, decoration: InputDecoration(
            labelText: tr(context, 'Scan or enter box QR code'),
            suffixIcon: IconButton(onPressed: _scanBox, icon: const Icon(Icons.search))),
            onSubmitted: (_) => _scanBox()),
          if (_scannedBox != null) Card(child: ListTile(
            title: SelectableText(_scannedBox!.boxCode),
            subtitle: Text('${tr(context, 'Status')}: ${tr(context, _scannedBox!.status)}'),
            trailing: Chip(label: Text(tr(context, _scannedBox!.status))),
          )),
          const SizedBox(height: 12),
          if (_batches.isEmpty) Center(child: Text(tr(context, 'No finished-box batches have been received.'))),
          ..._batches.map((batch) => Card(child: ExpansionTile(
            title: Text('${batch.batchReference} · ${batch.itemCode}'),
            subtitle: Text('${tr(context, 'Job Card')}: ${batch.productionJobCardReference} · '
              '${tr(context, 'Location')}: ${batch.locationCode}\n'
              '${tr(context, 'Boxes')}: ${batch.boxCount} · '
              '${tr(context, 'Available')}: ${batch.availableCount} · '
              '${tr(context, 'Pending Quality')}: ${batch.pendingQualityCount} · '
              '${tr(context, 'Held')}: ${batch.heldCount} · '
              '${tr(context, 'Rejected')}: ${batch.rejectedCount}'),
            trailing: Chip(label: Text(tr(context, batch.status))),
            onExpansionChanged: (expanded) {
              if (expanded) _loadBatchDetails(batch.id);
            },
            children: _loadingBatchDetails.contains(batch.id)
              ? const <Widget>[Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                )]
              : (_batchDetails[batch.id]?.boxes ?? const <WarehouseFinishedBoxView>[])
                  .map((box) => ListTile(
                    dense: true,
                    leading: SizedBox(
                      width: 64, height: 64,
                      child: QrImageView(data: box.boxCode, size: 64),
                    ),
                    title: SelectableText(box.boxCode),
                    subtitle: Text(tr(context, box.status)),
                  )).toList(),
          ))),
        ]),
  );
}

class _WarehouseMaterialIssuesTab extends StatefulWidget {
  const _WarehouseMaterialIssuesTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_WarehouseMaterialIssuesTab> createState() => _WarehouseMaterialIssuesTabState();
}

class _WarehouseMaterialIssuesTabState extends State<_WarehouseMaterialIssuesTab> {
  List<WarehouseIssueableJobCardView> _jobs = <WarehouseIssueableJobCardView>[];
  List<StorageLocation> _locations = <StorageLocation>[];
  List<WarehouseReelBalanceView> _reels = <WarehouseReelBalanceView>[];
  List<WarehouseMovementView> _issues = <WarehouseMovementView>[];
  String? _jobCardId, _locationId, _error;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listWarehouseIssueableJobCards(), widget.api.listLocations(),
      ]);
      if (!mounted) return;
      setState(() {
        _jobs = values[0] as List<WarehouseIssueableJobCardView>;
        _locations = (values[1] as List<StorageLocation>).where((value) => value.active).toList();
        if (!_jobs.any((value) => value.id == _jobCardId)) _jobCardId = _jobs.isEmpty ? null : _jobs.first.id;
        if (!_locations.any((value) => value.id == _locationId)) _locationId = _locations.isEmpty ? null : _locations.first.id;
      });
      await Future.wait(<Future<void>>[_loadIssues(), _loadReels()]);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadIssues() async {
    if (_jobCardId == null) { if (mounted) setState(() => _issues = <WarehouseMovementView>[]); return; }
    try {
      final values = await widget.api.listWarehouseMaterialIssues(_jobCardId!);
      if (mounted) setState(() => _issues = values);
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
  }

  Future<void> _loadReels() async {
    if (_locationId == null) { if (mounted) setState(() => _reels = <WarehouseReelBalanceView>[]); return; }
    try {
      final values = await widget.api.listWarehouseAvailableReels(_locationId!);
      if (mounted) setState(() => _reels = values);
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
  }

  Future<void> _issue() async {
    if (_jobCardId == null || _locationId == null) return;
    await _loadReels();
    if (_reels.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'No Quality-accepted reels are available at this location.'))));
      return;
    }
    String reelId = _reels.first.reelId;
    final quantity = TextEditingController();
    final reason = TextEditingController();
    final overrideReason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Issue material to Job Card')),
        content: SizedBox(width: 440, child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          DropdownButtonFormField<String>(
            value: reelId,
            decoration: InputDecoration(labelText: tr(context, 'Available reel (FIFO order)')),
            items: _reels.map((reel) => DropdownMenuItem(value: reel.reelId,
              child: Text('${reel.reelLabel} · ${reel.itemCode} · ${reel.available} ${reel.baseUnitCode}'))).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => reelId = value); },
          ),
          TextFormField(controller: quantity, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: tr(context, 'Issue quantity')),
            validator: (value) {
              final parsed = double.tryParse(value ?? '');
              final selected = _reels.firstWhere((reel) => reel.reelId == reelId);
              return parsed == null || parsed <= 0 || parsed > double.parse(selected.available)
                ? tr(context, 'Enter a quantity within the reel balance.') : null;
            }),
          TextFormField(controller: reason, decoration: InputDecoration(labelText: tr(context, 'Issue reason')),
            validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a reason.') : null),
          TextFormField(controller: overrideReason, maxLines: 2,
            decoration: InputDecoration(labelText: tr(context, 'FIFO override reason (optional)')),
            validator: (value) {
              final selected = _reels.firstWhere((reel) => reel.reelId == reelId);
              final fifoFirst = _reels.firstWhere((reel) => reel.itemId == selected.itemId);
              return selected.reelId != fifoFirst.reelId && (value == null || value.trim().isEmpty)
                ? tr(context, 'A reason is required to override FIFO.') : null;
            }),
        ]))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              await widget.api.issueWarehouseMaterialToJobCard(
                jobCardId: _jobCardId!, reelId: reelId, locationId: _locationId!,
                quantity: quantity.text.trim(),
                idempotencyKey: 'ui-material-issue-${DateTime.now().microsecondsSinceEpoch}',
                reason: reason.text, fifoOverrideReason: overrideReason.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(context, 'Issue'))),
        ],
      )));
    quantity.dispose(); reason.dispose(); overrideReason.dispose();
    if (saved == true) { await _loadIssues(); await _loadReels(); }
  }

  Future<void> _reverse(WarehouseMovementView movement) async {
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(tr(context, 'Reverse material issue')),
      content: Form(key: formKey, child: TextFormField(controller: reason, maxLines: 3,
        decoration: InputDecoration(labelText: tr(context, 'Reason')),
        validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a reason.') : null)),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
        FilledButton(onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          try {
            await widget.api.reverseWarehouseMaterialIssue(movementId: movement.id, reason: reason.text);
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } catch (error) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
        }, child: Text(tr(context, 'Reverse'))),
      ],
    ));
    reason.dispose();
    if (saved == true) { await _loadIssues(); await _loadReels(); }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: <Widget>[
      Row(children: <Widget>[
        Expanded(child: DropdownButtonFormField<String>(
          value: _jobCardId,
          decoration: InputDecoration(labelText: tr(context, 'Production Job Card')),
          items: _jobs.map((job) => DropdownMenuItem(value: job.id, child: Text('${job.jobCardNumber} · ${tr(context, job.status)}'))).toList(),
          onChanged: (value) { setState(() => _jobCardId = value); _loadIssues(); },
        )),
        IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      const SizedBox(height: 8),
      Row(children: <Widget>[
        Expanded(child: DropdownButtonFormField<String>(
          value: _locationId,
          decoration: InputDecoration(labelText: tr(context, 'Warehouse location')),
          items: _locations.map((location) => DropdownMenuItem(value: location.id, child: Text('${location.code} · ${location.name}'))).toList(),
          onChanged: (value) { setState(() => _locationId = value); _loadReels(); },
        )),
        if (widget.canWrite) const SizedBox(width: 8),
        if (widget.canWrite) FilledButton.icon(
          onPressed: _loading || _jobCardId == null || _locationId == null ? null : _issue,
          icon: const Icon(Icons.output), label: Text(tr(context, 'Issue material'))),
      ]),
      const SizedBox(height: 12),
      if (_error != null) _WarehouseError(message: _error!, onRetry: _load),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
        : _issues.isEmpty ? Center(child: Text(tr(context, 'No material issues are recorded for this Job Card.')))
        : ListView.separated(
          itemCount: _issues.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, index) {
            final movement = _issues[index];
            return ListTile(
              title: Text('${movement.movementType} · ${movement.itemCode} · ${movement.quantity}'),
              subtitle: Text('${tr(context, 'Reel')}: ${movement.reelId ?? '—'} · ${movement.reason ?? ''}'),
              trailing: widget.canWrite && movement.movementType == 'ISSUE'
                ? IconButton(tooltip: tr(context, 'Reverse issue'), icon: const Icon(Icons.undo),
                    onPressed: () => _reverse(movement))
                : Chip(label: Text(tr(context, movement.movementType))),
            );
          },
        )),
    ]),
  );
}

class _ReelInputControllers {
  final TextEditingController label = TextEditingController();
  final TextEditingController quantity = TextEditingController();
  void dispose() { label.dispose(); quantity.dispose(); }
}



class _WarehouseDispatchAllocationsTab extends StatefulWidget {
  const _WarehouseDispatchAllocationsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_WarehouseDispatchAllocationsTab> createState() => _WarehouseDispatchAllocationsTabState();
}

class _WarehouseDispatchAllocationsTabState extends State<_WarehouseDispatchAllocationsTab> {
  List<WarehouseEligibleDispatchShipmentView> _shipments = <WarehouseEligibleDispatchShipmentView>[];
  List<WarehouseFinishedBoxBatchView> _batches = <WarehouseFinishedBoxBatchView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listWarehouseEligibleDispatchShipments(),
        widget.api.listWarehouseFinishedBoxBatches(),
      ]);
      if (!mounted) return;
      setState(() {
        _shipments = values[0] as List<WarehouseEligibleDispatchShipmentView>;
        _batches = values[1] as List<WarehouseFinishedBoxBatchView>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _allocate(WarehouseEligibleDispatchShipmentView shipment) async {
    final quantity = num.tryParse(shipment.plannedShipmentQuantity);
    if (quantity == null || quantity <= 0 || quantity != quantity.roundToDouble()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'Dispatch allocation requires a whole number of finished boxes.'))));
      return;
    }
    final eligibleBatches = _batches.where((batch) =>
      batch.availableCount >= quantity.toInt()).toList(growable: false);
    if (eligibleBatches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(context, 'No Quality-cleared batch has enough available boxes for this shipment.'))));
      return;
    }
    String selectedBatchId = eligibleBatches.first.id;
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(context, 'Allocate finished boxes')),
        content: SizedBox(width: 460, child: Form(key: formKey, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(shipment.dispatchReference + ' · ' + tr(context, 'Planned boxes') + ': ' + shipment.plannedShipmentQuantity),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedBatchId,
              decoration: InputDecoration(labelText: tr(context, 'Quality-cleared finished-box batch')),
              items: eligibleBatches.map((batch) => DropdownMenuItem(
                value: batch.id,
                child: Text(batch.batchReference + ' · ' + batch.itemCode + ' · ' + batch.locationCode + ' · ' + batch.availableCount.toString()),
              )).toList(),
              onChanged: (value) { if (value != null) setDialogState(() => selectedBatchId = value); },
            ),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(
            onPressed: widget.canWrite ? () async {
              if (!formKey.currentState!.validate()) return;
              final batch = eligibleBatches.firstWhere((value) => value.id == selectedBatchId);
              try {
                final allocation = await widget.api.allocateWarehouseFinishedBoxesForDispatch(
                  dispatchShipmentId: shipment.id, batchId: batch.id, itemId: batch.itemId, locationId: batch.locationId);
                final boxes = await widget.api.listWarehouseDispatchAllocationBoxes(shipment.id);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                if (!mounted) return;
                await showDialog<void>(context: context, builder: (context) => AlertDialog(
                  title: Text(tr(context, 'Warehouse allocation recorded')),
                  content: SizedBox(width: 460, height: 360, child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(allocation.allocatedQuantity + ' ' + tr(context, 'boxes') + ' · ' + allocation.status),
                      SelectableText(allocation.allocationReference),
                      const Divider(),
                      Expanded(child: ListView.builder(
                        itemCount: boxes.length,
                        itemBuilder: (context, index) => ListTile(
                          dense: true,
                          leading: SizedBox(width: 52, height: 52,
                            child: QrImageView(data: boxes[index].boxCode, size: 52)),
                          title: SelectableText(boxes[index].boxCode),
                          subtitle: Text(tr(context, boxes[index].status)),
                        ),
                      )),
                    ],
                  )),
                  actions: <Widget>[
                    TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Close'))),
                  ],
                ));
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error.toString())));
              }
            } : null,
            child: Text(tr(context, 'Allocate')),
          ),
        ],
      )));
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: _loading ? const Center(child: CircularProgressIndicator())
      : _error != null ? _WarehouseError(message: _error!, onRetry: _load)
      : ListView(children: <Widget>[
          Row(children: <Widget>[
            Expanded(child: Text(tr(context, 'Dispatch shipments awaiting Warehouse allocation'),
              style: Theme.of(context).textTheme.titleMedium)),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ]),
          Text(tr(context, 'Select the matching Quality-cleared finished-box batch. The system reserves individual QR boxes in FIFO order.')),
          const SizedBox(height: 12),
          if (_shipments.isEmpty) Center(child: Text(tr(context, 'No Dispatch shipments are awaiting allocation.'))),
          ..._shipments.map((shipment) => Card(child: ListTile(
            title: Text(shipment.dispatchReference),
            subtitle: Text(tr(context, 'Sales order') + ': ' + shipment.salesOrderReference + '\n'
              + tr(context, 'Product') + ': ' + shipment.productReference + ' · '
              + tr(context, 'Planned boxes') + ': ' + shipment.plannedShipmentQuantity),
            isThreeLine: true,
            trailing: widget.canWrite ? FilledButton(
              onPressed: () => _allocate(shipment), child: Text(tr(context, 'Allocate'))) : null,
          ))),
        ]),
  );
}



class _WarehouseCustomerReturnsTab extends StatefulWidget {
  const _WarehouseCustomerReturnsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_WarehouseCustomerReturnsTab> createState() => _WarehouseCustomerReturnsTabState();
}

class _WarehouseCustomerReturnsTabState extends State<_WarehouseCustomerReturnsTab> {
  bool loading = true;
  String? error;
  List<WarehouseCustomerReturnQueueItem> rows = const <WarehouseCustomerReturnQueueItem>[];

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final value = await widget.api.listWarehouseCustomerReturns();
      if (mounted) setState(() => rows = value);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> receive(WarehouseCustomerReturnQueueItem value) async {
    final codes = TextEditingController();
    String? failure;
    bool saving = false;
    final saved = await showDialog<bool>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Receive customer-return boxes')),
        content: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          Text('${value.id}\n${value.receivedBoxCount}/${value.requestedQuantity} · ${value.dispatchShipmentId}'),
          const SizedBox(height: 12),
          TextField(controller: codes, minLines: 3, maxLines: 6,
            decoration: InputDecoration(labelText: tr(dialogContext, 'Returned box QR codes'),
              helperText: tr(dialogContext, 'Enter one original Dispatch QR code per line.'))),
          if (failure != null) Text(failure!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
        ])),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            final boxCodes = codes.text.split(RegExp(r'[\n,;]+')).map((v) => v.trim()).where((v) => v.isNotEmpty).toList();
            if (boxCodes.isEmpty) { setDialogState(() => failure = tr(dialogContext, 'Enter at least one returned box QR code.')); return; }
            setDialogState(() { saving = true; failure = null; });
            try {
              await widget.api.receiveWarehouseCustomerReturn(
                returnId: value.id, dispatchShipmentId: value.dispatchShipmentId, boxCodes: boxCodes);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => failure = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Record Warehouse receipt'))),
        ],
      )));
    codes.dispose();
    if (saved == true) await load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Text(error!, textAlign: TextAlign.center), const SizedBox(height: 8),
      OutlinedButton(onPressed: load, child: Text(tr(context, 'Retry'))),
    ]));
    if (rows.isEmpty) return Center(child: Text(tr(context, 'No customer returns reported.')));
    return RefreshIndicator(onRefresh: load, child: ListView.separated(
      padding: const EdgeInsets.all(16), itemCount: rows.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final value = rows[index];
        final complete = value.receivedBoxCount >= num.parse(value.requestedQuantity);
        return ListTile(
          title: Text('${tr(context, 'Customer return')} · ${value.id}'),
          subtitle: Text('${value.receivedBoxCount}/${value.requestedQuantity} · ${tr(context, 'Quality pending')}: ${value.pendingQualityCount} · ${tr(context, 'Quality approved')}: ${value.qualityApprovedCount} · ${tr(context, 'Quality rejected')}: ${value.qualityRejectedCount}\n${value.dispatchShipmentId}'),
          isThreeLine: true,
          trailing: widget.canWrite && !complete
            ? IconButton(tooltip: tr(context, 'Receive returned boxes'),
                onPressed: () => receive(value), icon: const Icon(Icons.assignment_return_outlined))
            : const Icon(Icons.fact_check_outlined),
        );
      },
    ));
  }
}


class _WarehouseCustomerReturnsTab extends StatefulWidget {
  const _WarehouseCustomerReturnsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;
  @override
  State<_WarehouseCustomerReturnsTab> createState() => _WarehouseCustomerReturnsTabState();
}

class _WarehouseCustomerReturnsTabState extends State<_WarehouseCustomerReturnsTab> {
  List<WarehouseCustomerReturnQueueItem> rows = const [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.listWarehouseCustomerReturns();
      if (mounted) setState(() => rows = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> receive(WarehouseCustomerReturnQueueItem item) async {
    final codes = TextEditingController();
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? failure;
    final saved = await showDialog<bool>(context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Receive returned boxes')),
        content: SizedBox(width: 480, child: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text('${item.id} · ${item.receivedBoxCount}/${item.requestedQuantity}'),
            const SizedBox(height: 10),
            TextFormField(controller: codes, minLines: 3, maxLines: 6,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Original dispatched box QR codes'),
                helperText: tr(dialogContext, 'Enter one original QR code per line.')),
              validator: (value) {
                final values = (value ?? '').split(RegExp(r'[\s,;]+')).where((v) => v.trim().isNotEmpty).toList();
                return values.isEmpty ? tr(dialogContext, 'Scan or enter at least one box QR code.')
                  : values.toSet().length != values.length ? tr(dialogContext, 'Duplicate QR codes are not allowed.') : null;
              }),
            if (failure != null) Text(failure!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
          ],
        ))),
        actions: <Widget>[
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            final values = codes.text.split(RegExp(r'[\s,;]+')).map((v) => v.trim()).where((v) => v.isNotEmpty).toList();
            setDialogState(() { saving = true; failure = null; });
            try {
              await widget.api.receiveWarehouseCustomerReturn(
                returnId: item.id, dispatchShipmentId: item.dispatchShipmentId, boxCodes: values);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (e) {
              if (dialogContext.mounted) setDialogState(() => failure = e.toString());
            } finally {
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }
          }, child: saving ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)) : Text(tr(dialogContext, 'Record receipt'))),
        ],
      )),
    );
    codes.dispose();
    if (saved == true) load();
  }

  Future<void> showReceipts(WarehouseCustomerReturnQueueItem item) async {
    try {
      final values = await widget.api.listWarehouseCustomerReturnReceipts(item.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Returned box receipts')),
        content: SizedBox(width: 520, height: 420, child: values.isEmpty
          ? Center(child: Text(tr(dialogContext, 'No returned boxes have been received.')))
          : ListView.separated(itemCount: values.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) {
              final value = values[index];
              return ListTile(
                title: Text(value.originalBoxCode + ' · ' + tr(context, value.receiptStatus)),
                subtitle: Text(value.returnedBoxCode == null
                  ? tr(context, 'Awaiting Quality approval')
                  : '${tr(context, 'Replacement QR')}: ${value.returnedBoxCode}'),
              );
            })),
        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(dialogContext, 'Close')))],
      ));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Text(error!), OutlinedButton(onPressed: load, child: Text(tr(context, 'Retry'))),
    ]));
    if (rows.isEmpty) return Center(child: Text(tr(context, 'No customer returns reported.')));
    return RefreshIndicator(onRefresh: load, child: ListView.separated(
      padding: const EdgeInsets.all(16), itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = rows[index];
        final complete = item.receivedBoxCount >= num.parse(item.requestedQuantity);
        return Card(child: ListTile(
          title: Text(item.returnReference),
          subtitle: Text('${tr(context, 'Received')}: ${item.receivedBoxCount}/${item.requestedQuantity}'
            ' · ${tr(context, 'Quality pending')}: ${item.pendingQualityCount}'
            ' · ${tr(context, 'Quality approved')}: ${item.qualityApprovedCount}'
            ' · ${tr(context, 'Quality rejected')}: ${item.qualityRejectedCount}'),
          trailing: Wrap(mainAxisSize: MainAxisSize.min, children: <Widget>[
            IconButton(tooltip: tr(context, 'View receipts'), onPressed: () => showReceipts(item),
              icon: const Icon(Icons.list_alt)),
            if (widget.canWrite && !complete)
              IconButton(tooltip: tr(context, 'Receive returned boxes'), onPressed: () => receive(item),
                icon: const Icon(Icons.move_to_inbox_outlined)),
          ]),
        ));
      },
    ));
  }
}
