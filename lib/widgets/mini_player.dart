import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';
import 'equalizer_bars.dart';
import 'now_playing_sheet.dart';
import 'station_logo.dart';

/// Modern floating bottom mini-player bar with rounded corners, subtle drop shadow,
/// Previous/Next controls, animated equalizer wave, and tap to expand into full player sheet.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RadioProvider>(
      builder: (context, provider, _) {
        final station = provider.currentStation;
        if (station == null) {
          return const SizedBox.shrink();
        }

        final isPlaying = provider.isPlaying;
        final isLoading = provider.isLoading;
        final themeColor = provider.currentScreenColor;

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          height: 66,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                themeColor,
                provider.currentScreenColorDark,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: themeColor.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => NowPlayingSheet.show(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    // ── Station Logo with subtle glow ────────────────────
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: StationLogo(station: station, size: 44),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // ── Station Name & Subtitle + Dancing bars ───────────
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  station.name,
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isPlaying) ...[
                                const SizedBox(width: 6),
                                const EqualizerBars(
                                  color: Colors.white,
                                  height: 12,
                                  barWidth: 2.5,
                                  barCount: 3,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            provider.currentTrackTitle != null
                                ? '♪ ${provider.currentTrackTitle!}'
                                : (provider.activePlaylist != null
                                    ? 'Playlist: ${provider.activePlaylist!.name}'
                                    : '${station.frequency} · ${station.city}'),
                            style: GoogleFonts.inter(
                              color: provider.currentTrackTitle != null
                                  ? Colors.white
                                  : Colors.white70,
                              fontWeight: provider.currentTrackTitle != null
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // ── Previous button ──────────────────────────────────
                    IconButton(
                      icon: const Icon(
                        Icons.skip_previous_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      tooltip: 'Vorheriger Sender',
                      onPressed: provider.playPrevious,
                    ),

                    // ── Play / Pause circular button ─────────────────────
                    _PlayButton(
                      isPlaying: isPlaying,
                      isLoading: isLoading,
                      onTap: provider.togglePlayPause,
                    ),

                    // ── Next button ──────────────────────────────────────
                    IconButton(
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      tooltip: 'Nächster Sender',
                      onPressed: provider.playNext,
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
}

class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onTap;

  const _PlayButton({
    required this.isPlaying,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  ),
                )
              : Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey(isPlaying),
                  color: AppTheme.textPrimary,
                  size: 24,
                ),
        ),
      ),
    );
  }
}
