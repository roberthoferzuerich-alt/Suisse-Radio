import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/radio_station.dart';
import '../providers/radio_provider.dart';
import '../screens/edit_station_screen.dart';
import '../theme/app_theme.dart';
import 'add_to_playlist_dialog.dart';
import 'equalizer_bars.dart';
import 'station_logo.dart';
import 'stream_export_dialog.dart';

/// Hoverable modern station card for Web / Desktop multi-column grid view.
/// Exposes the exact same actions as [StationListTile] (play, favorite, playlist,
/// HQ stream export, stream check & repair, edit, stream info).
class StationGridCard extends StatefulWidget {
  final RadioStation station;
  final bool showListenerCount;
  final VoidCallback? onLongPress;

  const StationGridCard({
    super.key,
    required this.station,
    this.showListenerCount = false,
    this.onLongPress,
  });

  @override
  State<StationGridCard> createState() => _StationGridCardState();
}

class _StationGridCardState extends State<StationGridCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final station = widget.station;

    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final isPlaying =
            provider.currentStation?.id == station.id && provider.isPlaying;
        final isLoading =
            provider.currentStation?.id == station.id && provider.isLoading;
        final isFav = provider.isFavorite(station.id);
        final accent = provider.currentScreenColor;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: isPlaying
                  ? accent.withValues(alpha: 0.06)
                  : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPlaying
                    ? accent.withValues(alpha: 0.55)
                    : _isHovered
                        ? accent.withValues(alpha: 0.35)
                        : const Color(0xFFE7ECF3),
                width: isPlaying ? 1.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isPlaying || _isHovered ? accent : Colors.black)
                      .withValues(alpha: isPlaying ? 0.12 : _isHovered ? 0.09 : 0.03),
                  blurRadius: _isHovered || isPlaying ? 18 : 8,
                  offset: Offset(0, _isHovered ? 6 : 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => provider.playStation(station),
                onLongPress: widget.onLongPress ??
                    () => AddToPlaylistBottomSheet.show(context, station),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Top Row: Logo + Badges + Actions ──────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              StationLogo(station: station, size: 54),
                              if (isPlaying || isLoading)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.48),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: isLoading
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.2,
                                              ),
                                            )
                                          : const EqualizerBars(
                                              color: Colors.white,
                                              height: 18,
                                              barWidth: 2.8,
                                            ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          if (widget.showListenerCount)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isPlaying
                                    ? accent
                                    : const Color(0xFFEEF2F8),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.headset,
                                    size: 12,
                                    color: isPlaying
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    station.formattedListenerCount,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isPlaying
                                          ? Colors.white
                                          : AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(width: 2),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              isFav
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: isFav
                                  ? AppTheme.starActive
                                  : AppTheme.starInactive,
                              size: 22,
                            ),
                            tooltip: isFav
                                ? 'Aus Favoriten entfernen'
                                : 'Zu Favoriten',
                            onPressed: () => provider.toggleFavorite(station.id),
                          ),
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              Icons.more_vert,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            tooltip: 'Optionen',
                            onSelected: (val) =>
                                _handleMenuAction(context, provider, val),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'playlist',
                                child: Row(
                                  children: [
                                    Icon(Icons.playlist_add,
                                        size: 20, color: Color(0xFF00897B)),
                                    SizedBox(width: 10),
                                    Text('Zu Playlist hinzufügen'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'export',
                                child: Row(
                                  children: [
                                    Icon(Icons.file_download_outlined,
                                        size: 20, color: Color(0xFF1565C0)),
                                    SizedBox(width: 10),
                                    Text('Stream exportieren (HQ)'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'check',
                                child: Row(
                                  children: [
                                    Icon(Icons.health_and_safety_outlined,
                                        size: 20, color: Colors.teal),
                                    SizedBox(width: 10),
                                    Text('Stream prüfen & reparieren'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 20),
                                    SizedBox(width: 10),
                                    Text('Sender bearbeiten'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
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

                      const Spacer(),

                      // ── Station Title + Live Badge ────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              station.name,
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isPlaying ? accent : AppTheme.textPrimary,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isPlaying) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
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
                      const SizedBox(height: 4),

                      // ── City / Frequency + Hover Play Button ─────────────
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              station.frequency.isNotEmpty
                                  ? '${station.city.isNotEmpty ? station.city : 'Schweiz'} · ${station.frequency}'
                                  : (station.city.isNotEmpty
                                      ? station.city
                                      : 'Schweiz'),
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 160),
                            opacity: (_isHovered || isPlaying) ? 1.0 : 0.0,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleMenuAction(
    BuildContext context,
    RadioProvider provider,
    String val,
  ) {
    final station = widget.station;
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
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Prüfe Stream für ${station.name}...')),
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
          content: Text(
            '✅ Neue funktionierende Stream-URL für ${station.name} gefunden und gespeichert!',
          ),
          backgroundColor: Colors.green[700],
        ),
      );
    } else if (result.isWorking) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Stream für ${station.name} ist online (${result.latency.inMilliseconds}ms)',
          ),
          backgroundColor: Colors.teal[700],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '⚠️ Stream aktuell nicht erreichbar: ${result.errorMessage ?? "Offline"}',
          ),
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
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow(
              'Ort / Region',
              station.city.isNotEmpty ? station.city : 'Schweiz',
            ),
            _infoRow(
              'Frequenz',
              station.frequency.isNotEmpty ? station.frequency : 'Online',
            ),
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
