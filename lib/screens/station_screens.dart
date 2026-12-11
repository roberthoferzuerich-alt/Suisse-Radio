import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:suisse_radio/models/radio_station.dart';

import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import 'edit_station_screen.dart';
import '../widgets/station_grid_card.dart';
import '../widgets/station_list_tile.dart';
import '../widgets/station_logo.dart';

class AllStationsScreen extends StatelessWidget {
  const AllStationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final stations = provider.displayedStations;

        if (stations.isEmpty) {
          return _EmptyState(
            icon: Icons.radio_outlined,
            message: provider.searchQuery.isNotEmpty
                ? 'Kein Sender gefunden für "${provider.searchQuery}"'
                : 'Keine Sender verfügbar.',
          );
        }

        return _StationList(
          stations: stations,
          showListenerCount: false,
          showRecentBar: provider.searchQuery.isEmpty,
          showRegionFilter: true,
        );
      },
    );
  }
}

class Top20Screen extends StatelessWidget {
  const Top20Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final stations = provider.displayedStations;

        if (stations.isEmpty) {
          return _EmptyState(
            icon: Icons.emoji_events_outlined,
            message: provider.searchQuery.isNotEmpty
                ? 'Kein Sender gefunden für "${provider.searchQuery}"'
                : 'Keine Top-Sender verfügbar.',
          );
        }

        return _StationList(
          stations: stations,
          showListenerCount: true,
          showRecentBar: provider.searchQuery.isEmpty,
        );
      },
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final stations = provider.displayedStations;

        if (stations.isEmpty) {
          return _EmptyState(
            icon: Icons.star_outline_rounded,
            message: provider.searchQuery.isNotEmpty
                ? 'Kein Sender gefunden für "${provider.searchQuery}"'
                : 'Noch keine Favoriten gespeichert.\nTippe auf ★ um einen Sender zu deinen Favoriten hinzuzufügen.',
          );
        }

        return _StationList(
          stations: stations,
          showListenerCount: false,
          showRecentBar: provider.searchQuery.isEmpty,
          showRegionFilter: true,
        );
      },
    );
  }
}

/// A reusable widget to display radio stations as a responsive card grid on
/// desktop/web and as a list on mobile screens.
class _StationList extends StatelessWidget {
  final List<RadioStation> stations;
  final bool showListenerCount;
  final bool showRecentBar;
  final bool showRegionFilter;

  const _StationList({
    required this.stations,
    this.showListenerCount = false,
    this.showRecentBar = false,
    this.showRegionFilter = false,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final recent = showRecentBar ? provider.recentStations : const <RadioStation>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isGrid = width >= 740;
        final listWidget = isGrid
            ? GridView.builder(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: width >= 1400
                      ? 4
                      : width >= 1040
                          ? 3
                          : 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: 148,
                ),
                itemCount: stations.length,
                itemBuilder: (context, index) {
                  final station = stations[index];
                  return StationGridCard(
                    station: station,
                    showListenerCount: showListenerCount,
                    onLongPress: () => _showEditStationScreen(context, station),
                  );
                },
              )
            : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: stations.length,
                itemBuilder: (context, index) {
                  final station = stations[index];
                  return StationListTile(
                    station: station,
                    showListenerCount: showListenerCount,
                    onLongPress: () => _showEditStationScreen(context, station),
                  );
                },
              );

        if (recent.isEmpty && !showRegionFilter) return listWidget;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showRegionFilter) _RegionFilterBar(isDesktop: isGrid),
            if (recent.isNotEmpty)
              _RecentStationsBar(
                stations: recent,
                isDesktop: isGrid,
              ),
            Expanded(child: listWidget),
          ],
        );
      },
    );
  }
}

class _RegionFilterBar extends StatelessWidget {
  final bool isDesktop;

  const _RegionFilterBar({required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final accent = provider.currentScreenColor;
    final selected = provider.selectedRegion;
    final horizontalPad = isDesktop ? 24.0 : 14.0;
    final isDark = AppTheme.isDark(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(0, isDesktop ? 14 : 10, 0, 2),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          itemCount: SwissRegion.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final region = SwissRegion.values[index];
            final isSelected = selected == region;
            return ChoiceChip(
              label: Text(region.shortLabel),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: accent,
              backgroundColor:
                  isDark ? AppTheme.darkSurface : Colors.white,
              labelStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : AppTheme.adaptiveTextPrimary(context),
              ),
              side: BorderSide(
                color: isSelected
                    ? accent
                    : (isDark
                        ? AppTheme.darkDivider
                        : Colors.black.withValues(alpha: 0.1)),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: (_) => provider.setRegionFilter(region),
            );
          },
        ),
      ),
    );
  }
}

class _RecentStationsBar extends StatelessWidget {
  final List<RadioStation> stations;
  final bool isDesktop;

  const _RecentStationsBar({
    required this.stations,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final accent = provider.currentScreenColor;
    final horizontalPad = isDesktop ? 24.0 : 14.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(0, isDesktop ? 14 : 8, 0, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Row(
              children: [
                Icon(Icons.history_rounded, size: 15, color: accent),
                const SizedBox(width: 6),
                Text(
                  'Zuletzt gehört',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              itemCount: stations.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final station = stations[index];
                final isActive = provider.currentStation?.id == station.id;
                final isPlaying = isActive && provider.isPlaying;

                return Material(
                  color: isActive
                      ? accent.withValues(alpha: 0.16)
                      : AppTheme.adaptiveSurface(context),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => provider.playStation(station),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isActive
                              ? accent.withValues(alpha: 0.55)
                              : AppTheme.adaptiveDivider(context),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: StationLogo(station: station, size: 30),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 130),
                            child: Text(
                              station.name,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isActive
                                    ? accent
                                    : AppTheme.adaptiveTextPrimary(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isPlaying) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: Colors.red[600],
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

void _showEditStationScreen(BuildContext context, RadioStation station) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => EditStationScreen(station: station)),
  );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 44,
                color: AppTheme.primary.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
