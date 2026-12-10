import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:suisse_radio/models/radio_station.dart';

import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import 'edit_station_screen.dart';
import '../widgets/station_grid_card.dart';
import '../widgets/station_list_tile.dart';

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

        return _StationList(stations: stations, showListenerCount: false);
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

        return _StationList(stations: stations, showListenerCount: true);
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

        return _StationList(stations: stations, showListenerCount: false);
      },
    );
  }
}

/// A reusable widget to display radio stations as a responsive card grid on
/// desktop/web and as a list on mobile screens.
class _StationList extends StatelessWidget {
  final List<RadioStation> stations;
  final bool showListenerCount;

  const _StationList({required this.stations, this.showListenerCount = false});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 740) {
          final crossAxisCount = width >= 1400
              ? 4
              : width >= 1040
                  ? 3
                  : 2;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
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
          );
        }

        return ListView.builder(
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
      },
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
