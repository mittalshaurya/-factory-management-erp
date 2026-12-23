import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class AdminAuditExplorerPage extends StatefulWidget {
  const AdminAuditExplorerPage({required this.api, super.key});

  final ErpApiClient api;

  @override
  State<AdminAuditExplorerPage> createState() => _AdminAuditExplorerPageState();
}

class _AdminAuditExplorerPageState extends State<AdminAuditExplorerPage> {
  final TextEditingController _actionController = TextEditingController();
  final TextEditingController _entityTypeController = TextEditingController();
  final TextEditingController _entityIdController = TextEditingController();
  final TextEditingController _actorController = TextEditingController();
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();

  AdminAuditSearchPage? _result;
  bool _loading = false;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _actionController.dispose();
    _entityTypeController.dispose();
    _entityIdController.dispose();
    _actorController.dispose();
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  Future<void> _search({bool resetPage = false}) async {
    if (resetPage) _page = 0;
    final fromText = _fromController.text.trim();
    final toText = _toController.text.trim();
    final from = fromText.isEmpty ? null : DateTime.tryParse(fromText);
    final to = toText.isEmpty ? null : DateTime.tryParse(toText);
    if ((fromText.isNotEmpty && from == null) || (toText.isNotEmpty && to == null)) {
      setState(() => _error = tr(context, 'Enter valid ISO 8601 date/time values.'));
      return;
    }
    if (from != null && to != null && !from.isBefore(to)) {
      setState(() => _error = tr(context, 'From must be earlier than To.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.searchAdminAuditEvents(
        action: _actionController.text,
        entityType: _entityTypeController.text,
        entityId: _entityIdController.text,
        actor: _actorController.text,
        from: from,
        to: to,
        page: _page,
      );
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The audit history could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Audit explorer')),
        actions: <Widget>[
          const LanguageMenuButton(),
          IconButton(
            tooltip: tr(context, 'Refresh summary'),
            onPressed: _loading ? null : () => _search(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            tr(context, 'Search activity'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _actionController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(resetPage: true),
            decoration: InputDecoration(
              labelText: tr(context, 'Action contains'),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.bolt),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _entityTypeController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(resetPage: true),
            decoration: InputDecoration(
              labelText: tr(context, 'Record type contains'),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.category_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _entityIdController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(resetPage: true),
            decoration: InputDecoration(
              labelText: tr(context, 'Exact record ID'),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.fingerprint),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _actorController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(resetPage: true),
            decoration: InputDecoration(
              labelText: tr(context, 'Actor contains'),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.person_search),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _fromController,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: tr(context, 'From (ISO 8601)'),
              hintText: '2026-12-23T00:00:00Z',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.date_range),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _toController,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(resetPage: true),
            decoration: InputDecoration(
              labelText: tr(context, 'To (exclusive, ISO 8601)'),
              hintText: '2026-12-24T00:00:00Z',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.event),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                onPressed: _loading ? null : () => _search(resetPage: true),
                icon: const Icon(Icons.search),
                label: Text(tr(context, 'Search')),
              ),
              OutlinedButton(
                onPressed: _loading
                    ? null
                    : () {
                        _actionController.clear();
                        _entityTypeController.clear();
                        _entityIdController.clear();
                        _actorController.clear();
                        _fromController.clear();
                        _toController.clear();
                        _search(resetPage: true);
                      },
                child: Text(tr(context, 'Clear')),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (!_loading && _error == null && result != null) ...<Widget>[
            Text(
              '${result.totalElements} ${tr(context, 'entries')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (result.items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(tr(context, 'No audit events found.')),
                ),
              )
            else
              ...result.items.map((event) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(event.action.replaceAll('_', ' ')),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('${tr(context, 'Record')}: ${event.entityType} · ${_shortId(event.entityId)}'),
                          if (event.actor != null)
                            Text('${tr(context, 'By')}: ${event.actor}'),
                          if (event.reason != null && event.reason!.trim().isNotEmpty)
                            Text('${tr(context, 'Reason')}: ${event.reason}'),
                          Text('${tr(context, 'Occurred at')}: ${_dateTime(event.occurredAt)}'),
                        ],
                      ),
                    ),
                  )),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                OutlinedButton(
                  onPressed: _loading || _page == 0
                      ? null
                      : () {
                          setState(() => _page--);
                          _search();
                        },
                  child: Text(tr(context, 'Previous')),
                ),
                Text(result.totalPages == 0
                    ? '0 / 0'
                    : '${result.page + 1} / ${result.totalPages}'),
                OutlinedButton(
                  onPressed: _loading || !result.hasNext
                      ? null
                      : () {
                          setState(() => _page++);
                          _search();
                        },
                  child: Text(tr(context, 'Next')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _shortId(String value) => value.length <= 12 ? value : value.substring(0, 12);

  String _dateTime(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
