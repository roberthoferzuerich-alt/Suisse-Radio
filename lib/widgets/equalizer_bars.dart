import 'package:flutter/material.dart';

/// Animated dancing equalizer bars to visually indicate active playback.
class EqualizerBars extends StatefulWidget {
  final Color color;
  final double height;
  final double barWidth;
  final int barCount;

  const EqualizerBars({
    super.key,
    this.color = Colors.white,
    this.height = 18,
    this.barWidth = 3,
    this.barCount = 4,
  });

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Pre-computed heights based on animation progress with phase offsets
        final heights = [
          0.3 + 0.7 * ((t * 1.0) % 1.0),
          0.9 - 0.7 * ((t * 0.8 + 0.2) % 1.0),
          0.4 + 0.6 * ((t * 1.2 + 0.4) % 1.0),
          0.7 - 0.5 * ((t * 0.9 + 0.1) % 1.0),
        ];

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(widget.barCount, (i) {
            final hFactor = heights[i % heights.length].clamp(0.2, 1.0);
            return Container(
              margin: EdgeInsets.symmetric(horizontal: widget.barWidth * 0.3),
              width: widget.barWidth,
              height: widget.height * hFactor,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(widget.barWidth / 2),
              ),
            );
          }),
        );
      },
    );
  }
}
