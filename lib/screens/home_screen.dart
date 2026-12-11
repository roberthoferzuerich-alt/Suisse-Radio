import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/desktop_player_bar.dart';
import '../widgets/mini_player.dart';
import '../widgets/sleep_timer.dart';
import '../widgets/stream_export_dialog.dart';
import 'about_me.dart';
import 'edit_station_screen.dart';
import 'equalizer_screen.dart';
import 'markdown_screen.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';
import 'station_screens.dart';

/// Main responsive scaffold:
/// - On Desktop / Web (>= 900px): Suisse Radio Web Studio with fixed gradient
///   sidebar, top studio header with inline search, responsive station grid,
///   and docked full-width [DesktopPlayerBar].
/// - On Mobile (< 900px): Classic Android layout with AppBar, Drawer,
///   floating [MiniPlayer], and Material 3 [NavigationBar].
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double _desktopBreakpoint = 900;

  bool _isTextInputFocused() {
    final focusedWidget = FocusManager.instance.primaryFocus?.context?.widget;
    return focusedWidget is EditableText;
  }

  KeyEventResult _handleKeyEvent(RadioProvider provider, KeyEvent event) {
    if (event is! KeyDownEvent || _isTextInputFocused()) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space) {
      provider.togglePlayPause();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.keyM) {
      provider.toggleMute();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      provider.playNext();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      provider.playPrevious();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      provider.adjustVolume(0.05);
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      provider.adjustVolume(-0.05);
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.slash) {
      if (!provider.showSearch) {
        provider.toggleSearch();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        return Focus(
          autofocus: true,
          onKeyEvent: (_, event) => _handleKeyEvent(provider, event),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= _desktopBreakpoint) {
                return _DesktopWebShell(provider: provider);
              }
              return _buildMobileScaffold(context, provider);
            },
          ),
        );
      },
    );
  }

  Scaffold _buildMobileScaffold(BuildContext context, RadioProvider provider) {
    return Scaffold(
      backgroundColor: AppTheme.adaptiveBackground(context),
      drawer: const AppDrawer(),
      appBar: _buildAppBar(context, provider),
      body: Column(
        children: [
          _StatusBanners(provider: provider),

          // ── Search field (animated) ──────────────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: provider.showSearch
                ? _SearchBar(
                    query: provider.searchQuery,
                    onChanged: provider.setSearchQuery,
                    onClose: provider.toggleSearch,
                  )
                : const SizedBox.shrink(),
          ),

          // ── Main Content Area ────────────────────────────────────────
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildBody(provider),
            ),
          ),

          // ── Playback error banner ─────────────────────────────────────
          if (provider.errorMessage != null)
            _ErrorBanner(
              message: provider.errorMessage!,
              onDismiss: provider.clearError,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            _buildNavigationBar(context, provider),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, RadioProvider provider) {
    final titles = {
      AppScreen.all: 'Radiosender',
      AppScreen.top20: 'Top 20 Sender',
      AppScreen.favorites: 'Meine Favoriten',
      AppScreen.playlists: 'Meine Playlists',
    };

    return AppBar(
      backgroundColor: provider.currentScreenColor,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded, color: Colors.white),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(
        titles[provider.currentScreen] ?? 'Suisse Radio',
        style: GoogleFonts.inter(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 19,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              provider.showSearch ? Icons.search_off : Icons.search,
              key: ValueKey(provider.showSearch),
              color: Colors.white,
            ),
          ),
          onPressed: provider.toggleSearch,
          tooltip: 'Suchen',
        ),
        IconButton(
          icon: const Icon(Icons.file_download_outlined, color: Colors.white),
          tooltip: 'Stream Export Studio',
          onPressed: () => StreamExportDialog.show(context),
        ),
        if (provider.currentScreen == AppScreen.all)
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const EditStationScreen(),
                  fullscreenDialog: true,
                ),
              );
            },
            tooltip: 'Sender hinzufügen',
          ),
      ],
    );
  }

  Widget _buildNavigationBar(BuildContext context, RadioProvider provider) {
    final currentIndex = switch (provider.currentScreen) {
      AppScreen.all => 0,
      AppScreen.top20 => 1,
      AppScreen.favorites => 2,
      AppScreen.playlists => 3,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.black.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: provider.currentScreenColor.withValues(alpha: 0.15),
        height: 60,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              provider.setScreen(AppScreen.all);
              break;
            case 1:
              provider.setScreen(AppScreen.top20);
              break;
            case 2:
              provider.setScreen(AppScreen.favorites);
              break;
            case 3:
              provider.setScreen(AppScreen.playlists);
              break;
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.radio_outlined),
            selectedIcon: Icon(Icons.radio, color: provider.currentScreenColor),
            label: 'Sender',
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(
              Icons.local_fire_department,
              color: provider.currentScreenColor,
            ),
            label: 'Top 20',
          ),
          NavigationDestination(
            icon: const Icon(Icons.star_outline_rounded),
            selectedIcon: Icon(
              Icons.star_rounded,
              color: provider.currentScreenColor,
            ),
            label: 'Favoriten',
          ),
          NavigationDestination(
            icon: const Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(
              Icons.queue_music_rounded,
              color: provider.currentScreenColor,
            ),
            label: 'Playlists',
          ),
        ],
      ),
    );
  }
}

