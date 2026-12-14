import 'file_picker.dart' as file_picker;
import 'selected_pdf_file.dart';

export 'file_picker.dart' show pickCompanyDocumentFile;
export 'selected_pdf_file.dart';

Future<SelectedPdfFile?> pickPdfFile() => file_picker.pickPdfFile();
