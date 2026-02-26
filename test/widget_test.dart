import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:receipt_tracker/main.dart';
import 'package:receipt_tracker/services/receipt_provider.dart';

void main() {
  testWidgets('App starts test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ReceiptProvider()),
        ],
        child: const ReceiptTrackerApp(),
      ),
    );
    expect(find.text('Receipt Tracker'), findsOneWidget);
  });
}
