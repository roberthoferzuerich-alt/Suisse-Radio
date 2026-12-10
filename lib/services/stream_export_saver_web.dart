import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

/// Triggers a real browser file download on Web using Blob + temporary anchor element.
Future<String> saveExportedFile(
  String fileName,
  List<int> bytes, {
  String mimeType = 'application/octet-stream',
}) async {
  final uint8 = Uint8List.fromList(bytes);
  final blobParts = [uint8.toJS].toJS;
  final blobOptions = JSObject();
  blobOptions['type'] = mimeType.toJS;

  final blobCtor = globalContext['Blob'] as JSFunction;
  final blob = blobCtor.callAsConstructor<JSObject>(blobParts, blobOptions);

  final urlObj = globalContext['URL'] as JSObject;
  final objectUrl = urlObj.callMethod<JSString>('createObjectURL'.toJS, blob);

  final document = globalContext['document'] as JSObject;
  final anchor = document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
  anchor['href'] = objectUrl;
  anchor['download'] = fileName.toJS;

  final body = document['body'] as JSObject;
  body.callMethod<JSAny?>('appendChild'.toJS, anchor);
  anchor.callMethod<JSAny?>('click'.toJS);
  body.callMethod<JSAny?>('removeChild'.toJS, anchor);

  urlObj.callMethod<JSAny?>('revokeObjectURL'.toJS, objectUrl);

  return 'Browser-Download: $fileName';
}
