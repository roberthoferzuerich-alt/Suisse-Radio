import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/radio_station.dart';
import '../providers/radio_provider.dart';
import '../theme/app_theme.dart';

/// A screen to add a new radio station or edit an existing one.
class EditStationScreen extends StatefulWidget {
  final RadioStation? station;

  const EditStationScreen({super.key, this.station});

  @override
  State<EditStationScreen> createState() => _EditStationScreenState();
}

class _EditStationScreenState extends State<EditStationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _streamUrlController;
  late final TextEditingController _frequencyController;
  late final TextEditingController _cityController;

  bool get _isEditing => widget.station != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.station?.name);
    _streamUrlController = TextEditingController(
      text: widget.station?.streamUrl,
    );
    _frequencyController = TextEditingController(
      text: widget.station?.frequency,
    );
    _cityController = TextEditingController(text: widget.station?.city);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _streamUrlController.dispose();
    _frequencyController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _saveForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = Provider.of<RadioProvider>(context, listen: false);

    final stationToSave = RadioStation(
      id: widget.station?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      streamUrl: _streamUrlController.text.trim(),
      frequency: _frequencyController.text.trim(),
      city: _cityController.text.trim(),
      logoColor: widget.station?.logoColor ?? AppTheme.primary,
      logoText: (widget.station?.logoText ?? '').isEmpty
          ? _nameController.text.trim().substring(0, 1).toUpperCase()
          : widget.station!.logoText,
    );

    try {
      if (_isEditing) {
        await provider.updateStation(stationToSave);
      } else {
        await provider.addStation(stationToSave);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fehler beim Speichern: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Sender bearbeiten' : 'Sender hinzufügen',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveForm,
            tooltip: 'Speichern',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildTextField(
              controller: _nameController,
              labelText: 'Name',
              hintText: 'z.B. Radio 24',
              icon: Icons.radio,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _streamUrlController,
              labelText: 'Stream-URL',
              hintText: 'https://example.com/stream.mp3',
              icon: Icons.link,
              isUrl: true,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _frequencyController,
              labelText: 'Frequenz (optional)',
              hintText: 'z.B. 102.8 FM',
              icon: Icons.waves,
              isOptional: true,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _cityController,
              labelText: 'Stadt (optional)',
              hintText: 'z.B. Zürich',
              icon: Icons.location_city,
              isOptional: true,
            ),
          ],
        ),
      ),
    );
  }

  TextFormField _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required IconData icon,
    bool isUrl = false,
    bool isOptional = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (!isOptional && (value == null || value.trim().isEmpty)) {
          return 'Dieses Feld darf nicht leer sein.';
        }
        if (isUrl &&
            (Uri.tryParse(value!) == null ||
                !Uri.tryParse(value)!.isAbsolute)) {
          return 'Bitte eine gültige URL eingeben.';
        }
        return null;
      },
    );
  }
}
