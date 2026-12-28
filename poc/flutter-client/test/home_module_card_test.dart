import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/screens/home_module_card.dart';

void main() {
  group('HomeModuleCard', () {
    testWidgets('shows module name and description', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeModuleCard(
              icon: Icons.factory_outlined,
              title: 'Production',
              subtitle: 'Track production work.',
              accentColor: const Color(0xFF477C70),
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Production'), findsOneWidget);
      expect(find.text('Track production work.'), findsOneWidget);
    });

    testWidgets('invokes its action when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeModuleCard(
              icon: Icons.inventory_2_outlined,
              title: 'Warehouse',
              subtitle: 'Manage stock movements.',
              accentColor: const Color(0xFF477C70),
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Warehouse'));
      expect(tapped, isTrue);
    });

    testWidgets('exposes the module action to accessibility tools', (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeModuleCard(
              icon: Icons.fact_check_outlined,
              title: 'Quality',
              subtitle: 'Review inspections.',
              accentColor: const Color(0xFF477C70),
              onTap: () {},
            ),
          ),
        ),
      );

      expect(
        find.bySemanticsLabel(RegExp('Quality.*Review inspections')),
        findsOneWidget,
      );
    });
  });
}
