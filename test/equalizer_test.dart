import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:suisse_radio/providers/radio_provider.dart';
import 'package:suisse_radio/screens/equalizer_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Vertical equalizer fader responds to drag and auto-enables EQ', (
    WidgetTester tester,
  ) async {
    final provider = RadioProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<RadioProvider>.value(
        value: provider,
        child: const MaterialApp(home: EqualizerScreen()),
      ),
    );
    await tester.pump();

    expect(provider.isEqualizerEnabled, isFalse);
    expect(provider.equalizerBands[0], 0.0);

    final faderFinder = find.byKey(const ValueKey('eq_fader_0'));
    await tester.ensureVisible(faderFinder);
    await tester.pump();

    // Drag upward on band 0 fader -> should boost gain and auto-enable EQ
    await tester.drag(faderFinder, const Offset(0, -60));
    await tester.pump();

    expect(provider.isEqualizerEnabled, isTrue);
    expect(provider.equalizerBands[0], greaterThan(0.0));
    expect(provider.activeEqualizerPreset, EqualizerPreset.custom);

    // Drag downward on band 0 fader -> should lower gain
    final boostedValue = provider.equalizerBands[0];
    await tester.drag(faderFinder, const Offset(0, 110));
    await tester.pump();

    expect(provider.equalizerBands[0], lessThan(boostedValue));
  });
}
