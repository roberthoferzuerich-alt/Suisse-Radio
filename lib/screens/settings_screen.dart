import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/releases/screens/release_screen.dart';
import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import 'debug_station_list_screen.dart';
import 'markdown_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const List<Map<String, dynamic>> _colorPalette = [
    {'name': 'Schweizer Blau', 'color': Color(0xFF1565C0)},
    {'name': 'Royal Violett', 'color': Color(0xFF6A1B9A)},
    {'name': 'Schweizer Rot', 'color': Color(0xFFC62828)},
    {'name': 'Smaragdgrün', 'color': Color(0xFF2E7D32)},
    {'name': 'Ozean Teal', 'color': Color(0xFF00695C)},
    {'name': 'Sonnenuntergang Orange', 'color': Color(0xFFE65100)},
    {'name': 'Magentarosa', 'color': Color(0xFFD81B60)},
    {'name': 'Bernstein Gold', 'color': Color(0xFFF57F17)},
    {'name': 'Dunkel-Indigo', 'color': Color(0xFF283593)},
    {'name': 'Schiefergrau', 'color': Color(0xFF37474F)},
    {'name': 'Mitternachtsblau', 'color': Color(0xFF0D47A1)},
    {'name': 'Dunkelrot', 'color': Color(0xFF880E4F)},
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Einstellungen',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        children: [
          // ── Appearance / Dark Mode Section ────────────────────────────────
          const _SettingsHeader(title: 'Darstellung'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_rounded, size: 18),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_rounded, size: 18),
                  label: Text('Hell'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_rounded, size: 18),
                  label: Text('Dunkel'),
                ),
              ],
              selected: {provider.themeMode},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  provider.setThemeMode(selection.first);
                }
              },
            ),
          ),
          const Divider(),

          // ── Profile Backup & Restore (JSON) Section ───────────────────────
          const _SettingsHeader(title: 'Profil-Backup & Import (JSON)'),
          ListTile(
            leading: const Icon(Icons.upload_file_rounded, color: AppTheme.primary),
            title: Text('Profil als JSON exportieren', style: GoogleFonts.inter()),
            subtitle: Text(
              'Sichert Favoriten, Playlists, Equalizer, Farben & Stream-URLs',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.adaptiveTextSecondary(context)),
            ),
            trailing: const Icon(Icons.download_rounded),
            onTap: () => _exportProfileBackup(context, provider),
          ),
          ListTile(
            leading: const Icon(Icons.restore_page_rounded, color: AppTheme.primary),
            title: Text('Profil aus JSON importieren', style: GoogleFonts.inter()),
            subtitle: Text(
              'Stellt ein gesichertes JSON-Profil auf diesem Gerät wieder her',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.adaptiveTextSecondary(context)),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showImportProfileDialog(context, provider),
          ),
          const Divider(),

          // ── Screen Colors Section ──────────────────────────────────────────
          const _SettingsHeader(title: 'Screen-Farben'),
          _buildColorTile(
            context,
            provider,
            screen: AppScreen.all,
            title: 'Radiosender (Alle)',
          ),
          _buildColorTile(
            context,
            provider,
            screen: AppScreen.top20,
            title: 'Top 20',
          ),
          _buildColorTile(
            context,
            provider,
            screen: AppScreen.favorites,
            title: 'Favoriten',
          ),
          _buildColorTile(
            context,
            provider,
            screen: AppScreen.playlists,
            title: 'Playlists',
          ),
          ListTile(
            leading: const Icon(Icons.restore, color: AppTheme.primary),
            title: Text(
              'Farben auf Standard zurücksetzen',
              style: GoogleFonts.inter(),
            ),
            subtitle: Text(
              'Stellt die ursprünglichen Farben wieder her',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
            ),
            onTap: () async {
              await provider.resetScreenColors();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Farben wurden auf Standard zurückgesetzt',
                      style: GoogleFonts.inter(),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
          const Divider(),

          // ── Datenschutz Section ───────────────────────────────────────────
          const _SettingsHeader(title: 'Datenschutz'),
          ListTile(
            title: Text('Datenschutzeinstellungen', style: GoogleFonts.inter()),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              _launchUrl(context, 'https://example.com/datenschutz');
            },
          ),
          ListTile(
            title: Text(
              'Allgemeine Geschäftsbedingungen',
              style: GoogleFonts.inter(),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              _launchUrl(context, 'https://example.com/agb');
            },
          ),
          const Divider(),

          // ── Über die App Section ──────────────────────────────────────────
          const _SettingsHeader(title: 'Über die App'),
          ListTile(
            leading: const Icon(Icons.menu_book_rounded, color: AppTheme.primary),
            title: Text('Benutzerdokumentation & Handbuch', style: GoogleFonts.inter()),
            subtitle: Text(
              'Ausführliche Anleitung, Playlists, Export & Bedienung',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MarkdownScreen(
                    title: 'Benutzerdokumentation',
                    mdFileAssetPath: 'assets/md/benutzerverwaltung.md',
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined, color: AppTheme.primary),
            title: Text('Releases & Neuerungen', style: GoogleFonts.inter()),
            subtitle: Text(
              'Versionshistorie, neue Features & Fehlerbehebungen',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.adaptiveTextSecondary(context)),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReleaseScreen()),
              );
            },
          ),
          ListTile(
            title: Text('Über mich', style: GoogleFonts.inter()),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              _showAboutDialog(context);
            },
          ),
          ListTile(
            title: Text(
              'Sender-Stream-Liste (Debug)',
              style: GoogleFonts.inter(),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DebugStationListScreen(),
                ),
              );
            },
          ),
          const Divider(),
          _buildVersionLabel(),
        ],
      ),
    );
  }

  Widget _buildColorTile(
    BuildContext context,
    RadioProvider provider, {
    required AppScreen screen,
    required String title,
  }) {
    final currentColor = provider.getScreenColor(screen);

    return ListTile(
      title: Text(title, style: GoogleFonts.inter()),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: currentColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black12, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: currentColor.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => _showColorPickerBottomSheet(context, provider, screen, title),
    );
  }

  void _showColorPickerBottomSheet(
    BuildContext context,
    RadioProvider provider,
    AppScreen screen,
    String screenTitle,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final currentColor = provider.getScreenColor(screen);

        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Farbe wählen: $screenTitle',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _colorPalette.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final paletteItem = _colorPalette[index];
                  final color = paletteItem['color'] as Color;
                  final isSelected = currentColor.toARGB32() == color.toARGB32();

                  return GestureDetector(
                    onTap: () {
                      provider.setScreenColor(screen, color);
                      Navigator.pop(ctx);
                    },
                    child: Tooltip(
                      message: paletteItem['name'] as String,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.black87, width: 3)
                              : Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.4),
                              blurRadius: isSelected ? 6 : 2,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  /// Öffnet einen "Über die App"-Dialog mit App-Informationen.
  void _showAboutDialog(BuildContext context) async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (!context.mounted) return;

    showAboutDialog(
      context: context,
      applicationName: 'Suisse Radio',
      applicationVersion: packageInfo.version,
      applicationIcon: const Icon(
        Icons.radio,
        size: 48,
        color: AppTheme.primary,
      ),
      applicationLegalese: '© 2026 Robert Hofer, Zürich, Schweiz',
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            'Diese App streamt alle grossen Schweizer Radiosender. '
            'Entwickelt mit ❤️ in der Schweiz.',
            style: GoogleFonts.inter(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            'Unterstützt durch Gemini.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontStyle: FontStyle.italic),
          ),
        ),
      ],
    );
  }

  /// Startet eine URL im externen Browser.
  Future<void> _launchUrl(BuildContext context, String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Konnte URL nicht öffnen: $urlString'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportProfileBackup(
    BuildContext context,
    RadioProvider provider,
  ) async {
    try {
      final jsonStr = await provider.exportProfileJson();
      final savedPath = await provider.exportProfileToFile();
      await Clipboard.setData(ClipboardData(text: jsonStr));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Profil gespeichert ($savedPath) & in Zwischenablage kopiert!',
          ),
          backgroundColor: Colors.green[700],
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fehler beim Export: $e'),
          backgroundColor: Colors.red[700],
        ),
      );
    }
  }

  Future<void> _showImportProfileDialog(
    BuildContext context,
    RadioProvider provider,
  ) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Profil aus JSON importieren',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Füge dein exportiertes Suisse Radio JSON-Backup hier ein:',
                style: GoogleFonts.inter(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 7,
                style: GoogleFonts.robotoMono(fontSize: 11.5),
                decoration: const InputDecoration(
                  hintText: '{ "app": "Suisse Radio", ... }',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Aus Zwischenablage einfügen'),
                  onPressed: () async {
                    final clip = await Clipboard.getData(Clipboard.kTextPlain);
                    if (clip?.text != null) {
                      controller.text = clip!.text!;
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = controller.text.trim();
              if (raw.isEmpty) return;
              final result = await provider.importProfileJson(raw);
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(result.message),
                  backgroundColor:
                      result.success ? Colors.green[700] : Colors.red[700],
                ),
              );
            },
            child: const Text('Importieren'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Widget _buildVersionLabel() {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version = snapshot.hasData ? snapshot.data!.version : '...';
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Version $version',
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
          ),
        );
      },
    );
  }
}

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