Widget _buildBody(RadioProvider provider) {
  switch (provider.currentScreen) {
    case AppScreen.all:
      return const AllStationsScreen(key: ValueKey('all'));
    case AppScreen.top20:
      return const Top20Screen(key: ValueKey('top20'));
    case AppScreen.favorites:
      return const FavoritesScreen(key: ValueKey('favorites'));
    case AppScreen.playlists:
      return const PlaylistsScreen(key: ValueKey('playlists'));
  }
}

// ── Desktop / Web Studio Shell ────────────────────────────────────────────────
class _DesktopWebShell extends StatefulWidget {
  final RadioProvider provider;

  const _DesktopWebShell({required this.provider});

  @override
  State<_DesktopWebShell> createState() => _DesktopWebShellState();
}

class _DesktopWebShellState extends State<_DesktopWebShell> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.provider.searchQuery);
  }

  @override
  void didUpdateWidget(covariant _DesktopWebShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.provider.searchQuery != _searchController.text) {
      _searchController.text = widget.provider.searchQuery;
      _searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: _searchController.text.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final accent = provider.currentScreenColor;
    final accentDark = provider.currentScreenColorDark;

    final screenTitles = {
      AppScreen.all: 'Alle Radiosender',
      AppScreen.top20: 'Top 20 Schweiz',
      AppScreen.favorites: 'Meine Favoriten',
      AppScreen.playlists: 'Meine Playlists',
    };

    final screenSubtitles = {
      AppScreen.all: '${provider.displayedStations.length} Schweizer Sender verfügbar',
      AppScreen.top20: 'Die beliebtesten Sender der Schweiz',
      AppScreen.favorites: '${provider.favorites.length} gespeicherte Lieblingssender',
      AppScreen.playlists: '${provider.playlists.length} eigene Sender-Playlists',
    };

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                // ── Left Navigation Sidebar ─────────────────────────────────
                Container(
                  width: 264,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right: BorderSide(color: AppTheme.divider, width: 1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 12,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Brand Header
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [accentDark, accent],
                          ),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.radio_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                Positioned(
                                  right: -5,
                                  bottom: -5,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: Colors.red[700],
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        '+',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Suisse Radio',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'WEB STUDIO',
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Navigation Items
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          children: [
                            _SidebarSectionLabel('ENTDECKEN'),
                            _SidebarItem(
                              icon: Icons.local_fire_department_rounded,
                              label: 'Top 20',
                              badge: '${provider.allStations.where((s) => s.isTop20).length}',
                              isSelected:
                                  provider.currentScreen == AppScreen.top20,
                              activeColor: provider.getScreenColor(AppScreen.top20),
                              onTap: () => provider.setScreen(AppScreen.top20),
                            ),
                            _SidebarItem(
                              icon: Icons.radio_rounded,
                              label: 'Alle Sender',
                              badge: '${provider.allStations.length}',
                              isSelected:
                                  provider.currentScreen == AppScreen.all,
                              activeColor: provider.getScreenColor(AppScreen.all),
                              onTap: () => provider.setScreen(AppScreen.all),
                            ),
                            _SidebarItem(
                              icon: Icons.star_rounded,
                              label: 'Favoriten',
                              badge: '${provider.favorites.length}',
                              isSelected:
                                  provider.currentScreen == AppScreen.favorites,
                              activeColor:
                                  provider.getScreenColor(AppScreen.favorites),
                              onTap: () =>
                                  provider.setScreen(AppScreen.favorites),
                            ),
                            _SidebarItem(
                              icon: Icons.queue_music_rounded,
                              label: 'Playlists',
                              badge: '${provider.playlists.length}',
                              isSelected:
                                  provider.currentScreen == AppScreen.playlists,
                              activeColor:
                                  provider.getScreenColor(AppScreen.playlists),
                              onTap: () =>
                                  provider.setScreen(AppScreen.playlists),
                            ),

                            const SizedBox(height: 16),
                            _SidebarSectionLabel('STUDIO & TOOLS'),
                            _SidebarItem(
                              icon: Icons.equalizer_rounded,
                              label: 'Equalizer',
                              badge: provider.isEqualizerEnabled ? 'AN' : null,
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EqualizerScreen(),
                                ),
                              ),
                            ),
                            _SidebarItem(
                              icon: Icons.bedtime_outlined,
                              label: 'Einschlaf-Timer',
                              badge: provider.isSleepTimerActive
                                  ? '${provider.sleepTimerRemaining.inMinutes + 1}m'
                                  : null,
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SleepTimerScreen(),
                                ),
                              ),
                            ),
                            _SidebarItem(
                              icon: Icons.file_download_outlined,
                              label: 'Stream Export Studio',
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => StreamExportDialog.show(context),
                            ),
                            _SidebarItem(
                              icon: Icons.settings_outlined,
                              label: 'Einstellungen',
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),
                            _SidebarSectionLabel('INFO'),
                            _SidebarItem(
                              icon: Icons.person_outline,
                              label: 'Über mich',
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AboutMeScreen(),
                                ),
                              ),
                            ),
                            _SidebarItem(
                              icon: Icons.menu_book_rounded,
                              label: 'Benutzerdokumentation',
                              isSelected: false,
                              activeColor: accent,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MarkdownScreen(
                                    title: 'Benutzerdokumentation',
                                    mdFileAssetPath:
                                        'assets/md/benutzerverwaltung.md',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom CTA: Add Station
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const EditStationScreen(),
                                  fullscreenDialog: true,
                                ),
                              );
                            },
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: Text(
                              'Sender hinzufügen',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Main Content Workspace ──────────────────────────────────
                Expanded(
                  child: Column(
                    children: [
                      // Top Studio Header
                      Container(
                        height: 76,
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            bottom: BorderSide(color: AppTheme.divider, width: 1),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Title + Subtitle
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  screenTitles[provider.currentScreen] ??
                                      'Suisse Radio',
                                  style: GoogleFonts.inter(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                Text(
                                  screenSubtitles[provider.currentScreen] ?? '',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(width: 28),

                            // Inline Search Bar
                            Expanded(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 460),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: provider.setSearchQuery,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: AppTheme.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Sender, Stadt oder Frequenz suchen…',
                                    hintStyle: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      color: AppTheme.textSecondary,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      color: accent,
                                      size: 20,
                                    ),
                                    suffixIcon: provider.searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                            ),
                                            onPressed: () {
                                              _searchController.clear();
                                              provider.setSearchQuery('');
                                            },
                                          )
                                        : null,
                                    filled: true,
                                    fillColor: AppTheme.background,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 0,
                                      horizontal: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: BorderSide(
                                        color: AppTheme.divider,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: BorderSide(
                                        color: AppTheme.divider,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: BorderSide(
                                        color: accent,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 14),

                            // Refresh stations button
                            Tooltip(
                              message: 'Senderliste aktualisieren',
                              child: IconButton.outlined(
                                onPressed: provider.loadingState ==
                                        LoadingState.loading
                                    ? null
                                    : () => provider.fetchStations(),
                                icon: provider.loadingState ==
                                        LoadingState.loading
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: accent,
                                        ),
                                      )
                                    : const Icon(Icons.refresh_rounded, size: 20),
                                style: IconButton.styleFrom(
                                  side: BorderSide(color: AppTheme.divider),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Stream Export Studio button
                            OutlinedButton.icon(
                              onPressed: () => StreamExportDialog.show(context),
                              icon: const Icon(
                                Icons.file_download_outlined,
                                size: 18,
                              ),
                              label: Text(
                                'Export',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Status / Offline / Error banners
                      _StatusBanners(provider: provider),

                      // Content area
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _buildBody(provider),
                        ),
                      ),

                      if (provider.errorMessage != null)
                        _ErrorBanner(
                          message: provider.errorMessage!,
                          onDismiss: provider.clearError,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Docked Full-Width Desktop Player Bar ─────────────────────────
          const DesktopPlayerBar(),
        ],
      ),
    );
  }
}

class _SidebarSectionLabel extends StatelessWidget {
  final String text;
  const _SidebarSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.textSecondary.withValues(alpha: 0.8),
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    this.badge,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: isSelected
            ? activeColor.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected ? activeColor : Colors.grey[700],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? activeColor : AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? activeColor
                          : AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Shared Status Banners ─────────────────────────────────────────────────────
class _StatusBanners extends StatelessWidget {
  final RadioProvider provider;
  const _StatusBanners({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (provider.loadingState == LoadingState.loading)
          Container(
            color: provider.currentScreenColor,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Sender werden geladen…',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        if (provider.loadingState == LoadingState.error)
          Container(
            color: Colors.orange[800],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              children: [
                const Icon(Icons.wifi_off, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Offline – lokale Sender werden angezeigt',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => provider.fetchStations(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Wiederholen',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Mobile Search Bar ─────────────────────────────────────────────────────────
class _SearchBar extends StatefulWidget {
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  const _SearchBar({
    required this.query,
    required this.onChanged,
    required this.onClose,
  });

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    return Container(
      color: provider.currentScreenColorDark,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: TextField(
        controller: _controller,
        autofocus: true,
        style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
        cursorColor: Colors.white,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: 'Sender oder Stadt suchen…',
          hintStyle: GoogleFonts.inter(color: Colors.white60, fontSize: 14.5),
          prefixIcon: const Icon(Icons.search, color: Colors.white70),
          suffixIcon: widget.query.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white70),
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }
}

// ── Error Banner ──────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red[700],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }
}
