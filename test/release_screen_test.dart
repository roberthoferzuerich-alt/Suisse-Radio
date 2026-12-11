import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:suisse_radio/features/releases/screens/release_screen.dart';

void main() {
  group('Release History & ReleaseScreen Tests', () {
    test('assets/md/releases.json parses cleanly and matches pubspec.yaml version', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*(\d+\.\d+\.\d+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      final expectedVersion = match!.group(1)!;

      final rawJson = File('assets/md/releases.json').readAsStringSync();
      final entries = ReleaseEntry.parseList(rawJson);

      expect(entries, isNotEmpty);
      expect(entries.first.version, expectedVersion);
      expect(entries.first.changes, isNotEmpty);
    });

    testWidgets('ReleaseScreen renders title, Aktuell badge, and latest version', (
      WidgetTester tester,
    ) async {
      final rawJson = File('assets/md/releases.json').readAsStringSync();
      final entries = ReleaseEntry.parseList(rawJson);
      final latestVersion = entries.first.version;

      await tester.pumpWidget(
        MaterialApp(
          home: ReleaseScreen(initialEntries: entries),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Releases & Neuerungen'), findsOneWidget);
      expect(find.text('Aktuell'), findsOneWidget);
      expect(find.text('v$latestVersion'), findsOneWidget);
      expect(find.text(entries.first.title), findsOneWidget);
    });
  });
}
