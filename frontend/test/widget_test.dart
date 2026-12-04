import 'package:flutter_test/flutter_test.dart';
import 'package:local_apk_generator/app/app.dart';

void main() {
  testWidgets('App renders desktop shell', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalApkGeneratorApp());
    expect(find.text('Local APK\nGenerator'), findsOneWidget);
  });
}
