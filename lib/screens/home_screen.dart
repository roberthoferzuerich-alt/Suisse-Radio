import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'edit_station_screen.dart';
import 'playlist_screen.dart';
import '../widgets/mini_player.dart';
import '../widgets/stream_export_dialog.dart';
import 'station_screens.dart';

/// Main scaffold: AppBar + Drawer + content area + Floating MiniPlayer + Modern NavigationBar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: AppTheme.background,
          drawer: const AppDrawer(),
          appBar: _buildAppBar(context, provider),
          body: Column(
            children: [
              // ── API loading banner ─────────────────────────────────────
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

              // ── API error banner ───────────────────────────────────────
              if (provider.loadingState == LoadingState.error)
                Container(
                  color: Colors.orange[800],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.wifi_off,
                        color: Colors.white,
                        size: 16,
                      ),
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

              // ── Search field (animated) ──────────────────────────────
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

              // ── Main Content Area ────────────────────────────────────
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _buildBody(provider),
                ),
              ),

              // ── Playback error banner ─────────────────────────────────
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
      },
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

// ── Search Bar ────────────────────────────────────────────────────────────────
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
