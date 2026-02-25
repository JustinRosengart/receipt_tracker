import 'package:flutter_test/flutter_test.dart';
import 'package:receipt_tracker/main.dart';

void main() {
  testWidgets('App starts test', (WidgetTester tester) async {
    await tester.pumpWidget(const ReceiptTrackerApp());
    expect(find.text('Receipt Tracker'), findsOneWidget);
  });
}
