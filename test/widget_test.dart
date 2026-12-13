import 'package:flutter_test/flutter_test.dart';
import 'package:property_pulse/main.dart';

void main() {
  testWidgets('PropertyPulse welcome screen test', (WidgetTester tester) async {
    await tester.pumpWidget(const PropertyPulseApp());

    expect(find.text('PropertyPulse'), findsOneWidget);
    expect(find.text('Find your home. Know its value.'), findsOneWidget);
  });
}
