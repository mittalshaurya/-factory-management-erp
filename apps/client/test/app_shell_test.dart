import 'package:flutter_test/flutter_test.dart';
import 'package:factory_client/main.dart';

void main() {
  testWidgets('production client starts with an honest connection state', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pump();

    expect(find.text('Factory ERP'), findsOneWidget);
    expect(find.text('Backend connection not verified'), findsOneWidget);
    expect(find.text('Retry connection'), findsOneWidget);
  });

  testWidgets('department navigation opens a module placeholder without claiming backend success', (tester) async {
    await tester.pumpWidget(const FactoryErpApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Production'));
    await tester.pumpAndSettle();

    expect(find.text('Production'), findsWidgets);
    expect(find.text('Backend integration pending verification'), findsOneWidget);
  });
}
