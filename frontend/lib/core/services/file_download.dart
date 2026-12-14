import 'file_download_stub.dart'
    if (dart.library.html) 'file_download_web.dart'
    if (dart.library.io) 'file_download_io.dart'
    as implementation;

Future<void> downloadFile({
  required String name,
  required String contentType,
  required List<int> bytes,
}) async {
  await implementation.downloadFile(
    name: name,
    contentType: contentType,
    bytes: bytes,
  );
}
