import 'selected_pdf_file.dart';
import 'pdf_file_picker_stub.dart'
    if (dart.library.html) 'pdf_file_picker_web.dart' as implementation;

export 'selected_pdf_file.dart';

Future<SelectedFile?> pickPdfFile() => implementation.pickPdfFile();

Future<SelectedFile?> pickCompanyDocumentFile() =>
    implementation.pickCompanyDocumentFile();
