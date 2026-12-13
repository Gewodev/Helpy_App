import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/main.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    final auth = AuthProvider();
    await tester.pumpWidget(HelpyApp(authProvider: auth));
    expect(find.byType(HelpyApp), findsOneWidget);
  });
}
