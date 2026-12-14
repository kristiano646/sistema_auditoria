import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'selected_pdf_file.dart';

Future<SelectedFile?> pickPdfFile() => _pickFile('application/pdf,.pdf');

Future<SelectedFile?> pickCompanyDocumentFile() => _pickFile(
  '.pdf,.docx,.xlsx,.png,.jpg,.jpeg,.webp',
);

Future<SelectedFile?> _pickFile(String acceptedTypes) {
  final completer = Completer<SelectedPdfFile?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = acceptedTypes;

  input.addEventListener(
    'cancel',
    (() {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }).toJS,
  );
  input.onChange.first.then((_) {
    if (completer.isCompleted) {
      return;
    }
    final files = input.files;
    final file = files == null || files.length == 0 ? null : files.item(0);
    if (file == null) {
      completer.complete(null);
      return;
    }

    final reader = web.FileReader();
    reader.onLoadEnd.first.then((_) {
      final result = reader.result;
      if (reader.error != null) {
        completer.completeError(
          StateError('No se pudo leer el archivo seleccionado'),
        );
      } else if (result != null && result.isA<JSArrayBuffer>()) {
        completer.complete(
          SelectedFile(
            name: file.name,
            bytes: Uint8List.view((result as JSArrayBuffer).toDart),
          ),
        );
      } else {
        completer.completeError(
          StateError('No se pudieron leer los datos del PDF'),
        );
      }
    });
    reader.readAsArrayBuffer(file);
  });

  input.click();
  return completer.future;
}
