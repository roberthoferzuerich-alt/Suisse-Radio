import 'dart:convert';
import 'dart:io';

/// Pure-Dart release consistency checker for Suisse Radio.
/// Usage: dart run tool/check_release.dart [--tag vX.Y.Z]
void main(List<String> args) {
  var hasError = false;

  void ok(String msg) => stdout.writeln('[OK] $msg');
  void fail(String msg) {
    stderr.writeln('[FEHLER] $msg');
    hasError = true;
  }

  // 1. Parse pubspec.yaml version
  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    fail('pubspec.yaml nicht gefunden.');
    exit(1);
  }
  final pubspecContent = pubspecFile.readAsStringSync();
  final versionMatch = RegExp(
    r'^version:\s*(\d+\.\d+\.\d+)(?:\+(\d+))?\s*$',
    multiLine: true,
  ).firstMatch(pubspecContent);

  if (versionMatch == null) {
    fail('Ungültige oder fehlende Semver-Version in pubspec.yaml.');
    exit(1);
  }

  final semver = versionMatch.group(1)!;
  final build = versionMatch.group(2);
  ok('pubspec.yaml Version gültig: $semver${build != null ? '+$build' : ''}');

  // 2. Optional tag check (--tag or GITHUB_REF_NAME)
  String? tag;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--tag' && i + 1 < args.length) {
      tag = args[i + 1].trim();
    }
  }
  final envRef = Platform.environment['GITHUB_REF_NAME']?.trim();
  if (tag == null && envRef != null && envRef.startsWith('v')) {
    tag = envRef;
  }

  if (tag != null && tag.isNotEmpty) {
    final normalizedTag = tag.startsWith('v') ? tag.substring(1) : tag;
    if (normalizedTag != semver) {
      fail('Tag "$tag" stimmt nicht mit pubspec.yaml Version "$semver" überein.');
    } else {
      ok('Tag "$tag" stimmt exakt mit pubspec.yaml ($semver) überein.');
    }
  }

  // 3. Validate assets/md/releases.json
  final releasesFile = File('assets/md/releases.json');
  if (!releasesFile.existsSync()) {
    fail('assets/md/releases.json existiert nicht.');
  } else {
    try {
      final raw = releasesFile.readAsStringSync();
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) {
        fail('assets/md/releases.json muss ein nicht-leeres JSON-Array sein.');
      } else {
        final seenVersions = <String>{};
        const allowedTypes = {'feature', 'improvement', 'fix'};

        for (var i = 0; i < decoded.length; i++) {
          final item = decoded[i];
          if (item is! Map<String, dynamic>) {
            fail('Eintrag #$i in releases.json ist kein Objekt.');
            continue;
          }
          final v = (item['version'] as String? ?? '').trim();
          final d = (item['date'] as String? ?? '').trim();
          final t = (item['title'] as String? ?? '').trim();
          final s = (item['summary'] as String? ?? '').trim();
          final changes = item['changes'];

          if (v.isEmpty || d.isEmpty || t.isEmpty || s.isEmpty) {
            fail('Eintrag #$i in releases.json hat fehlende Pflichtfelder.');
          }
          if (!seenVersions.add(v)) {
            fail('Doppelte Version "$v" in releases.json gefunden.');
          }
          if (changes is! List || changes.isEmpty) {
            fail('Version "$v" in releases.json hat keine changes.');
          } else {
            for (final c in changes) {
              if (c is! Map<String, dynamic> ||
                  !allowedTypes.contains(c['type']) ||
                  (c['text'] as String? ?? '').trim().isEmpty) {
                fail('Ungültiger change-Eintrag in Version "$v".');
              }
            }
          }
        }

        final firstVersion =
            ((decoded.first as Map<String, dynamic>)['version'] as String? ?? '')
                .trim();
        if (firstVersion != semver) {
          fail(
            'Neuester Eintrag in releases.json ("$firstVersion") != pubspec.yaml ("$semver").',
          );
        } else {
          ok('assets/md/releases.json gültig (${decoded.length} Releases, aktuell: v$firstVersion).');
        }
      }
    } catch (e) {
      fail('Fehler beim Parsen von assets/md/releases.json: $e');
    }
  }

  // 4. Validate RELEASE_NOTES.md
  final notesFile = File('RELEASE_NOTES.md');
  if (!notesFile.existsSync()) {
    fail('RELEASE_NOTES.md existiert nicht.');
  } else {
    final notesContent = notesFile.readAsStringSync().trim();
    if (notesContent.isEmpty) {
      fail('RELEASE_NOTES.md ist leer.');
    } else if (!notesContent.contains(semver)) {
      fail('RELEASE_NOTES.md erwähnt die aktuelle Version "$semver" nicht.');
    } else {
      ok('RELEASE_NOTES.md vorhanden und dokumentiert v$semver.');
    }
  }

  if (hasError) {
    exit(1);
  }
  ok('Alle Release-Prüfungen erfolgreich bestanden!');
}
