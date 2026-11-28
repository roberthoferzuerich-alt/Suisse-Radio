import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/radio_station.dart';
import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import '../screens/edit_station_screen.dart';
import 'add_to_playlist_dialog.dart';
import 'equalizer_bars.dart';
import 'station_logo.dart';
import 'stream_export_dialog.dart';

/// A modern list tile card showing: [listener-badge] [logo + animated audio wave] [name/info] [favourite-star] [3-dots menu]
class StationListTile extends StatelessWidget {
  final RadioStation station;
  final bool showListenerCount;
  final VoidCallback? onLongPress;

  const StationListTile({
    super.key,
    required this.station,
    this.showListenerCount = true,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final isPlaying =
            provider.currentStation?.id == station.id && provider.isPlaying;
        final isLoading =
            provider.currentStation?.id == station.id && provider.isLoading;
        final isFav = provider.isFavorite(station.id);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
          decoration: BoxDecoration(
            color: isPlaying
                ? provider.currentScreenColor.withValues(alpha: 0.07)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isPlaying
                  ? provider.currentScreenColor.withValues(alpha: 0.35)
                  : const Color(0xFFECEFF5),
              width: isPlaying ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isPlaying ? 0.04 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => provider.playStation(station),
              onLongPress: onLongPress ??
                  () => AddToPlaylistBottomSheet.show(context, station),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    // ── Listener count badge ──────────────────────────────
                    if (showListenerCount) ...[
                      _ListenerBadge(
                        count: station.formattedListenerCount,
                        isActive: isPlaying,
                        activeColor: provider.currentScreenColor,
                      ),
                      const SizedBox(width: 8),
                    ],

                    // ── Station Logo with Equalizer / Loading overlay ─────
                    Stack(
                      children: [
                        StationLogo(station: station, size: 48),
                        if (isPlaying || isLoading)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const EqualizerBars(
                                        color: Colors.white,
                                        height: 16,
                                        barWidth: 2.5,
                                      ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(width: 10),

                    // ── Name + frequency/city + Live badge ─────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  station.name,
                                  style: GoogleFonts.inter(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: isPlaying
                                        ? provider.currentScreenColor
                                        : AppTheme.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isPlaying) ...[
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red[600],
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    'LIVE',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  station.frequency.isNotEmpty
                                      ? '${station.city.isNotEmpty ? station.city : 'Schweiz'} · ${station.frequency}'
                                      : (station.city.isNotEmpty ? station.city : 'Schweiz'),
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 4),

                    // ── Favourite star ────────────────────────────────────
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                          key: ValueKey(isFav),
                          color: isFav ? AppTheme.starActive : AppTheme.starInactive,
                          size: 24,
                        ),
                      ),
                      tooltip: isFav ? 'Aus Favoriten entfernen' : 'Zu Favoriten',
                      onPressed: () => provider.toggleFavorite(station.id),
                    ),

                    // ── 3-Dots Popup Menu ─────────────────────────────────
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                      icon: Icon(
                        Icons.more_vert,
                        color: Colors.grey[600],
                        size: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tooltip: 'Optionen',
                      onSelected: (val) {
                        if (val == 'playlist') {
                          AddToPlaylistBottomSheet.show(context, station);
                        } else if (val == 'export') {
                          StreamExportDialog.show(context, initialStations: [station]);
                        } else if (val == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditStationScreen(station: station),
                            ),
                          );
                        } else if (val == 'info') {
                          _showStationInfo(context, station);
                        } else if (val == 'check') {
                          _checkAndRepairStation(context, provider, station);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'playlist',
                          child: Row(
                            children: [
                              Icon(Icons.playlist_add, size: 20, color: Color(0xFF00897B)),
                              SizedBox(width: 10),
                              Text('Zu Playlist hinzufügen'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'export',
                          child: Row(
                            children: [
                              Icon(Icons.file_download_outlined, size: 20, color: Color(0xFF1565C0)),
                              SizedBox(width: 10),
                              Text('Stream exportieren (HQ)'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'check',
                          child: Row(
                            children: [
                              Icon(Icons.health_and_safety_outlined, size: 20, color: Colors.teal),
                              SizedBox(width: 10),
                              Text('Stream prüfen & reparieren'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 20),
                              SizedBox(width: 10),
                              Text('Sender bearbeiten'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'info',
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, size: 20),
                              SizedBox(width: 10),
                              Text('Stream-Info'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _checkAndRepairStation(
    BuildContext context,
    RadioProvider provider,
    RadioStation station,
  ) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Prüfe Stream für ${station.name}...'),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    final result = await provider.checkAndRepairStation(station);
    if (!context.mounted) return;

    if (result.wasUpdated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Neue funktionierende Stream-URL für ${station.name} gefunden und gespeichert!'),
          backgroundColor: Colors.green[700],
        ),
      );
    } else if (result.isWorking) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Stream für ${station.name} ist online (${result.latency.inMilliseconds}ms)'),
          backgroundColor: Colors.teal[700],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Stream aktuell nicht erreichbar: ${result.errorMessage ?? "Offline"}'),
          backgroundColor: Colors.orange[800],
        ),
      );
    }
  }

  void _showStationInfo(BuildContext context, RadioStation station) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            StationLogo(station: station, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                station.name,
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Ort / Region', station.city.isNotEmpty ? station.city : 'Schweiz'),
            _infoRow('Frequenz', station.frequency.isNotEmpty ? station.frequency : 'Online'),
            _infoRow('Hörer', station.formattedListenerCount),
            _infoRow('Stream URL', station.streamUrl, isUrl: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Schliessen'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool isUrl = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: isUrl ? AppTheme.primary : AppTheme.textPrimary,
            ),
            maxLines: isUrl ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Pill-shaped badge displaying the listener count with a modern style.
class _ListenerBadge extends StatelessWidget {
  final String count;
  final bool isActive;
  final Color activeColor;

  const _ListenerBadge({
    required this.count,
    required this.isActive,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 48,
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? activeColor : const Color(0xFFEEF2F8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: GoogleFonts.inter(
              color: isActive ? Colors.white : AppTheme.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Icon(
            Icons.headset,
            color: isActive ? Colors.white70 : AppTheme.textSecondary,
            size: 12,
          ),
        ],
      ),
    );
  }
}
