class SelectedFile {
  const SelectedFile({required this.name, required this.bytes});

  final String name;
  final List<int> bytes;
}

typedef SelectedPdfFile = SelectedFile;
