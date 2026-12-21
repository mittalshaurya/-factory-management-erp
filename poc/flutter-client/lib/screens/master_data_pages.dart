import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class MasterDataPage extends StatelessWidget {
  const MasterDataPage({required this.api, required this.canWrite, super.key});

  final ErpApiClient api;
  final bool canWrite;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Master Data & Warehouse Foundation')),
        actions: <Widget>[const LanguageMenuButton()],
        bottom: TabBar(
          tabs: <Widget>[
            Tab(icon: const Icon(Icons.straighten_outlined), text: tr(context, 'Units')),
            Tab(icon: const Icon(Icons.inventory_2_outlined), text: tr(context, 'Items')),
            Tab(icon: const Icon(Icons.warehouse_outlined), text: tr(context, 'Locations')),
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              tr(context, 'Manage units, items, unit conversions and storage locations. No stock quantities or movements are recorded here.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                _UnitsTab(api: api, canWrite: canWrite),
                _ItemsTab(api: api, canWrite: canWrite),
                _LocationsTab(api: api, canWrite: canWrite),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _UnitsTab extends StatefulWidget {
  const _UnitsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_UnitsTab> createState() => _UnitsTabState();
}

class _UnitsTabState extends State<_UnitsTab> {
  List<UnitOfMeasure> _units = <UnitOfMeasure>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await widget.api.listUnits();
      if (!mounted) return;
      values.sort((a, b) => a.code.compareTo(b.code));
      setState(() => _units = values);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Units could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([UnitOfMeasure? unit]) async {
    final code = TextEditingController(text: unit?.code ?? '');
    final name = TextEditingController(text: unit?.name ?? '');
    int decimalPlaces = unit?.decimalPlaces ?? 2;
    bool active = unit?.active ?? true;
    String? error;
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(tr(dialogContext, unit == null ? 'Add unit' : 'Edit unit')),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(controller: code, textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Unit code'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: name, decoration: InputDecoration(labelText: tr(dialogContext, 'Display name'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: decimalPlaces,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Decimal places'), border: const OutlineInputBorder()),
                      items: List<int>.generate(7, (index) => index)
                          .map((value) => DropdownMenuItem<int>(value: value, child: Text(value.toString())))
                          .toList(growable: false),
                      onChanged: (value) => setDialogState(() => decimalPlaces = value ?? decimalPlaces),
                    ),
                    if (unit != null) SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      title: Text(tr(dialogContext, 'Active')),
                      onChanged: (value) => setDialogState(() => active = value),
                    ),
                    if (error != null) Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(dialogContext, 'Cancel'))),
              FilledButton(
                onPressed: () {
                  if (code.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a unit code.'));
                  } else if (name.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a unit name.'));
                  } else {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: Text(tr(dialogContext, 'Save')),
              ),
            ],
          ),
        ),
      );
      if (saved != true) return;
      if (unit == null) {
        await widget.api.createUnit(code: code.text, name: name.text, decimalPlaces: decimalPlaces);
      } else {
        await widget.api.updateUnit(unitId: unit.id, code: code.text, name: name.text,
          decimalPlaces: decimalPlaces, active: active);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      code.dispose();
      name.dispose();
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          _SectionHeading(
            title: tr(context, 'Units'),
            action: widget.canWrite ? IconButton(
              tooltip: tr(context, 'Add unit'),
              onPressed: () => _edit(),
              icon: const Icon(Icons.add_circle_outline),
            ) : null,
          ),
          if (_error != null) _ErrorCard(message: _error!, onRetry: _load),
          if (_units.isEmpty && _error == null) _EmptyCard(message: tr(context, 'No units have been configured.')),
          for (final unit in _units)
            Card(
              child: ListTile(
                title: Text(unit.name),
                subtitle: Text('${unit.code}  ·  ${tr(context, 'Decimal places')}: ${unit.decimalPlaces}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ActiveLabel(active: unit.active),
                    if (widget.canWrite) IconButton(
                      tooltip: tr(context, 'Edit unit'),
                      onPressed: () => _edit(unit),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemsTab extends StatefulWidget {
  const _ItemsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<_ItemsTab> {
  List<ItemMaster> _items = <ItemMaster>[];
  List<UnitOfMeasure> _units = <UnitOfMeasure>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(),
        widget.api.listUnits(),
      ]);
      if (!mounted) return;
      final items = values[0] as List<ItemMaster>;
      items.sort((a, b) => a.code.compareTo(b.code));
      setState(() {
        _items = items;
        _units = values[1] as List<UnitOfMeasure>;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Items could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([ItemMaster? item]) async {
    final code = TextEditingController(text: item?.code ?? '');
    final name = TextEditingController(text: item?.name ?? '');
    final category = TextEditingController(text: item?.category ?? '');
    final notes = TextEditingController(text: item?.specificationNotes ?? '');
    String? baseUnitId = item?.baseUnitId;
    bool active = item?.active ?? true;
    String? error;
    final options = _units.where((unit) => unit.active || unit.id == baseUnitId).toList(growable: false);
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(tr(dialogContext, item == null ? 'Add item' : 'Edit item')),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(controller: code, textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Item code'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: name, decoration: InputDecoration(labelText: tr(dialogContext, 'Item name'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: category, decoration: InputDecoration(labelText: tr(dialogContext, 'Category (descriptive)'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: options.any((unit) => unit.id == baseUnitId) ? baseUnitId : null,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Base unit'), border: const OutlineInputBorder()),
                      items: options.map((unit) => DropdownMenuItem<String>(
                        value: unit.id, child: Text('${unit.code} · ${unit.name}'),
                      )).toList(growable: false),
                      onChanged: (value) => setDialogState(() => baseUnitId = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: notes, minLines: 2, maxLines: 4,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Specification notes'), border: const OutlineInputBorder())),
                    if (item != null) SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      title: Text(tr(dialogContext, 'Active')),
                      onChanged: (value) => setDialogState(() => active = value),
                    ),
                    if (error != null) Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                    ),
                    if (options.isEmpty) Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(tr(dialogContext, 'Create an active unit before adding an item.')),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(dialogContext, 'Cancel'))),
              FilledButton(
                onPressed: options.isEmpty ? null : () {
                  if (code.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter an item code.'));
                  } else if (name.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter an item name.'));
                  } else if (baseUnitId == null) {
                    setDialogState(() => error = tr(dialogContext, 'Select an active base unit.'));
                  } else {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: Text(tr(dialogContext, 'Save')),
              ),
            ],
          ),
        ),
      );
      if (saved != true || baseUnitId == null) return;
      if (item == null) {
        await widget.api.createItem(code: code.text, name: name.text, category: category.text,
          baseUnitId: baseUnitId!, specificationNotes: notes.text);
      } else {
        await widget.api.updateItem(itemId: item.id, code: code.text, name: name.text,
          category: category.text, baseUnitId: baseUnitId!, specificationNotes: notes.text, active: active);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      code.dispose();
      name.dispose();
      category.dispose();
      notes.dispose();
    }
  }

  Future<void> _conversions(ItemMaster item) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ItemConversionsPage(api: widget.api, item: item, canWrite: widget.canWrite),
    ));
    _load();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          _SectionHeading(
            title: tr(context, 'Items'),
            action: widget.canWrite ? IconButton(
              tooltip: tr(context, 'Add item'),
              onPressed: () => _edit(),
              icon: const Icon(Icons.add_circle_outline),
            ) : null,
          ),
          if (_error != null) _ErrorCard(message: _error!, onRetry: _load),
          if (_items.isEmpty && _error == null) _EmptyCard(message: tr(context, 'No item masters have been configured.')),
          for (final item in _items)
            Card(
              child: ListTile(
                title: Text(item.name),
                subtitle: Text('${item.code}  ·  ${item.category ?? ''}  ·  ${item.baseUnitCode ?? item.baseUnitId}'),
                isThreeLine: item.specificationNotes != null && item.specificationNotes!.isNotEmpty,
                trailing: PopupMenuButton<String>(
                  tooltip: tr(context, 'Item actions'),
                  onSelected: (action) {
                    if (action == 'conversions') _conversions(item);
                    if (action == 'edit') _edit(item);
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(value: 'conversions', child: Text(tr(context, 'Unit conversions'))),
                    if (widget.canWrite) PopupMenuItem<String>(value: 'edit', child: Text(tr(context, 'Edit item'))),
                  ],
                ),
                onTap: () => _conversions(item),
              ),
            ),
        ],
      ),
    );
  }
}

