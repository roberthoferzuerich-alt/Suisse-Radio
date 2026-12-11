import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import '../features/releases/screens/release_screen.dart';
import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import '../screens/about_me.dart';
import '../screens/settings_screen.dart';
import '../screens/equalizer_screen.dart';
import '../screens/markdown_screen.dart';
import 'sleep_timer.dart';

/// Side navigation drawer matching the reference design.
class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  bool _autoUpdate = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ── Header ────────────────────────────────────────────────────────
          _DrawerHeader(),

          // ── Main navigation items ─────────────────────────────────────────
          _NavItem(
            icon: Icons.radio,
            label: 'Radiosender',
            isSelected: provider.currentScreen == AppScreen.all,
            onTap: () {
              provider.setScreen(AppScreen.all);
              Navigator.pop(context);
            },
          ),
          _NavItem(
            icon: Icons.local_fire_department,
            label: 'Top 20',
            isSelected: provider.currentScreen == AppScreen.top20,
            onTap: () {
              provider.setScreen(AppScreen.top20);
              Navigator.pop(context);
            },
          ),
          _NavItem(
            icon: Icons.star_rounded,
            label: 'Favoriten',
            isSelected: provider.currentScreen == AppScreen.favorites,
            onTap: () {
              provider.setScreen(AppScreen.favorites);
              Navigator.pop(context);
            },
          ),
          _NavItem(
            icon: Icons.queue_music_rounded,
            label: 'Playlists',
            isSelected: provider.currentScreen == AppScreen.playlists,
            onTap: () {
              provider.setScreen(AppScreen.playlists);
              Navigator.pop(context);
            },
          ),

          const Divider(height: 1),

          // ── Secondary items & tools ───────────────────────────────────────
          _ToggleItem(
            icon: Icons.sync_outlined,
            label: 'Automatische Updates',
            value: _autoUpdate,
            onChanged: (v) => setState(() => _autoUpdate = v),
          ),
          _NavItem(
            icon: Icons.timer_outlined,
            label: provider.isSleepTimerActive
                ? 'Einschlaf-Timer (${provider.sleepTimerRemaining.inMinutes + 1}m)'
                : 'Einschlaf-Timer',
            isSelected: provider.isSleepTimerActive,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SleepTimerScreen()),
              );
            },
          ),
          _NavItem(
            icon: Icons.equalizer_rounded,
            label: provider.isEqualizerEnabled
                ? 'Equalizer (${provider.activeEqualizerPreset.displayName})'
                : 'Equalizer',
            isSelected: provider.isEqualizerEnabled,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EqualizerScreen()),
              );
            },
          ),
          _NavItem(
            icon: Icons.settings_outlined,
            label: 'Einstellungen',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),

          const Divider(height: 1),

          _NavItem(
            icon: Icons.person_outline,
            label: 'Über mich',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutMeScreen()),
              );
            },
          ),
          _NavItem(
            icon: Icons.menu_book_rounded,
            label: 'Benutzerdokumentation',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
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
            leading: const Icon(Icons.new_releases_outlined),
            title: const Text('Releases & Neuerungen'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReleaseScreen()),
              );
            },
          ),
          if (!kIsWeb)
            _NavItem(
              icon: Icons.exit_to_app_rounded,
              label: 'App beenden',
              onTap: () {
                Navigator.pop(context);
                provider.stopRadio();
                SystemNavigator.pop();
              },
            ),
        ],
      ),
    );
  }
}

// ── Drawer Header ─────────────────────────────────────────────────────────────
class _DrawerHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryDark, AppTheme.primaryLight],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Radio icon with Swiss cross badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.radio,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  Positioned(
                    right: -6,
                    bottom: -6,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.red[700],
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Center(
                        child: Text(
                          '+',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Suisse Radio',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                'Alle Schweizer Radiosender',
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Nav Item ──────────────────────────────────────────────────────────────────
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? AppTheme.primary : Colors.grey[700],
        size: 22,
      ),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 14.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
        ),
      ),
      selected: isSelected,
      selectedTileColor: AppTheme.primary.withValues(alpha: 0.08),
      shape: isSelected
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
          : null,
      onTap: onTap,
      dense: true,
      minLeadingWidth: 32,
    );
  }
}

// ── Toggle Item ───────────────────────────────────────────────────────────────
class _ToggleItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey[700], size: 22),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: AppTheme.textPrimary,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppTheme.primary,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      dense: true,
      minLeadingWidth: 32,
    );
  }
}
