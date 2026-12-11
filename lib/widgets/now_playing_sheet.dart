import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/app_theme.dart';
import '../screens/equalizer_screen.dart';
import 'sleep_timer.dart';
import 'add_to_playlist_dialog.dart';
import 'equalizer_bars.dart';
import 'station_logo.dart';
import 'stream_export_dialog.dart';

class NowPlayingSheet extends StatefulWidget {
  const NowPlayingSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NowPlayingSheet(),
    );
  }

  @override
  State<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

class _NowPlayingSheetState extends State<NowPlayingSheet> {
  final AudioPlayerService _audioService = AudioPlayerService();
  double _volume = 1.0;

  @override
  void initState() {
    super.initState();
    _volume = _audioService.player.volume;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final station = provider.currentStation;

    if (station == null) {
      return const SizedBox.shrink();
    }

    final isFav = provider.isFavorite(station.id);
    final isPlaying = provider.isPlaying;
    final isLoading = provider.isLoading;
    final accentColor = station.logoColor;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 25,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Top drag handle ──────────────────────────────────────
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 14, bottom: 8),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

            // ── Header row ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Column(
                    children: [
                      Text(
                        provider.activePlaylist != null
                            ? 'PLAYLIST: ${provider.activePlaylist!.name.toUpperCase()}'
                            : 'AKTUELLE WIEDERGABE',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.playlist_add_rounded, size: 26),
                    tooltip: 'Zu Playlist hinzufügen',
                    onPressed: () => AddToPlaylistBottomSheet.show(context, station),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // ── Station Artwork / Logo with colorful drop shadow ────
                    Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.45),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: StationLogo(station: station, size: 220),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Live indicator & equalizer visualizer ───────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isPlaying ? Colors.red[50] : Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPlaying ? Colors.red[300]! : Colors.grey[300]!,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: isPlaying ? Colors.red[600] : Colors.grey[400],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isPlaying ? 'LIVE STREAM' : 'PAUSIERT',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: isPlaying ? Colors.red[700] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isPlaying) ...[
                          const SizedBox(width: 14),
                          EqualizerBars(
                            color: accentColor,
                            height: 18,
                            barWidth: 3.5,
                            barCount: 5,
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 16),

                    // ── Station Name & Info ──────────────────────────────────
                    Text(
                      station.name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${station.frequency} · ${station.city}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    if (provider.currentTrackTitle != null) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: provider.currentTrackTitle!),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Songtitel kopiert: ${provider.currentTrackTitle!}',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.music_note_rounded,
                                size: 16,
                                color: accentColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  provider.currentTrackTitle!,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // ── Main Playback Controls (Prev, Play, Next) ────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Previous Station
                        IconButton(
                          iconSize: 42,
                          icon: const Icon(Icons.skip_previous_rounded),
                          color: AppTheme.textPrimary,
                          tooltip: 'Vorheriger Sender',
                          onPressed: provider.playPrevious,
                        ),

                        const SizedBox(width: 20),

                        // Play / Pause Glowing Button
                        GestureDetector(
                          onTap: provider.togglePlayPause,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  provider.currentScreenColor,
                                  provider.currentScreenColorDark,
                                ],
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: provider.currentScreenColor
                                      .withValues(alpha: 0.4),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Center(
                              child: isLoading
                                  ? const SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 3,
                                      ),
                                    )
                                  : Icon(
                                      isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 42,
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 20),

                        // Next Station
                        IconButton(
                          iconSize: 42,
                          icon: const Icon(Icons.skip_next_rounded),
                          color: AppTheme.textPrimary,
                          tooltip: 'Nächster Sender',
                          onPressed: provider.playNext,
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ── Volume Slider ────────────────────────────────────────
                    Row(
                      children: [
                        Icon(
                          _volume == 0
                              ? Icons.volume_off_rounded
                              : Icons.volume_down_rounded,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: provider.currentScreenColor,
                              inactiveTrackColor: Colors.grey[200],
                              thumbColor: provider.currentScreenColor,
                              overlayColor: provider.currentScreenColor
                                  .withValues(alpha: 0.12),
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 7,
                              ),
                            ),
                            child: Slider(
                              value: _volume,
                              min: 0.0,
                              max: 1.0,
                              onChanged: (val) {
                                setState(() => _volume = val);
                                _audioService.player.setVolume(val);
                              },
                            ),
                          ),
                        ),
                        Icon(
                          Icons.volume_up_rounded,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── Quick Tools Row (Fav, Sleep Timer, EQ) ───────────────
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _QuickToolButton(
                            icon: isFav
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            label: 'Favorit',
                            active: isFav,
                            activeColor: AppTheme.starActive,
                            onTap: () => provider.toggleFavorite(station.id),
                          ),
                          _QuickToolButton(
                            icon: Icons.timer_outlined,
                            label: provider.isSleepTimerActive
                                ? '${provider.sleepTimerRemaining.inMinutes + 1}m'
                                : 'Timer',
                            active: provider.isSleepTimerActive,
                            activeColor: provider.currentScreenColor,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SleepTimerScreen(),
                                ),
                              );
                            },
                          ),
                          _QuickToolButton(
                            icon: Icons.equalizer_rounded,
                            label: 'Equalizer',
                            active: provider.isEqualizerEnabled,
                            activeColor: provider.currentScreenColor,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EqualizerScreen(),
                                ),
                              );
                            },
                          ),
                          _QuickToolButton(
                            icon: Icons.file_download_outlined,
                            label: 'HQ Export',
                            active: false,
                            activeColor: provider.currentScreenColor,
                            onTap: () {
                              StreamExportDialog.show(
                                context,
                                initialStations: [station],
                              );
                            },
                          ),
                          _QuickToolButton(
                            icon: Icons.health_and_safety_outlined,
                            label: 'Stream-Check',
                            active: false,
                            activeColor: provider.currentScreenColor,
                            onTap: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Prüfe Stream für ${station.name}...'),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                              final res = await provider.checkAndRepairStation(station);
                              if (!context.mounted) return;
                              if (res.wasUpdated) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('✅ Stream für ${station.name} erneuert!'),
                                    backgroundColor: Colors.green[700],
                                  ),
                                );
                              } else if (res.isWorking) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('✅ Stream ist online (${res.latency.inMilliseconds}ms)'),
                                    backgroundColor: Colors.teal[700],
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('⚠️ Stream offline: ${res.errorMessage ?? "Nicht erreichbar"}'),
                                    backgroundColor: Colors.orange[800],
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _QuickToolButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active ? activeColor : AppTheme.textSecondary,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? activeColor : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
