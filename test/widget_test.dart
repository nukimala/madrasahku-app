import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasimadrasahku/main.dart';

void main() {
  testWidgets('MadrasahkuApp builds splash screen cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const MadrasahkuApp());
    expect(find.byType(MadrasahkuApp), findsOneWidget);
    // Advance splash timer so no pending timers remain
    await tester.pump(const Duration(seconds: 3));
  });
}
