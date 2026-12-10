import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Saves exported bytes to the local `SuisseRadio_Exports` directory on native platforms.
Future<String> saveExportedFile(
  String fileName,
  List<int> bytes, {
  String mimeType = 'application/octet-stream',
}) async {
  Directory baseDir;
  try {
    baseDir = await getApplicationDocumentsDirectory();
  } catch (_) {
    baseDir = Directory.systemTemp;
  }
  final exportDir = Directory(p.join(baseDir.path, 'SuisseRadio_Exports'));
  if (!await exportDir.exists()) {
    await exportDir.create(recursive: true);
  }
  final file = File(p.join(exportDir.path, fileName));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
