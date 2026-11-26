import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/radio_station.dart';
import '../models/stream_export_format.dart';
import '../providers/radio_provider.dart';
import '../services/stream_export_service.dart';
import '../theme/app_theme.dart';
import 'station_logo.dart';

class StreamExportDialog extends StatefulWidget {
  final List<RadioStation>? initialStations;
  final String? defaultPlaylistTitle;

  const StreamExportDialog({
    super.key,
    this.initialStations,
    this.defaultPlaylistTitle,
  });

  static Future<void> show(
    BuildContext context, {
    List<RadioStation>? initialStations,
    String? defaultPlaylistTitle,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StreamExportDialog(
        initialStations: initialStations,
        defaultPlaylistTitle: defaultPlaylistTitle,
      ),
    );
  }

  @override
  State<StreamExportDialog> createState() => _StreamExportDialogState();
}

class _StreamExportDialogState extends State<StreamExportDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StreamExportService _exportService = StreamExportService();

  late Set<String> _selectedStationIds;
  AudioExportFormat _selectedFormat = AudioExportFormat.mp3High;
  int _captureDurationSeconds = 30;
  String _searchQuery = '';

  bool _isExporting = false;
  double _exportProgress = 0.0;
  String _currentProcessingItem = '';
  int _bytesTransferred = 0;
  ExportResult? _exportResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    if (widget.initialStations != null && widget.initialStations!.isNotEmpty) {
      _selectedStationIds = widget.initialStations!.map((s) => s.id).toSet();
    } else {
      _selectedStationIds = {};
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final allStations = provider.allStations;

    // Initialize with first station if empty and no initial stations provided
    if (_selectedStationIds.isEmpty && allStations.isNotEmpty && widget.initialStations == null) {
      if (provider.currentStation != null) {
        _selectedStationIds = {provider.currentStation!.id};
      } else {
        _selectedStationIds = {allStations.first.id};
      }
    }

    final filteredStations = _searchQuery.isEmpty
        ? allStations
        : allStations
            .where((s) =>
                s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.city.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              // ── Gradient Header ─────────────────────────────────────────
              _buildHeader(context, provider),

              // ── Tab Bar ─────────────────────────────────────────────────
              if (!_isExporting && _exportResult == null)
                Container(
                  color: AppTheme.background,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: provider.currentScreenColor,
                    unselectedLabelColor: AppTheme.textSecondary,
                    indicatorColor: provider.currentScreenColor,
                    indicatorWeight: 3,
                    labelStyle: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.queue_music_rounded, size: 20),
                        text: 'Titel auswählen (${_selectedStationIds.length})',
                      ),
                      const Tab(
                        icon: Icon(Icons.tune_rounded, size: 20),
                        text: 'Format & Qualität',
                      ),
                    ],
                  ),
                ),

              // ── Body content ────────────────────────────────────────────
              Expanded(
                child: _isExporting
                    ? _buildExportingProgressView(provider)
                    : _exportResult != null
                        ? _buildExportResultView(provider)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildStationSelectionTab(filteredStations, provider),
                              _buildFormatSettingsTab(provider),
                            ],
                          ),
              ),

              // ── Bottom Action Footer ─────────────────────────────────────
              if (!_isExporting && _exportResult == null)
                _buildFooter(context, provider, allStations),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, RadioProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            provider.currentScreenColor,
            provider.currentScreenColorDark,
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stream Export Studio',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Einzelne oder mehrere Musikstücke in Hi-Fi Qualität exportieren',
                  style: GoogleFonts.inter(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            tooltip: 'Schliessen',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  // ── Tab 1: Station / Track Selection ────────────────────────────────────────
  Widget _buildStationSelectionTab(
    List<RadioStation> stations,
    RadioProvider provider,
  ) {
    return Column(
      children: [
        // Quick tools bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Sender suchen…',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      filled: true,
                      fillColor: AppTheme.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: provider.currentScreenColor,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: Icon(
                  _selectedStationIds.length == stations.length
                      ? Icons.deselect_rounded
                      : Icons.select_all_rounded,
                  size: 18,
                ),
                label: Text(
                  _selectedStationIds.length == stations.length
                      ? 'Keine'
                      : 'Alle (${stations.length})',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    if (_selectedStationIds.length == stations.length) {
                      _selectedStationIds.clear();
                    } else {
                      _selectedStationIds = stations.map((s) => s.id).toSet();
                    }
                  });
                },
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // List of selectable stations
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: stations.length,
            itemBuilder: (context, index) {
              final station = stations[index];
              final isSelected = _selectedStationIds.contains(station.id);
              final isCurrentPlaying =
                  provider.currentStation?.id == station.id && provider.isPlaying;

              return CheckboxListTile(
                value: isSelected,
                activeColor: provider.currentScreenColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                secondary: Stack(
                  alignment: Alignment.center,
                  children: [
                    StationLogo(station: station, size: 42),
                    if (isCurrentPlaying)
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                  ],
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        station.name,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Quick stream preview button
                    IconButton(
                      icon: Icon(
                        isCurrentPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        color: isCurrentPlaying
                            ? provider.currentScreenColor
                            : Colors.grey[500],
                        size: 26,
                      ),
                      tooltip: isCurrentPlaying ? 'Pausieren' : 'Vorhören',
                      onPressed: () => provider.playStation(station),
                    ),
                  ],
                ),
                subtitle: Text(
                  '${station.frequency} · ${station.city}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                onChanged: (bool? checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedStationIds.add(station.id);
                    } else {
                      _selectedStationIds.remove(station.id);
                    }
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Tab 2: Format & Quality Settings ────────────────────────────────────────
  Widget _buildFormatSettingsTab(RadioProvider provider) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Wähle das gewünschte High-End Exportformat:',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        // Format selector cards
        ...AudioExportFormat.values.map((format) {
          final isSelected = _selectedFormat == format;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? provider.currentScreenColor.withValues(alpha: 0.08)
                  : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? provider.currentScreenColor
                    : const Color(0xFFE2E6EE),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _selectedFormat = format),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? provider.currentScreenColor
                              : const Color(0xFFF0F3F8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          format.icon,
                          color: isSelected ? Colors.white : AppTheme.textPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    format.displayName,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                      color: isSelected
                                          ? provider.currentScreenColor
                                          : AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? provider.currentScreenColor
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    format.shortName,
                                    style: GoogleFonts.inter(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.grey[700],
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              format.bitrateText,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? provider.currentScreenColor
                                    : AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              format.description,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Radio<AudioExportFormat>(
                        value: format,
                        groupValue: _selectedFormat,
                        activeColor: provider.currentScreenColor,
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedFormat = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),

        // Audio Stream Duration Slider (only for audio files)
        if (!_selectedFormat.isPlaylistFormat) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E6EE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mitschnitt-Dauer pro Titel:',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '$_captureDurationSeconds Sekunden',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w800,
                        color: provider.currentScreenColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _captureDurationSeconds.toDouble(),
                  min: 15,
                  max: 180,
                  divisions: 11,
                  activeColor: provider.currentScreenColor,
                  label: '$_captureDurationSeconds s',
                  onChanged: (val) =>
                      setState(() => _captureDurationSeconds = val.round()),
                ),
                Text(
                  'Tipp: Nimmt den hochauflösenden Live-Stream für die gewählte Zeitdauer in bester Bitrate auf.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Exporting View ──────────────────────────────────────────────────────────
  Widget _buildExportingProgressView(RadioProvider provider) {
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
                color: provider.currentScreenColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    value: _exportProgress > 0 ? _exportProgress : null,
                    strokeWidth: 4,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(provider.currentScreenColor),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Exportiere Audio-Streams…',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _currentProcessingItem.isNotEmpty
                  ? _currentProcessingItem
                  : 'Verbinde mit Audio-Server…',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _exportProgress,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor:
                    AlwaysStoppedAnimation<Color>(provider.currentScreenColor),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(_exportProgress * 100).toInt()}%',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: provider.currentScreenColor,
                  ),
                ),
                Text(
                  '${(_bytesTransferred / 1024).toStringAsFixed(0)} KB übertragen',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Export Result View ──────────────────────────────────────────────────────
  Widget _buildExportResultView(RadioProvider provider) {
    final res = _exportResult!;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: res.success ? Colors.green[50] : Colors.red[50],
              shape: BoxShape.circle,
            ),
            child: Icon(
              res.success ? Icons.check_circle_rounded : Icons.error_rounded,
              color: res.success ? Colors.green[600] : Colors.red[600],
              size: 48,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            res.success ? 'Export erfolgreich!' : 'Export fehlgeschlagen',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            res.summary,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // File info box
          if (res.filePaths.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E6EE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Format: ${res.format.displayName}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      Text(
                        'Grösse: ${res.formattedSize}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: Colors.green[700],
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Gespeichert in:',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    res.filePaths.first,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (res.filePaths.isNotEmpty) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Pfad kopieren'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: res.filePaths.first));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Dateipfad in Zwischenablage kopiert!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
              ],
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: provider.currentScreenColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Fertig'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Footer ──────────────────────────────────────────────────────────────────
  Widget _buildFooter(
    BuildContext context,
    RadioProvider provider,
    List<RadioStation> allStations,
  ) {
    final selectedStations =
        allStations.where((s) => _selectedStationIds.contains(s.id)).toList();

    final canExport = selectedStations.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFEEEEEE), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${selectedStations.length} Titel gewählt',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                'Format: ${_selectedFormat.shortName}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: provider.currentScreenColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
            icon: const Icon(Icons.file_download_rounded),
            label: Text(
              'Export starten',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
            onPressed: canExport
                ? () => _startExport(selectedStations, provider)
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _startExport(
    List<RadioStation> stations,
    RadioProvider provider,
  ) async {
    setState(() {
      _isExporting = true;
      _exportProgress = 0.0;
      _currentProcessingItem = 'Initialisiere Export…';
      _bytesTransferred = 0;
      _exportResult = null;
    });

    final result = await _exportService.exportStreams(
      stations: stations,
      format: _selectedFormat,
      captureDurationSeconds: _captureDurationSeconds,
      playlistTitle: widget.defaultPlaylistTitle ?? 'Suisse Radio Hi-Fi Export',
      onProgress: (progress, currentItem, bytes) {
        if (mounted) {
          setState(() {
            _exportProgress = progress;
            _currentProcessingItem = currentItem;
            _bytesTransferred = bytes;
          });
        }
      },
    );

    if (mounted) {
      setState(() {
        _isExporting = false;
        _exportResult = result;
      });
    }
  }
}
