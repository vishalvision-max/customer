// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:customer_app/main.dart';
import 'package:customer_app/core/state.dart';

void main() {
  testWidgets('Shows customer login screen', (WidgetTester tester) async {
    Get.put(AppController());
    await tester.pumpWidget(const CustomerApp());
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('फोन से लॉगिन'), findsOneWidget);
  });
}
