import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fal_studio/main.dart';

void main() {
  testWidgets('FalStudioApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FalStudioApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
