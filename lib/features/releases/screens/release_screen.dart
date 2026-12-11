import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Represents a single change item inside a release.
class ReleaseChange {
  final String type; // feature | improvement | fix
  final String text;

  const ReleaseChange({required this.type, required this.text});

  factory ReleaseChange.fromJson(Map<String, dynamic> json) {
    return ReleaseChange(
      type: (json['type'] as String? ?? 'feature').trim().toLowerCase(),
      text: (json['text'] as String? ?? '').trim(),
    );
  }
}

/// Represents a structured release entry from `assets/md/releases.json`.
class ReleaseEntry {
  final String version;
  final String date;
  final String title;
  final String summary;
  final List<ReleaseChange> changes;

  const ReleaseEntry({
    required this.version,
    required this.date,
    required this.title,
    required this.summary,
    required this.changes,
  });

  factory ReleaseEntry.fromJson(Map<String, dynamic> json) {
    final rawChanges = json['changes'] as List<dynamic>? ?? const [];
    return ReleaseEntry(
      version: (json['version'] as String? ?? '').trim(),
      date: (json['date'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      summary: (json['summary'] as String? ?? '').trim(),
      changes: rawChanges
          .whereType<Map<String, dynamic>>()
          .map(ReleaseChange.fromJson)
          .toList(),
    );
  }

  /// Formats ISO date `YYYY-MM-DD` as `DD.MM.YYYY`.
  String get formattedDate {
    final parts = date.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }
    return date;
  }

  static List<ReleaseEntry> parseList(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ReleaseEntry.fromJson)
        .toList();
  }
}

/// Standardized Material 3 Release History Screen for Suisse Radio.
class ReleaseScreen extends StatefulWidget {
  final List<ReleaseEntry>? initialEntries;

  const ReleaseScreen({super.key, this.initialEntries});

  @override
  State<ReleaseScreen> createState() => _ReleaseScreenState();
}

class _ReleaseScreenState extends State<ReleaseScreen> {
  late Future<List<ReleaseEntry>> _releasesFuture;

  @override
  void initState() {
    super.initState();
    if (widget.initialEntries != null) {
      _releasesFuture = Future.value(widget.initialEntries!);
    } else {
      _releasesFuture = _loadReleases();
    }
  }

  Future<List<ReleaseEntry>> _loadReleases() async {
    final raw = await rootBundle.loadString('assets/md/releases.json');
    return ReleaseEntry.parseList(raw);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Releases & Neuerungen',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<ReleaseEntry>>(
        future: _releasesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Release-Historie konnte nicht geladen werden: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final entries = snapshot.data ?? const [];
          if (entries.isEmpty) {
            return const Center(
              child: Text('Keine Release-Einträge vorhanden.'),
            );
          }

          final latest = entries.first;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                itemCount: entries.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildHeaderCard(context, latest, entries.length);
                  }
                  final entry = entries[index - 1];
                  final isLatest = index == 1;
                  return _buildReleaseCard(
                    context,
                    entry: entry,
                    isLatest: isLatest,
                    colorScheme: colorScheme,
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    ReleaseEntry latest,
    int totalCount,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.new_releases_rounded,
              color: cs.onPrimary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Suisse Radio',
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktuelle Version v${latest.version} • Stand ${latest.formattedDate}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cs.onPrimaryContainer.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$totalCount veröffentlichte Releases',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: cs.onPrimaryContainer.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReleaseCard(
    BuildContext context, {
    required ReleaseEntry entry,
    required bool isLatest,
    required ColorScheme colorScheme,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'v${entry.version}',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                if (isLatest) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      'Aktuell',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  entry.formattedDate,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              entry.title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (entry.summary.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.summary,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            ...entry.changes.map((c) => _buildChangeRow(context, c)),
          ],
        ),
      ),
    );
  }

  Widget _buildChangeRow(BuildContext context, ReleaseChange change) {
    final (String label, Color color) = switch (change.type) {
      'feature' => ('Neu', const Color(0xFF10B981)),
      'improvement' => ('Verbessert', const Color(0xFF3B82F6)),
      'fix' => ('Behoben', const Color(0xFFF59E0B)),
      _ => ('Info', Theme.of(context).colorScheme.primary),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 78,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                change.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
