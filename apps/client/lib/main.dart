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
  _Module('Employees & Users', Icons.badge_outlined, 'Employee records, attendance and account administration.'),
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
                  : _selected == 4
                      ? const _ProductionWorkspace()
                      : _selected == 1
                          ? const _SalesWorkspace()
                          : _selected == 2
                              ? const _PurchasesWorkspace()
                              : _selected == 3
                                  ? const _WarehouseWorkspace()
                                  : _selected == 5
                                      ? const _QualityWorkspace()
                                      : _selected == 6
                                          ? const _MaintenanceWorkspace()
                                          : _selected == 7
                                              ? const _DispatchWorkspace()
                                              : _selected == 8
                                                  ? const _EmployeeWorkspace()
                                                  : _ModulePlaceholder(module: selected),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: const [0, 4, 3].contains(_selected) ? const [0, 4, 3].indexOf(_selected) : 3,
              onDestinationSelected: (value) {
                if (value == 3) {
                  showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    builder: (sheetContext) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (var index = 1; index < _modules.length; index++)
                            ListTile(
                              leading: Icon(_modules[index].icon),
                              title: Text(_modules[index].name),
                              subtitle: Text(_modules[index].description),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                setState(() => _selected = index);
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                } else {
                  setState(() => _selected = const [0, 4, 3][value]);
                }
              },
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

class _EmployeeWorkspace extends StatefulWidget {
  const _EmployeeWorkspace();

  @override
  State<_EmployeeWorkspace> createState() => _EmployeeWorkspaceState();
}

class _EmployeeWorkspaceState extends State<_EmployeeWorkspace> {
  int _section = 0;

  static const _sections = <String>['Employees', 'Attendance', 'QR & Documents'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('PEOPLE & ACCESS', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Employees & Users', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Employee records, individual accounts, attendance and employee documents.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Employee, attendance and account data are not loaded. No account, attendance entry or employee record can be changed.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < _sections.length; index++)
              ChoiceChip(
                label: Text(_sections[index]),
                selected: _section == index,
                onSelected: (_) => setState(() => _section = index),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              const Center(child: Icon(Icons.badge_outlined, size: 34, color: Color(0xFF8D9A92))),
              const SizedBox(height: 12),
              const Center(child: Text('No employee records are being displayed.',
                textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(height: 6),
              const Center(child: Text('Verified employee-management API integration is required before records can appear.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        const Text('The approved first-release scope includes employee create/view/search/update/archive/restore, basic attendance statuses, attendance history, daily-wage preview, QR generation/revocation and printable employment documents subject to an approved template.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _MaintenanceWorkspace extends StatefulWidget {
  const _MaintenanceWorkspace();

  @override
  State<_MaintenanceWorkspace> createState() => _MaintenanceWorkspaceState();
}

class _MaintenanceWorkspaceState extends State<_MaintenanceWorkspace> {
  int _section = 0;

  static const _sections = <String>['Breakdowns', 'Repairs & Parts', 'Operational Tests'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('MAINTENANCE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Maintenance Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Breakdown handling, repair activity and machine readiness checks.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Machine and maintenance records are not loaded. No breakdown can be closed and no machine can be marked operational from this screen.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < _sections.length; index++)
              ChoiceChip(
                label: Text(_sections[index]),
                selected: _section == index,
                onSelected: (_) => setState(() => _section = index),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              const Center(child: Icon(Icons.handyman_outlined, size: 34, color: Color(0xFF8D9A92))),
              const SizedBox(height: 12),
              const Center(child: Text('No maintenance records are being displayed.',
                textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(height: 6),
              const Center(child: Text('Verified maintenance API integration is required before records can appear.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        const Text('A breakdown remains open until the technician verifies operational status. Spare parts and actual repair activity must be recorded from verified data.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _DispatchWorkspace extends StatefulWidget {
  const _DispatchWorkspace();

  @override
  State<_DispatchWorkspace> createState() => _DispatchWorkspaceState();
}

class _DispatchWorkspaceState extends State<_DispatchWorkspace> {
  int _section = 0;

  static const _sections = <String>['Shipments', 'Loading & Challan', 'Delivery Confirmation'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('DISPATCH', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Dispatch Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Shipment execution, loading records, challans and delivery progress.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Shipment and delivery records are not loaded. No loading, challan or delivery status can be submitted.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < _sections.length; index++)
              ChoiceChip(
                label: Text(_sections[index]),
                selected: _section == index,
                onSelected: (_) => setState(() => _section = index),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              const Center(child: Icon(Icons.local_shipping_outlined, size: 34, color: Color(0xFF8D9A92))),
              const SizedBox(height: 12),
              const Center(child: Text('No dispatch records are being displayed.',
                textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(height: 6),
              const Center(child: Text('Verified dispatch API integration is required before records can appear.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Warehouse owns stock allocation. Dispatch records actual shipment execution. Dispatch Completed and Customer Delivery Confirmed remain separate statuses.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _QualityWorkspace extends StatefulWidget {
  const _QualityWorkspace();

  @override
  State<_QualityWorkspace> createState() => _QualityWorkspaceState();
}

class _QualityWorkspaceState extends State<_QualityWorkspace> {
  int _section = 0;

  static const _sections = <String>['Inspection Reports', 'Findings & Dispositions'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('QUALITY', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Quality Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Inspection records, findings and quality dispositions.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Quality reports and inspection data are not loaded. No inspection outcome or disposition can be recorded.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Inspection Reports'), icon: Icon(Icons.fact_check_outlined)),
            ButtonSegment(value: 1, label: Text('Findings & Dispositions'), icon: Icon(Icons.rule_outlined)),
          ],
          selected: {_section},
          onSelectionChanged: (value) => setState(() => _section = value.first),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Center(child: Icon(Icons.fact_check_outlined, size: 34, color: Color(0xFF8D9A92))),
                const SizedBox(height: 12),
                const Center(child: Text('No quality records are being displayed.',
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                const Center(child: Text('Approved inspection forms and verified API contracts are required before records can appear.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Existing inspection forms remain distinct. No universal checklist, numerical tolerance or inspection standard is invented in this frontend.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _WarehouseWorkspace extends StatefulWidget {
  const _WarehouseWorkspace();

  @override
  State<_WarehouseWorkspace> createState() => _WarehouseWorkspaceState();
}

class _WarehouseWorkspaceState extends State<_WarehouseWorkspace> {
  int _section = 0;

  static const _sections = <String>[
    'Stock Overview',
    'Stock Movements',
    'Reservations',
    'Finished Box Allocation',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('WAREHOUSE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Warehouse Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Authoritative stock, movement, reservation and finished-box allocation workspace.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Stock balances and ledger entries are not loaded. No inward, issue, transfer, reservation or allocation can be posted.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < _sections.length; index++)
              ChoiceChip(
                label: Text(_sections[index]),
                selected: _section == index,
                onSelected: (_) => setState(() => _section = index),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Center(child: Icon(Icons.inventory_2_outlined, size: 34, color: Color(0xFF8D9A92))),
                const SizedBox(height: 12),
                const Center(child: Text('No warehouse records are being displayed.',
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                const Center(child: Text('Verified warehouse API integration is required before stock data can appear.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Warehouse owns the stock ledger and finished-box allocation. Production records output; Dispatch executes the shipment and does not allocate stock.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _PurchasesWorkspace extends StatefulWidget {
  const _PurchasesWorkspace();

  @override
  State<_PurchasesWorkspace> createState() => _PurchasesWorkspaceState();
}

class _PurchasesWorkspaceState extends State<_PurchasesWorkspace> {
  int _section = 0;

  static const _sections = <String>['Purchase Orders', 'Goods Receipts'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('PURCHASES', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Purchases Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Supplier purchasing and goods-receipt records are managed in this workspace.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Supplier and purchasing records are not loaded. No purchase order or goods receipt can be created from this frontend yet.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Purchase Orders'), icon: Icon(Icons.shopping_bag_outlined)),
            ButtonSegment(value: 1, label: Text('Goods Receipts'), icon: Icon(Icons.move_to_inbox_outlined)),
          ],
          selected: {_section},
          onSelectionChanged: (value) => setState(() => _section = value.first),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF8D9A92))),
                const SizedBox(height: 12),
                const Center(child: Text('No purchase records are being displayed.',
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                Center(child: Text(
                  _section == 0
                    ? 'Purchase orders will appear after verified API integration.'
                    : 'Warehouse-recorded receipt information will appear after verified API integration.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFAFBCB5)),
                )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Purchases owns supplier, purchase-order and receipt records. Warehouse remains the authoritative owner of stock balances and stock movements.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _SalesWorkspace extends StatefulWidget {
  const _SalesWorkspace();

  @override
  State<_SalesWorkspace> createState() => _SalesWorkspaceState();
}

class _SalesWorkspaceState extends State<_SalesWorkspace> {
  int _section = 0;

  static const _sections = <String>['Customer Orders', 'Dispatch Requests'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('SALES', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Sales Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Customer orders and dispatch assignment remain within Sales ownership.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'Sales records are not loaded. Create, edit and assignment actions are unavailable until the API contract and permissions are verified.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Customer Orders'), icon: Icon(Icons.receipt_long_outlined)),
            ButtonSegment(value: 1, label: Text('Dispatch Requests'), icon: Icon(Icons.local_shipping_outlined)),
          ],
          selected: {_section},
          onSelectionChanged: (value) => setState(() => _section = value.first),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_sections[_section], style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF8D9A92))),
                const SizedBox(height: 12),
                const Center(child: Text('No sales records are being displayed.',
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                Center(child: Text(
                  _section == 0
                    ? 'Customer order details will appear after verified API integration.'
                    : 'Sales-assigned dispatch requests will appear after verified API integration.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFAFBCB5)),
                )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Warehouse remains responsible for stock allocation. Dispatch executes the shipment; this Sales screen does not allocate stock or execute dispatch.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _stage = 0;

  static const _stages = <String>[
    'Corrugation',
    'Printing & Slotting',
    'Pasting & Gluing',
    'Rework',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('PRODUCTION', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Production Workbench', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 8),
        Text('Job cards and stage work will appear here when a verified backend is connected.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        const _IntegrationStatusPanel(
          title: 'Backend integration pending verification',
          message: 'No job cards, quantities or production activity are loaded. This screen does not submit production transactions.',
          icon: Icons.cloud_off_outlined,
        ),
        const SizedBox(height: 24),
        Text('PRODUCTION STAGES', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 1.8, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < _stages.length; index++)
              ChoiceChip(
                label: Text(_stages[index]),
                selected: _stage == index,
                onSelected: (_) => setState(() => _stage = index),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.view_list_outlined, color: Color(0xFFB7C8B2)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_stages[_stage],
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 18),
                const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF8D9A92))),
                const SizedBox(height: 12),
                const Center(child: Text('No production records are being displayed.',
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                const Center(child: Text('Job card data is unavailable until backend integration is verified.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Stage selection is a local interface interaction only. It does not change job status, stock or production records.',
          style: TextStyle(color: Color(0xFFAFBCB5), fontSize: 12)),
      ],
    );
  }
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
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
