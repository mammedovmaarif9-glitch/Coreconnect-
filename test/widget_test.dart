import 'package:flutter_test/flutter_test.dart';
import 'package:core_connect/app/app.dart';

void main() {
  testWidgets('Core Connect app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const CoreConnectApp());

    expect(find.text('Core Connect'), findsOneWidget);
  });
}