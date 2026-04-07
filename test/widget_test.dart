import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_tracker/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // build our app and trigger a frame.
    await tester.pumpWidget(const PhoneTrackerApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
