import 'package:flutter_test/flutter_test.dart';
import 'package:gym/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Basic build test
    await tester.pumpWidget(const GymManagerApp());
    expect(find.byType(GymManagerApp), findsOneWidget);
  });
}
