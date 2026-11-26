import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

class MarkdownScreen extends StatelessWidget {
  final String title;
  final String mdFileAssetPath;

  const MarkdownScreen({
    super.key,
    required this.title,
    required this.mdFileAssetPath,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: FutureBuilder<String>(
        future: rootBundle.loadString(mdFileAssetPath),
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Dokumentation konnte nicht geladen werden.',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            );
          }

          return Markdown(
            data: snapshot.data!,
            selectable: true,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
              p: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AppTheme.textPrimary),
              h1: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              h2: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              h3: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              listBullet: GoogleFonts.inter(fontSize: 14.5),
              tableBody: GoogleFonts.inter(fontSize: 13),
              tableHead: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
              blockquoteDecoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border(left: BorderSide(color: AppTheme.primary, width: 4)),
              ),
            ),
          );
        },
      ),
    );
  }
}
