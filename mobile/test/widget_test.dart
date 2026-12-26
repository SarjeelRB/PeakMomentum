import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PeakMomentumApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('PEAKMOMENTUM'), findsWidgets);
  });
}
