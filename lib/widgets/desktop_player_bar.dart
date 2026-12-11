import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../screens/equalizer_screen.dart';
import '../theme/app_theme.dart';
import 'equalizer_bars.dart';
import 'now_playing_sheet.dart';
import 'sleep_timer.dart';
import 'station_logo.dart';

/// Docked full-width desktop / web player bar with transport controls,
/// live equalizer wave, volume slider, sleep timer & equalizer shortcuts.
class DesktopPlayerBar extends StatelessWidget {
  const DesktopPlayerBar({super.key});

  String _formatTimer(Duration d) {
    final mins = d.inMinutes;
    final secs = d.inSeconds.remainder(60);
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final station = provider.currentStation;
        final isPlaying = provider.isPlaying;
        final isLoading = provider.isLoading;
        final accent = provider.currentScreenColor;
        final accentDark = provider.currentScreenColorDark;

        return Container(
          height: 82,
          decoration: BoxDecoration(
            color: AppTheme.adaptiveSurface(context),
            border: Border(
              top: BorderSide(
                color: station != null
                    ? accent.withValues(alpha: 0.28)
                    : AppTheme.adaptiveDivider(context),
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              // ── Left: Station Info ────────────────────────────────────────
              Expanded(
                flex: 3,
                child: station == null
                    ? Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.radio_rounded,
                              color: accent.withValues(alpha: 0.6),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Suisse Radio Web Studio',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Wähle einen Schweizer Radiosender zum Starten',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => NowPlayingSheet.show(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 6,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (isPlaying ? accent : Colors.black)
                                          .withValues(alpha: 0.22),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: StationLogo(station: station, size: 52),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            station.name,
                                            style: GoogleFonts.inter(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.textPrimary,
                                              letterSpacing: -0.2,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isPlaying) ...[
                                          const SizedBox(width: 8),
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
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      provider.currentTrackTitle != null
                                          ? '♪ ${provider.currentTrackTitle!}'
                                          : (provider.activePlaylist != null
                                              ? 'Playlist: ${provider.activePlaylist!.name}'
                                              : '${station.city.isNotEmpty ? station.city : 'Schweiz'} · ${station.frequency.isNotEmpty ? station.frequency : 'Online'}'),
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight:
                                            provider.currentTrackTitle != null
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                        color:
                                            provider.currentTrackTitle != null
                                                ? accent
                                                : AppTheme.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: provider.isFavorite(station.id)
                                    ? 'Aus Favoriten entfernen'
                                    : 'Zu Favoriten hinzufügen',
                                icon: Icon(
                                  provider.isFavorite(station.id)
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: provider.isFavorite(station.id)
                                      ? AppTheme.starActive
                                      : AppTheme.starInactive,
                                  size: 24,
                                ),
                                onPressed: () =>
                                    provider.toggleFavorite(station.id),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),

              // ── Center: Transport Controls ────────────────────────────────
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded, size: 28),
                      color: station != null
                          ? AppTheme.textPrimary
                          : AppTheme.starInactive,
                      tooltip: 'Vorheriger Sender',
                      onPressed: station != null ? provider.playPrevious : null,
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: station != null ? provider.togglePlayPause : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: station != null
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [accent, accentDark],
                                  )
                                : null,
                            color: station == null ? Colors.grey[200] : null,
                            boxShadow: station != null
                                ? [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: station != null
                                        ? Colors.white
                                        : Colors.grey[500],
                                    size: 30,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded, size: 28),
                      color: station != null
                          ? AppTheme.textPrimary
                          : AppTheme.starInactive,
                      tooltip: 'Nächster Sender',
                      onPressed: station != null ? provider.playNext : null,
                    ),
                    if (station != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.stop_rounded, size: 22),
                        color: AppTheme.textSecondary,
                        tooltip: 'Wiedergabe stoppen',
                        onPressed: provider.stopRadio,
                      ),
                    ],
                    if (isPlaying) ...[
                      const SizedBox(width: 10),
                      EqualizerBars(
                        color: accent,
                        height: 18,
                        barWidth: 3,
                        barCount: 4,
                      ),
                    ],
                  ],
                ),
              ),

              // ── Right: Volume & Quick Tools ───────────────────────────────
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Sleep timer shortcut
                    _ToolPill(
                      icon: Icons.bedtime_outlined,
                      label: provider.isSleepTimerActive
                          ? _formatTimer(provider.sleepTimerRemaining)
                          : null,
                      tooltip: 'Einschlaf-Timer',
                      isActive: provider.isSleepTimerActive,
                      activeColor: accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SleepTimerScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Equalizer shortcut
                    _ToolPill(
                      icon: Icons.equalizer_rounded,
                      label: provider.isEqualizerEnabled ? 'EQ' : null,
                      tooltip: provider.isEqualizerEnabled
                          ? 'Equalizer (${provider.activeEqualizerPreset.displayName})'
                          : 'Equalizer',
                      isActive: provider.isEqualizerEnabled,
                      activeColor: accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EqualizerScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Volume mute button + slider
                    IconButton(
                      icon: Icon(
                        provider.isMuted
                            ? Icons.volume_off_rounded
                            : provider.volume < 0.5
                                ? Icons.volume_down_rounded
                                : Icons.volume_up_rounded,
                        size: 22,
                      ),
                      color: AppTheme.textSecondary,
                      tooltip: provider.isMuted ? 'Ton einschalten' : 'Stumm',
                      onPressed: provider.toggleMute,
                    ),
                    SizedBox(
                      width: 110,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                        ),
                        child: Slider(
                          value: provider.volume,
                          min: 0.0,
                          max: 1.0,
                          activeColor: accent,
                          inactiveColor: accent.withValues(alpha: 0.18),
                          onChanged: provider.setVolume,
                        ),
                      ),
                    ),

                    if (station != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.open_in_full_rounded, size: 19),
                        color: AppTheme.textSecondary,
                        tooltip: 'Vollbild-Player öffnen',
                        onPressed: () => NowPlayingSheet.show(context),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToolPill extends StatelessWidget {
  final IconData icon;
  final String? label;
  final String tooltip;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _ToolPill({
    required this.icon,
    this.label,
    required this.tooltip,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: label != null ? 10 : 8,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? activeColor.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: isActive
                ? Border.all(color: activeColor.withValues(alpha: 0.3))
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isActive ? activeColor : AppTheme.textSecondary,
              ),
              if (label != null) ...[
                const SizedBox(width: 5),
                Text(
                  label!,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
