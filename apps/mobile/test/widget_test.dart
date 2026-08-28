import 'package:flutter_test/flutter_test.dart';
import 'package:smart_capture/main.dart';

void main() {
  testWidgets('App renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartCaptureApp(cameras: []));
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
