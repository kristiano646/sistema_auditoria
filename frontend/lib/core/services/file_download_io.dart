import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> downloadFile({
  required String name,
  required String contentType,
  required List<int> bytes,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(bytes),
          mimeType: contentType,
          name: name,
        ),
      ],
      subject: name,
    ),
  );
}