class ItemConversionsPage extends StatefulWidget {
  const ItemConversionsPage({required this.api, required this.item, required this.canWrite, super.key});
  final ErpApiClient api;
  final ItemMaster item;
  final bool canWrite;

  @override
  State<ItemConversionsPage> createState() => _ItemConversionsPageState();
}

class _ItemConversionsPageState extends State<ItemConversionsPage> {
  List<ItemUnitConversion> _conversions = <ItemUnitConversion>[];
  List<UnitOfMeasure> _units = <UnitOfMeasure>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItemConversions(widget.item.id),
        widget.api.listUnits(),
      ]);
      if (!mounted) return;
      setState(() {
        _conversions = values[0] as List<ItemUnitConversion>;
        _units = values[1] as List<UnitOfMeasure>;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Conversions could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final used = _conversions.map((value) => value.unitId).toSet();
    final options = _units.where((unit) => unit.active && !used.contains(unit.id)).toList(growable: false);
    if (options.isEmpty) {
      _message('There are no unused active units available for this item.');
      return;
    }
    final factor = TextEditingController(text: '1');
    String? unitId = options.first.id;
    String? error;
    try {
      final result = await showDialog<_ConversionFormResult>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(tr(dialogContext, 'Add conversion')),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    value: unitId,
                    decoration: InputDecoration(labelText: tr(dialogContext, 'Unit'), border: const OutlineInputBorder()),
                    items: options.map((unit) => DropdownMenuItem<String>(
                      value: unit.id, child: Text('${unit.code} · ${unit.name}'),
                    )).toList(growable: false),
                    onChanged: (value) => setDialogState(() => unitId = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: factor,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: tr(dialogContext, 'Factor to base unit'), border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  Text(tr(dialogContext, 'Enter a positive factor with up to six decimal places.'), style: Theme.of(dialogContext).textTheme.bodySmall),
                  if (error != null) Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(dialogContext, 'Cancel'))),
              FilledButton(
                onPressed: () {
                  final value = factor.text.trim();
                  if (unitId == null) {
                    setDialogState(() => error = tr(dialogContext, 'Select a unit.'));
                  } else if (!RegExp(r'^\d+(?:\.\d{1,6})?$').hasMatch(value) ||
                      double.tryParse(value) == null || double.parse(value) <= 0) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a positive factor with up to six decimal places.'));
                  } else {
                    Navigator.pop(dialogContext, _ConversionFormResult(unitId!, value));
                  }
                },
                child: Text(tr(dialogContext, 'Save')),
              ),
            ],
          ),
        ),
      );
      if (result == null) return;
      await widget.api.addItemConversion(itemId: widget.item.id, unitId: result.unitId, factorToBase: result.factor);
      await _load();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      factor.dispose();
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'Unit conversions'))),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Card(
                  child: ListTile(
                    title: Text(widget.item.name),
                    subtitle: Text('${widget.item.code}  ·  ${widget.item.category ?? ''}'),
                  ),
                ),
                _SectionHeading(
                  title: tr(context, 'Conversions to base unit'),
                  action: widget.canWrite ? IconButton(
                    tooltip: tr(context, 'Add conversion'),
                    onPressed: _add,
                    icon: const Icon(Icons.add_circle_outline),
                  ) : null,
                ),
                if (_error != null) _ErrorCard(message: _error!, onRetry: _load),
                if (_conversions.isEmpty && _error == null) _EmptyCard(message: tr(context, 'No conversions are configured.')),
                for (final conversion in _conversions)
                  Card(
                    child: ListTile(
                      leading: Icon(conversion.baseUnit ? Icons.lock_outline : Icons.swap_horiz),
                      title: Text(conversion.unitName ?? conversion.unitCode ?? conversion.unitId),
                      subtitle: Text(conversion.baseUnit
                          ? tr(context, 'Base unit conversion is fixed at 1.000000.')
                          : '${conversion.factorToBase}  ·  ${tr(context, 'to base unit')}'),
                      trailing: conversion.baseUnit ? Text(tr(context, 'Fixed')) : null,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    tr(context, 'The base-unit conversion is fixed and cannot be edited or removed. Alternate conversions are item-specific.'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
  );
}

class _ConversionFormResult {
  const _ConversionFormResult(this.unitId, this.factor);
  final String unitId;
  final String factor;
}

class _LocationsTab extends StatefulWidget {
  const _LocationsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_LocationsTab> createState() => _LocationsTabState();
}

class _LocationsTabState extends State<_LocationsTab> {
  List<StorageLocation> _locations = <StorageLocation>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await widget.api.listLocations();
      if (!mounted) return;
      values.sort((a, b) => a.code.compareTo(b.code));
      setState(() => _locations = values);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Locations could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _parentOf(String locationId) {
    for (final location in _locations) {
      if (location.id == locationId) return location.parentId;
    }
    return null;
  }

  bool _isDescendantOf(String candidateId, String ancestorId) {
    String? cursor = _parentOf(candidateId);
    final visited = <String>{};
    while (cursor != null && visited.add(cursor)) {
      if (cursor == ancestorId) return true;
      cursor = _parentOf(cursor);
    }
    return false;
  }

  Future<void> _edit([StorageLocation? location]) async {
    final code = TextEditingController(text: location?.code ?? '');
    final name = TextEditingController(text: location?.name ?? '');
    final type = TextEditingController(text: location?.locationType ?? '');
    final description = TextEditingController(text: location?.description ?? '');
    final possibleParents = _locations.where((candidate) =>
      candidate.active &&
      candidate.id != location?.id &&
      (location == null || !_isDescendantOf(candidate.id, location.id)),
    ).toList(growable: false);
    String? parentId = location?.parentId;
    if (parentId != null && !possibleParents.any((candidate) => candidate.id == parentId)) parentId = null;
    bool active = location?.active ?? true;
    String? error;
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(tr(dialogContext, location == null ? 'Add location' : 'Edit location')),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(controller: code, textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Location code'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: name, decoration: InputDecoration(labelText: tr(dialogContext, 'Location name'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: type, textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Location type (descriptive)'), border: const OutlineInputBorder())),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: parentId,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Parent location (optional)'), border: const OutlineInputBorder()),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(value: null, child: Text(tr(dialogContext, 'No parent location'))),
                        ...possibleParents.map((candidate) => DropdownMenuItem<String?>(
                          value: candidate.id, child: Text('${candidate.code} · ${candidate.name}'),
                        )),
                      ],
                      onChanged: (value) => setDialogState(() => parentId = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: description, minLines: 2, maxLines: 4,
                      decoration: InputDecoration(labelText: tr(dialogContext, 'Description (optional)'), border: const OutlineInputBorder())),
                    if (location != null) SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      title: Text(tr(dialogContext, 'Active')),
                      onChanged: (value) => setDialogState(() => active = value),
                    ),
                    if (error != null) Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(dialogContext, 'Cancel'))),
              FilledButton(
                onPressed: () {
                  if (code.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a location code.'));
                  } else if (name.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a location name.'));
                  } else if (type.text.trim().isEmpty) {
                    setDialogState(() => error = tr(dialogContext, 'Enter a location type.'));
                  } else {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: Text(tr(dialogContext, 'Save')),
              ),
            ],
          ),
        ),
      );
      if (saved != true) return;
      if (location == null) {
        await widget.api.createLocation(code: code.text, name: name.text, locationType: type.text,
          parentId: parentId, description: description.text);
      } else {
        await widget.api.updateLocation(locationId: location.id, code: code.text, name: name.text,
          locationType: type.text, parentId: parentId, description: description.text, active: active);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      code.dispose();
      name.dispose();
      type.dispose();
      description.dispose();
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          _SectionHeading(
            title: tr(context, 'Locations'),
            action: widget.canWrite ? IconButton(
              tooltip: tr(context, 'Add location'),
              onPressed: () => _edit(),
              icon: const Icon(Icons.add_circle_outline),
            ) : null,
          ),
          if (_error != null) _ErrorCard(message: _error!, onRetry: _load),
          if (_locations.isEmpty && _error == null) _EmptyCard(message: tr(context, 'No storage locations have been configured.')),
          for (final location in _locations)
            Card(
              child: ListTile(
                leading: const Icon(Icons.warehouse_outlined),
                title: Text(location.name),
                subtitle: Text('${location.code}  ·  ${location.locationType}'
                  '${location.parentCode == null ? '' : '  ·  ${location.parentCode}'}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ActiveLabel(active: location.active),
                    if (widget.canWrite) IconButton(
                      tooltip: tr(context, 'Edit location'),
                      onPressed: () => _edit(location),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
      if (action != null) action!,
    ],
  );
}

class _ActiveLabel extends StatelessWidget {
  const _ActiveLabel({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => Text(
    tr(context, active ? 'Active' : 'Inactive'),
    style: Theme.of(context).textTheme.labelMedium?.copyWith(
      color: active ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline,
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.error_outline),
      title: Text(message),
      trailing: IconButton(tooltip: tr(context, 'Retry'), onPressed: onRetry, icon: const Icon(Icons.refresh)),
    ),
  );
}
