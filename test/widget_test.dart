import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:suisse_radio/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Suisse Radio app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SuisseRadioApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
