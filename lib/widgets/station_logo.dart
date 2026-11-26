import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/radio_station.dart';

/// Displays a station logo: network image (from API) with fallback to
/// a branded colored square with the station abbreviation.
class StationLogo extends StatelessWidget {
  final RadioStation station;
  final double size;

  const StationLogo({
    super.key,
    required this.station,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: station.logoUrl != null
            ? CachedNetworkImage(
                imageUrl: station.logoUrl!,
                fit: BoxFit.cover,
                placeholder: (context, url) => _ColorBox(station: station, size: size),
                errorWidget: (context, url, error) =>
                    _ColorBox(station: station, size: size),
              )
            : _ColorBox(station: station, size: size),
      ),
    );
  }
}

/// Fallback: colored box with abbreviation text.
class _ColorBox extends StatelessWidget {
  final RadioStation station;
  final double size;

  const _ColorBox({required this.station, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: station.logoColor,
        boxShadow: [
          BoxShadow(
            color: station.logoColor.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          station.logoText,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: _fontSize(station.logoText),
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
      ),
    );
  }

  double _fontSize(String text) {
    if (text.length <= 2) return size * 0.3;
    if (text.length <= 4) return size * 0.21;
    return size * 0.17;
  }
}
