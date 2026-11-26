import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

class DebugStationListScreen extends StatefulWidget {
  const DebugStationListScreen({super.key});

  @override
  State<DebugStationListScreen> createState() => _DebugStationListScreenState();
}

class _StationEntry {
  final String name;
  final String url;
  _StationEntry(this.name, this.url);
}

class _DebugStationListScreenState extends State<DebugStationListScreen> {
  final List<dynamic> _originalItems = [];
  List<dynamic> _filteredItems = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAndParseMarkdown();
  }

  Future<void> _loadAndParseMarkdown() async {
    try {
      final content = await rootBundle.loadString('assets/md/radioliste.md');
      final lines = content.split('\n');

      for (final line in lines) {
        if (line.startsWith('## ')) {
          _originalItems.add(line.substring(3).trim());
        } else if (line.startsWith('- ')) {
          final parts = line.substring(2).split('—');
          if (parts.length == 2) {
            final name = parts[0].trim();
            final url = parts[1].trim();
            if (url.isNotEmpty) {
              _originalItems.add(_StationEntry(name, url));
            }
          }
        }
      }
    } catch (e) {
      _error = 'Fehler beim Laden der Datei: $e';
    }

    setState(() {
      _isLoading = false;
      _filteredItems = _originalItems;
    });
  }

  void _filterItems(String query) {
    final lowerCaseQuery = query.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredItems = _originalItems;
      } else {
        _filteredItems = _originalItems.where((item) {
          if (item is _StationEntry) {
            return item.name.toLowerCase().contains(lowerCaseQuery) ||
                item.url.toLowerCase().contains(lowerCaseQuery);
          }
          // Headers werden in der Suche ignoriert, aber nicht entfernt,
          // wenn die Suche leer ist.
          return false;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Sender-Stream-Liste',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : ListView.builder(
              itemCount: _filteredItems.length,
              itemBuilder: (context, index) {
                final item = _filteredItems[index];
                if (item is String) {
                  return _SettingsHeader(title: item);
                } else if (item is _StationEntry) {
                  return ListTile(
                    title: Text(item.name, style: GoogleFonts.inter()),
                    subtitle: SelectableText(
                      item.url,
                      style: GoogleFonts.inter(color: AppTheme.textSecondary),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy, size: 20),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: item.url));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('URL in die Zwischenablage kopiert!'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                    dense: true,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Sender suchen', style: GoogleFonts.inter()),
          content: TextField(
            onChanged: _filterItems,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Name oder URL...',
              hintStyle: GoogleFonts.inter(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Die Suche muss hier nicht zurückgesetzt werden, da der Dialog
                // verworfen wird und die Liste beim nächsten Öffnen neu gefiltert wird.
                // Wenn der Benutzer den Dialog schliesst, soll der Filter aktiv bleiben.
                Navigator.of(context).pop();
              },
              child: const Text('Schliessen'),
            ),
          ],
        );
      },
    );
  }
}

// Re-using the header from SettingsScreen for consistency
class _SettingsHeader extends StatelessWidget {
  final String title;
  const _SettingsHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          color: AppTheme.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
