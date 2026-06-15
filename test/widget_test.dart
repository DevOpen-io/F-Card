import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('F-Card app smoke test', (WidgetTester tester) async {
    // Set up mock initial values for SharedPreferences
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Verify SharedPreferences starts empty
    expect(prefs.get('theme_mode'), null);
  });
}
