import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/radio_provider.dart';
import '../widgets/equalizer_bars.dart';

/// Modern Hi-Fi Audio Studio Equalizer screen with interactive frequency
/// response curve, live spectrum backdrop, visual preset cards, and vertical
/// mixing-console faders.
class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spectrumController;

  @override
  void initState() {
    super.initState();
    _spectrumController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _spectrumController.dispose();
    super.dispose();
  }

  IconData _presetIcon(EqualizerPreset preset) {
    switch (preset) {
      case EqualizerPreset.flat:
        return Icons.horizontal_rule_rounded;
      case EqualizerPreset.speech:
        return Icons.mic_rounded;
      case EqualizerPreset.bassBoost:
        return Icons.speaker_rounded;
      case EqualizerPreset.trebleBoost:
        return Icons.auto_awesome_rounded;
      case EqualizerPreset.popRock:
        return Icons.music_note_rounded;
      case EqualizerPreset.custom:
        return Icons.tune_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final isEnabled = provider.isEqualizerEnabled;
    final activePreset = provider.activeEqualizerPreset;
    final bands = provider.equalizerBands;
    final accent = provider.currentScreenColor;
    final isPlaying = provider.isPlaying;
    final currentStation = provider.currentStation;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.graphic_eq_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Audio Equalizer',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    currentStation != null
                        ? '${currentStation.name} • 5-Band Studio'
                        : '5-Band Klangstudio',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.white60,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Zurücksetzen',
            icon: const Icon(Icons.restart_alt_rounded, color: Colors.white70),
            onPressed: () {
              provider.resetEqualizer();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Equalizer auf Standard zurückgesetzt'),
                  backgroundColor: const Color(0xFF1E293B),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 1. Master Power & Live Status Console ─────────────────
                  _buildMasterConsole(
                    isEnabled: isEnabled,
                    isPlaying: isPlaying,
                    accent: accent,
                    activePreset: activePreset,
                    stationName: currentStation?.name,
                    onToggle: (v) => provider.setEqualizerEnabled(v),
                  ),

                  const SizedBox(height: 16),

                  // ── 2. Interactive Frequency Response Graph ───────────────
                  _buildFrequencyCurveCard(
                    bands: bands,
                    isEnabled: isEnabled,
                    isPlaying: isPlaying,
                    accent: accent,
                    activePreset: activePreset,
                  ),

                  const SizedBox(height: 16),

                  // ── 3. Vertical Mixing-Console 5-Band Fader Rack ──────────
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: isEnabled ? 1.0 : 0.62,
                    child: _buildVerticalFaderRack(
                      context: context,
                      bands: bands,
                      accent: accent,
                      isEnabled: isEnabled,
                      onBandChanged: (index, val) {
                        if (!isEnabled) {
                          provider.setEqualizerEnabled(true);
                        }
                        provider.setEqualizerBandGain(index, val);
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── 4. Visual Klangprofil (Presets) Grid ──────────────────
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: isEnabled ? 1.0 : 0.62,
                    child: _buildPresetsCard(
                      activePreset: activePreset,
                      accent: accent,
                      onSelect: (preset) {
                        if (!isEnabled) {
                          provider.setEqualizerEnabled(true);
                        }
                        provider.setEqualizerPreset(preset);
                      },
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ── 5. Bottom Quick Actions ───────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isEnabled
                              ? () => provider.setEqualizerPreset(
                                  EqualizerPreset.flat,
                                )
                              : null,
                          icon: const Icon(Icons.linear_scale_rounded, size: 18),
                          label: Text(
                            'Flat (0 dB)',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            disabledForegroundColor: Colors.white30,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                            backgroundColor: const Color(0xFF131C31),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => provider.resetEqualizer(),
                          icon: const Icon(Icons.restore_rounded, size: 18),
                          label: Text(
                            'Zurücksetzen',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent.withValues(alpha: 0.2),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            side: BorderSide(
                              color: accent.withValues(alpha: 0.5),
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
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
  }

  Widget _buildMasterConsole({
    required bool isEnabled,
    required bool isPlaying,
    required Color accent,
    required EqualizerPreset activePreset,
    required String? stationName,
    required ValueChanged<bool> onToggle,
  }) {
    final glowColor = isEnabled ? accent : Colors.blueGrey;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isEnabled
              ? [
                  const Color(0xFF162038),
                  Color.lerp(const Color(0xFF162038), accent, 0.22)!,
                ]
              : [const Color(0xFF121A2C), const Color(0xFF151E33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isEnabled
              ? accent.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.08),
          width: 1.2,
        ),
        boxShadow: isEnabled
            ? [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          // Power Button Glow Indicator
          GestureDetector(
            onTap: () => onToggle(!isEnabled),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isEnabled
                    ? accent.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.06),
                border: Border.all(
                  color: isEnabled ? accent : Colors.white24,
                  width: 1.8,
                ),
                boxShadow: isEnabled
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.45),
                          blurRadius: 16,
                        ),
                      ]
                    : const [],
              ),
              child: Icon(
                Icons.power_settings_new_rounded,
                color: isEnabled ? Colors.white : Colors.white54,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Klangprozessor',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isEnabled
                            ? const Color(0xFF10B981).withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isEnabled
                              ? const Color(0xFF10B981).withValues(alpha: 0.6)
                              : Colors.white24,
                        ),
                      ),
                      child: Text(
                        isEnabled ? 'AKTIV' : 'BYPASS',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: isEnabled
                              ? const Color(0xFF34D399)
                              : Colors.white54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (isPlaying && isEnabled) ...[
                      EqualizerBars(
                        color: accent,
                        height: 12,
                        barWidth: 2.2,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        isEnabled
                            ? 'Profil: ${activePreset.displayName}'
                            : 'Aktivieren für individuelle Klangregelung',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: Colors.white70,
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
          Switch(
            value: isEnabled,
            activeThumbColor: Colors.white,
            activeTrackColor: accent,
            inactiveThumbColor: Colors.white60,
            inactiveTrackColor: Colors.white12,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }

  Widget _buildFrequencyCurveCard({
    required List<double> bands,
    required bool isEnabled,
    required bool isPlaying,
    required Color accent,
    required EqualizerPreset activePreset,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF11192C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.show_chart_rounded,
                size: 18,
                color: isEnabled ? accent : Colors.white38,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Frequenzgang-Kurve',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  activePreset.displayName,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isEnabled ? Colors.white : Colors.white54,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 156,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _spectrumController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _FrequencyCurvePainter(
                    bands: bands,
                    accentColor: isEnabled ? accent : Colors.blueGrey,
                    isEnabled: isEnabled,
                    isPlaying: isPlaying,
                    phase: _spectrumController.value * 2 * math.pi,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: RadioProvider.equalizerFrequencies
                .map(
                  (f) => Text(
                    f,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white54,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalFaderRack({
    required BuildContext context,
    required List<double> bands,
    required Color accent,
    required bool isEnabled,
    required void Function(int index, double value) onBandChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF11192C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.tune_rounded, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    '5-Band Mischpult',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Text(
                'Tippe dB für 0.0',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left dB scale reference
              SizedBox(
                width: 28,
                height: 196,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '+12',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        color: Colors.white38,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '+6',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        color: Colors.white30,
                      ),
                    ),
                    Text(
                      '0',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: Colors.white60,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '-6',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        color: Colors.white30,
                      ),
                    ),
                    Text(
                      '-12',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        color: Colors.white38,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // 5 vertical fader columns
              ...List.generate(5, (index) {
                final freq = RadioProvider.equalizerFrequencies[index];
                final label = RadioProvider.equalizerBandLabels[index];
                final dbValue =
                    (index < bands.length ? bands[index] : 0.0).clamp(-12.0, 12.0);
                final isPositive = dbValue > 0.05;
                final isNegative = dbValue < -0.05;
                final badgeColor = isPositive
                    ? accent
                    : (isNegative ? const Color(0xFFF59E0B) : Colors.white24);

                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Digital dB pill (tap to reset band to 0 dB)
                      GestureDetector(
                        onTap: () => onBandChanged(index, 0.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(
                              alpha: (isPositive || isNegative) ? 0.22 : 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: badgeColor.withValues(
                                alpha: (isPositive || isNegative) ? 0.65 : 0.2,
                              ),
                            ),
                          ),
                          child: Text(
                            '${dbValue >= 0 ? '+' : ''}${dbValue.toStringAsFixed(1)}',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: (isPositive || isNegative)
                                  ? Colors.white
                                  : Colors.white60,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Interactive Vertical Studio Fader (wins vertical drag over ScrollView)
                      _VerticalStudioFader(
                        key: ValueKey('eq_fader_$index'),
                        value: dbValue,
                        min: -12.0,
                        max: 12.0,
                        height: 196,
                        accentColor: accent,
                        isEnabled: isEnabled,
                        onChanged: (val) => onBandChanged(index, val),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        freq,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          color: Colors.white54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPresetsCard({
    required EqualizerPreset activePreset,
    required Color accent,
    required ValueChanged<EqualizerPreset> onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF11192C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_fix_high_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                'Klangprofile (Presets)',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 560 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: EqualizerPreset.values.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.25,
                ),
                itemBuilder: (context, i) {
                  final preset = EqualizerPreset.values[i];
                  final isSelected = activePreset == preset;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelect(preset),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accent.withValues(alpha: 0.22)
                            : const Color(0xFF17223B),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? accent
                              : Colors.white.withValues(alpha: 0.08),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accent
                                  : Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _presetIcon(preset),
                              size: 17,
                              color: isSelected ? Colors.white : Colors.white70,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  preset.displayName,
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                SizedBox(
                                  height: 14,
                                  width: double.infinity,
                                  child: CustomPaint(
                                    painter: _MiniPresetCurvePainter(
                                      values: preset.bandValues,
                                      color: isSelected
                                          ? Colors.white
                                          : accent.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Draws the interactive Hi-Fi frequency response curve with dB grid,
/// glowing spline fill, control nodes, and subtle live spectrum bars.
class _FrequencyCurvePainter extends CustomPainter {
  final List<double> bands;
  final Color accentColor;
  final bool isEnabled;
  final bool isPlaying;
  final double phase;

  _FrequencyCurvePainter({
    required this.bands,
    required this.accentColor,
    required this.isEnabled,
    required this.isPlaying,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padY = 14.0;
    final usableH = h - padY * 2;
    final midY = h / 2;

    // 1. Background subtle grid lines (+12, +6, 0, -6, -12 dB)
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final y = padY + (usableH * i / 4);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Center 0 dB highlight line
    final zeroPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, midY), Offset(w, midY), zeroPaint);

    // Vertical band guides
    final count = bands.length;
    if (count < 2) return;

    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final x = (w / (count - 1)) * i;
      final normalized = (bands[i].clamp(-12.0, 12.0) + 12.0) / 24.0;
      final y = padY + usableH * (1.0 - normalized);
      points.add(Offset(x, y));
      canvas.drawLine(Offset(x, padY), Offset(x, h - padY), gridPaint);
    }

    // 2. Subtle animated live spectrum bars in background
    const barCount = 28;
    final barW = (w / barCount) * 0.55;
    for (int i = 0; i < barCount; i++) {
      final t = i / (barCount - 1);
      final bandPos = t * (count - 1);
      final bIdx = bandPos.floor().clamp(0, count - 2);
      final frac = bandPos - bIdx;
      final interpDb =
          bands[bIdx] * (1 - frac) + bands[bIdx + 1] * frac;
      final baseFactor = ((interpDb + 12.0) / 24.0).clamp(0.15, 1.0);

      final wave = (isEnabled && isPlaying)
          ? (0.55 +
              0.45 *
                  math.sin(phase * 2.0 + i * 0.65) *
                  math.cos(phase + i * 0.35))
          : 0.22;

      final barHeight = usableH * 0.72 * baseFactor * wave;
      final x = (w / barCount) * i + (w / barCount - barW) / 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, h - padY - barHeight, barW, barHeight),
        const Radius.circular(3),
      );
      final barPaint = Paint()
        ..color = accentColor.withValues(alpha: isEnabled ? 0.16 : 0.06);
      canvas.drawRRect(rect, barPaint);
    }

    // 3. Smooth cubic spline path through the 5 band points
    final curvePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final cpX = (p0.dx + p1.dx) / 2;
      curvePath.cubicTo(cpX, p0.dy, cpX, p1.dy, p1.dx, p1.dy);
    }

    // 4. Gradient area fill below curve
    final fillPath = Path.from(curvePath)
      ..lineTo(points.last.dx, h - padY)
      ..lineTo(points.first.dx, h - padY)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: isEnabled ? 0.36 : 0.12),
          accentColor.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(0, padY, w, usableH));
    canvas.drawPath(fillPath, fillPaint);

    // 5. Glowing curve stroke
    if (isEnabled) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawPath(curvePath, glowPaint);
    }

    final strokePaint = Paint()
      ..color = isEnabled ? accentColor : Colors.white38
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(curvePath, strokePaint);

    // 6. Control nodes at each band frequency
    for (final pt in points) {
      if (isEnabled) {
        canvas.drawCircle(
          pt,
          8,
          Paint()..color = accentColor.withValues(alpha: 0.28),
        );
      }
      canvas.drawCircle(
        pt,
        4.5,
        Paint()..color = isEnabled ? Colors.white : Colors.white54,
      );
      canvas.drawCircle(
        pt,
        2.2,
        Paint()..color = isEnabled ? accentColor : const Color(0xFF11192C),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FrequencyCurvePainter oldDelegate) {
    return oldDelegate.bands != bands ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.phase != phase;
  }
}

/// Miniature sparkline preview of a preset's frequency curve.
class _MiniPresetCurvePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _MiniPresetCurvePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = (size.width / (values.length - 1)) * i;
      final norm = (values[i].clamp(-8.0, 8.0) + 8.0) / 16.0;
      final y = size.height * (1.0 - norm);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = (size.width / (values.length - 1)) * (i - 1);
        final prevNorm = (values[i - 1].clamp(-8.0, 8.0) + 8.0) / 16.0;
        final prevY = size.height * (1.0 - prevNorm);
        final cpX = (prevX + x) / 2;
        path.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MiniPresetCurvePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.values != values;
  }
}

/// Custom interactive vertical studio fader that reliably handles touch & mouse
/// vertical drags inside a scrollable page without losing to ScrollView.
class _VerticalStudioFader extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final double height;
  final Color accentColor;
  final bool isEnabled;
  final ValueChanged<double> onChanged;

  const _VerticalStudioFader({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.height,
    required this.accentColor,
    required this.isEnabled,
    required this.onChanged,
  });

  @override
  State<_VerticalStudioFader> createState() => _VerticalStudioFaderState();
}

class _VerticalStudioFaderState extends State<_VerticalStudioFader> {
  bool _isDragging = false;

  static const double _thumbHeight = 22.0;
  static const double _padY = 12.0;

  void _updateFromLocalY(double localY) {
    final trackHeight = widget.height - _padY * 2;
    final clampedY = (localY - _padY).clamp(0.0, trackHeight);
    final t = 1.0 - (clampedY / trackHeight);
    final raw = widget.min + t * (widget.max - widget.min);
    // Snap to 0.5 dB steps for clean precision
    final snapped = (raw * 2).round() / 2.0;
    widget.onChanged(snapped.clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) {
    final trackHeight = widget.height - _padY * 2;
    final norm =
        ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
    final thumbCenterY = _padY + trackHeight * (1.0 - norm);
    final midY = _padY + trackHeight / 2;

    final isBoost = widget.value > 0.05;
    final isCut = widget.value < -0.05;
    final activeColor = isBoost
        ? widget.accentColor
        : (isCut ? const Color(0xFFF59E0B) : Colors.white38);

    final fillTop = math.min(thumbCenterY, midY);
    final fillHeight = (thumbCenterY - midY).abs();

    return MouseRegion(
      cursor: _isDragging
          ? SystemMouseCursors.grabbing
          : SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _updateFromLocalY(details.localPosition.dy),
        onVerticalDragStart: (details) {
          setState(() => _isDragging = true);
          _updateFromLocalY(details.localPosition.dy);
        },
        onVerticalDragUpdate: (details) {
          _updateFromLocalY(details.localPosition.dy);
        },
        onVerticalDragEnd: (_) => setState(() => _isDragging = false),
        onVerticalDragCancel: () => setState(() => _isDragging = false),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle vertical groove
              Positioned(
                top: _padY,
                bottom: _padY,
                child: Container(
                  width: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0F1E),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.09),
                    ),
                  ),
                ),
              ),
              // Center 0 dB tick mark
              Positioned(
                top: midY - 0.75,
                child: Container(
                  width: 28,
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
              // Bipolar active level bar from 0 dB center to thumb
              if (fillHeight > 1)
                Positioned(
                  top: fillTop,
                  height: fillHeight,
                  child: Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: activeColor,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: widget.isEnabled
                          ? [
                              BoxShadow(
                                color: activeColor.withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ]
                          : const [],
                    ),
                  ),
                ),
              // Studio Fader Cap / Thumb
              Positioned(
                top: thumbCenterY - _thumbHeight / 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  width: _isDragging ? 34 : 30,
                  height: _thumbHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isDragging
                          ? [Colors.white, const Color(0xFFE2E8F0)]
                          : [const Color(0xFFF8FAFC), const Color(0xFFCBD5E1)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: _isDragging
                          ? widget.accentColor
                          : Colors.white.withValues(alpha: 0.4),
                      width: _isDragging ? 1.8 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isDragging ? widget.accentColor : Colors.black)
                            .withValues(alpha: _isDragging ? 0.5 : 0.45),
                        blurRadius: _isDragging ? 14 : 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 16,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: (isBoost || isCut)
                            ? activeColor
                            : const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
