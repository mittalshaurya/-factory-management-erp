import 'package:flutter/material.dart';

void main() => runApp(const FactoryErpApp());

const _modules = <_Module>[
  _Module('My Operations', Icons.dashboard_outlined, 'Your assigned work and pending actions.'),
  _Module('Sales', Icons.point_of_sale_outlined, 'Customer orders and sales workflows.'),
  _Module('Purchases', Icons.shopping_cart_outlined, 'Purchase orders and goods receipts.'),
  _Module('Warehouse', Icons.warehouse_outlined, 'Stock, locations, movements and allocation.'),
  _Module('Production', Icons.precision_manufacturing_outlined, 'Job cards, stages and work in progress.'),
  _Module('Quality', Icons.verified_outlined, 'Inspections, findings and dispositions.'),
  _Module('Maintenance', Icons.handyman_outlined, 'Breakdowns, repairs and machine readiness.'),
  _Module('Dispatch', Icons.local_shipping_outlined, 'Shipment preparation and dispatch checks.'),
  _Module('Management Insights', Icons.insights_outlined, 'Authorised operational summaries.'),
];

class FactoryErpApp extends StatelessWidget {
  const FactoryErpApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF9BAE9A);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF1C2422),
    );
    return MaterialApp(
      title: 'Factory ERP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF111816),
        cardTheme: CardThemeData(
          color: const Color(0xFF202A27),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF35423D)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111816),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const _WorkspacePage(),
    );
  }
}

class _Module {
  const _Module(this.name, this.icon, this.description);
  final String name;
  final IconData icon;
  final String description;
}

class _WorkspacePage extends StatefulWidget {
  const _WorkspacePage();

  @override
  State<_WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<_WorkspacePage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final selected = _modules[_selected];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 24,
        title: const Row(
          children: [
            Icon(Icons.grid_view_rounded, color: Color(0xFFB7C8B2)),
            SizedBox(width: 12),
            Text('Factory ERP', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: Center(child: _ConnectionBadge()),
          ),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: _selected,
              onDestinationSelected: (value) => setState(() => _selected = value),
              labelType: NavigationRailLabelType.all,
              backgroundColor: const Color(0xFF171F1C),
              destinations: [
                for (final module in _modules)
                  NavigationRailDestination(
                    icon: Icon(module.icon),
                    selectedIcon: Icon(module.icon, color: const Color(0xFFC3D2BC)),
                    label: Text(module.name),
                  ),
              ],
            ),
          Expanded(
            child: SafeArea(
              top: false,
              child: _selected == 0
                  ? _Overview(onOpen: (index) => setState(() => _selected = index))
                  : _ModulePlaceholder(module: selected),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: const [0, 4, 3, 8].indexOf(_selected),
              onDestinationSelected: (value) => setState(() => _selected = const [0, 4, 3, 8][value]),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.precision_manufacturing_outlined), label: 'Production'),
                NavigationDestination(icon: Icon(Icons.warehouse_outlined), label: 'Warehouse'),
                NavigationDestination(icon: Icon(Icons.menu_rounded), label: 'Modules'),
              ],
            ),
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge();

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'No live backend health check has been run by this client yet.',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF3A3020),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF78633A)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.info_outline, size: 16, color: Color(0xFFE2C68C)),
          SizedBox(width: 8),
          Text('Backend connection not verified', style: TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.onOpen});
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1250 ? 3 : width >= 700 ? 2 : 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('FACTORY WORKSPACE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2.2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 10),
        Text('Good day.', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Choose a department workspace to continue.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 24),
        const _BackendNotice(),
        const SizedBox(height: 26),
        Text('WORKSPACES', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 1.8, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _modules.length - 1,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 150,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemBuilder: (context, index) {
            final moduleIndex = index + 1;
            final module = _modules[moduleIndex];
            return _ModuleCard(module: module, onTap: () => onOpen(moduleIndex));
          },
        ),
      ],
    );
  }
}

class _BackendNotice extends StatelessWidget {
  const _BackendNotice();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Connection status', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 5),
              const Text('Backend connection not verified',
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text('This is the frontend workspace shell. Live data, sign-in and write actions will remain unavailable until the API integration is connected and verified.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5))),
            ]),
          ),
        ],
      ),
    ),
  );
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.onTap});
  final _Module module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(module.icon, color: const Color(0xFFB7C8B2), size: 25),
          const Spacer(),
          Text(module.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(module.description, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        ]),
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
