import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../core/services/api_client.dart';
import '../../core/services/company_document_service.dart';
import '../../core/services/company_service.dart';
import '../../core/services/file_download.dart';
import '../../core/services/file_picker.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({
    required this.companyService,
    required this.documentService,
    super.key,
  });

  final CompanyService companyService;
  final CompanyDocumentService documentService;

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  List<Company> _companies = const [];
  List<CompanyDocument> _documents = const [];
  String? _selectedCompanyId;
  String? _selectedCategory;
  String? _errorMessage;
  bool _isLoadingCompanies = true;
  bool _isLoadingDocuments = false;
  bool _isWorking = false;

  Company? get _selectedCompany {
    for (final company in _companies) {
      if (company.id == _selectedCompanyId) return company;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    try {
      final companies = (await widget.companyService.list())
          .where((company) => company.companyType == 'AUDITEE')
          .toList(growable: false);
      if (!mounted) return;
      final activeCompanies = companies
          .where((company) => company.isActive)
          .toList(growable: false);
      setState(() {
        _companies = activeCompanies;
        _selectedCompanyId = activeCompanies.isEmpty
            ? null
            : activeCompanies.first.id;
        _isLoadingCompanies = false;
      });
      if (_selectedCompanyId != null) {
        await _loadDocuments(_selectedCompanyId!);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoadingCompanies = false;
        });
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo cargar el selector de empresas',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _errorMessage =
              'No se pudieron cargar las empresas. Intenta de nuevo.';
          _isLoadingCompanies = false;
        });
      }
    }
  }

  Future<void> _loadDocuments(
    String companyId, {
    bool showLoading = true,
  }) async {
    if (showLoading) {
      setState(() {
        _isLoadingDocuments = true;
        _errorMessage = null;
      });
    }

    try {
      final documents = await widget.documentService.list(companyId);
      if (mounted && _selectedCompanyId == companyId) {
        setState(() {
          _documents = documents;
          _errorMessage = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo cargar la documentación de la empresa',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _errorMessage =
              'No se pudieron cargar los documentos. Intenta de nuevo.';
        });
      }
    } finally {
      if (mounted && showLoading) {
        setState(() => _isLoadingDocuments = false);
      }
    }
  }

  Future<void> _selectCompany(String? companyId) async {
    if (companyId == null) return;
    setState(() {
      _selectedCompanyId = companyId;
      _selectedCategory = null;
      _documents = const [];
    });
    await _loadDocuments(companyId);
  }

  Future<void> _uploadDocument() async {
    final company = _selectedCompany;
    if (company == null) return;

    final draft = await showDialog<_DocumentDraft>(
      context: context,
      builder: (_) => const _UploadDocumentDialog(),
    );
    if (draft == null) return;

    setState(() => _isWorking = true);
    try {
      await widget.documentService.upload(
        companyId: company.id,
        title: draft.title,
        category: draft.category,
        file: draft.file,
      );
      await _loadDocuments(company.id, showLoading: false);
      if (mounted) _showMessage('Documento agregado a ${company.name}.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo subir el documento de la empresa',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo subir el documento.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _editDocument(CompanyDocument document) async {
    final company = _selectedCompany;
    if (company == null) return;
    final changes = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _EditDocumentDialog(document: document),
    );
    if (changes == null) return;

    setState(() => _isWorking = true);
    try {
      await widget.documentService.update(
        companyId: company.id,
        documentId: document.id,
        data: changes,
      );
      await _loadDocuments(company.id, showLoading: false);
      if (mounted) _showMessage('Cambios guardados.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar el documento',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo guardar el documento.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _moveDocument(int index, int offset) async {
    final company = _selectedCompany;
    final targetIndex = index + offset;
    if (company == null ||
        targetIndex < 0 ||
        targetIndex >= _documents.length ||
        _isWorking) {
      return;
    }

    final reordered = [..._documents];
    final document = reordered.removeAt(index);
    reordered.insert(targetIndex, document);
    setState(() {
      _documents = reordered;
      _isWorking = true;
    });
    try {
      await widget.documentService.reorder(
        company.id,
        reordered.map((item) => item.id).toList(growable: false),
      );
      await _loadDocuments(company.id, showLoading: false);
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
        await _loadDocuments(company.id, showLoading: false);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo ordenar la documentación de la empresa',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo cambiar el orden.', isError: true);
        await _loadDocuments(company.id, showLoading: false);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _downloadDocument(CompanyDocument document) async {
    final company = _selectedCompany;
    if (company == null) return;

    setState(() => _isWorking = true);
    try {
      final file = await widget.documentService.download(
        companyId: company.id,
        document: document,
      );
      await downloadFile(
        name: file.name,
        contentType: file.contentType,
        bytes: file.bytes,
      );
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo descargar el documento',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo descargar el archivo.', isError: true);
      }
    } on UnsupportedError catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _deleteDocument(CompanyDocument document) async {
    final company = _selectedCompany;
    if (company == null) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar documento'),
        content: Text(
          '¿Quieres eliminar “${document.title}” de ${company.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    setState(() => _isWorking = true);
    try {
      await widget.documentService.delete(company.id, document.id);
      await _loadDocuments(company.id, showLoading: false);
      if (mounted) _showMessage('Documento eliminado.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el documento',
        name: 'KrisSoft.Documents',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo eliminar el documento.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.primary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final company = _selectedCompany;
    final categories = _documents.map((item) => item.category).toSet().toList()
      ..sort();
    final visibleDocuments = _selectedCategory == null
        ? _documents
        : _documents
              .where((item) => item.category == _selectedCategory)
              .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 560 ? 16.0 : 28.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            26,
            horizontalPadding,
            36,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DocumentsHeading(
                    onUpload: _selectedCompanyId == null || _isWorking
                        ? null
                        : _uploadDocument,
                  ),
                  const SizedBox(height: 22),
                  _CompanySelector(
                    companies: _companies,
                    selectedCompanyId: _selectedCompanyId,
                    isLoading: _isLoadingCompanies,
                    onChanged: _selectCompany,
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _InlineError(
                      message: _errorMessage!,
                      onRetry: _isLoadingCompanies
                          ? null
                          : () => company == null
                                ? _loadCompanies()
                                : _loadDocuments(company.id),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _DocumentToolbar(
                    count: _documents.length,
                    categories: categories,
                    selectedCategory: _selectedCategory,
                    onCategoryChanged: (value) =>
                        setState(() => _selectedCategory = value),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingDocuments)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 56),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_selectedCompanyId == null && !_isLoadingCompanies)
                    const _EmptyDocuments(
                      title: 'Agrega una empresa para comenzar',
                      message: 'La documentación se organiza por empresa.',
                      icon: Icons.apartment_outlined,
                    )
                  else if (visibleDocuments.isEmpty)
                    _EmptyDocuments(
                      title: _selectedCategory == null
                          ? 'Todavía no hay documentos'
                          : 'No hay documentos en esta categoría',
                      message: _selectedCategory == null
                          ? 'Sube procedimientos, políticas, formatos y evidencias de ${company?.name ?? 'la empresa'}.'
                          : 'Prueba otra categoría o agrega un documento.',
                      icon: Icons.folder_open_outlined,
                      action: _selectedCategory == null
                          ? FilledButton.icon(
                              onPressed: _isWorking ? null : _uploadDocument,
                              icon: const Icon(Icons.upload_file_rounded),
                              label: const Text('Subir documento'),
                            )
                          : null,
                    )
                  else
                    for (
                      var index = 0;
                      index < visibleDocuments.length;
                      index++
                    )
                      _DocumentTile(
                        document: visibleDocuments[index],
                        isWorking: _isWorking,
                        theme: theme,
                        onMoveUp: _selectedCategory == null && index > 0
                            ? () => _moveDocument(
                                _documents.indexOf(visibleDocuments[index]),
                                -1,
                              )
                            : null,
                        onMoveDown:
                            _selectedCategory == null &&
                                index < visibleDocuments.length - 1
                            ? () => _moveDocument(
                                _documents.indexOf(visibleDocuments[index]),
                                1,
                              )
                            : null,
                        onDownload: () =>
                            _downloadDocument(visibleDocuments[index]),
                        onEdit: () => _editDocument(visibleDocuments[index]),
                        onDelete: () =>
                            _deleteDocument(visibleDocuments[index]),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DocumentsHeading extends StatelessWidget {
  const _DocumentsHeading({required this.onUpload});

  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Documentación por empresa',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Organiza archivos y evidencias para preparar los procesos.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final action = FilledButton.icon(
          onPressed: onUpload,
          icon: const Icon(Icons.upload_file_rounded),
          label: const Text('Subir documento'),
        );
        if (constraints.maxWidth < 580) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [title, const SizedBox(height: 14), action],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            const SizedBox(width: 16),
            action,
          ],
        );
      },
    );
  }
}

class _CompanySelector extends StatelessWidget {
  const _CompanySelector({
    required this.companies,
    required this.selectedCompanyId,
    required this.isLoading,
    required this.onChanged,
  });

  final List<Company> companies;
  final String? selectedCompanyId;
  final bool isLoading;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: DropdownButtonFormField<String>(
          key: const ValueKey('document-company-selector'),
          initialValue:
              companies.any((company) => company.id == selectedCompanyId)
              ? selectedCompanyId
              : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Empresa',
            prefixIcon: Icon(Icons.apartment_outlined),
            border: OutlineInputBorder(),
          ),
          hint: Text(
            isLoading ? 'Cargando empresas…' : 'Selecciona una empresa',
          ),
          items: [
            for (final company in companies)
              DropdownMenuItem(
                value: company.id,
                child: Text(company.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: isLoading || companies.isEmpty ? null : onChanged,
        ),
      ),
    );
  }
}

class _DocumentToolbar extends StatelessWidget {
  const _DocumentToolbar({
    required this.count,
    required this.categories,
    required this.selectedCategory,
    required this.onCategoryChanged,
  });

  final int count;
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final counter = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              size: 19,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              '$count ${count == 1 ? 'documento' : 'documentos'}',
              style: theme.textTheme.labelLarge,
            ),
          ],
        );
        final filter = SizedBox(
          width: constraints.maxWidth < 480 ? double.infinity : 240,
          child: DropdownButtonFormField<String?>(
            initialValue: selectedCategory,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Categoría',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Todas las categorías'),
              ),
              for (final category in categories)
                DropdownMenuItem<String?>(
                  value: category,
                  child: Text(category, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onCategoryChanged,
          ),
        );
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [counter, const SizedBox(height: 12), filter],
          );
        }
        return Row(children: [counter, const Spacer(), filter]);
      },
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({
    required this.document,
    required this.isWorking,
    required this.theme,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDownload,
    required this.onEdit,
    required this.onDelete,
  });

  final CompanyDocument document;
  final bool isWorking;
  final ThemeData theme;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onDownload;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _fileIcon {
    if (document.contentType.startsWith('image/')) return Icons.image_outlined;
    if (document.contentType == 'application/pdf') {
      return Icons.picture_as_pdf_outlined;
    }
    return Icons.description_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final actions = Wrap(
      alignment: WrapAlignment.end,
      children: [
        IconButton(
          tooltip: 'Subir posición',
          onPressed: isWorking ? null : onMoveUp,
          icon: const Icon(Icons.keyboard_arrow_up_rounded),
        ),
        IconButton(
          tooltip: 'Bajar posición',
          onPressed: isWorking ? null : onMoveDown,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        IconButton(
          tooltip: 'Descargar documento',
          onPressed: isWorking ? null : onDownload,
          icon: const Icon(Icons.download_outlined),
        ),
        IconButton(
          tooltip: 'Editar documento',
          onPressed: isWorking ? null : onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: 'Eliminar documento',
          onPressed: isWorking ? null : onDelete,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fileInfo = Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _fileIcon,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${document.category} · ${document.fileName} · ${formatCompanyDocumentSize(document.fileSize)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            if (constraints.maxWidth < 700) {
              return Column(
                children: [fileInfo, const SizedBox(height: 4), actions],
              );
            }
            return Row(
              children: [
                Expanded(child: fileInfo),
                const SizedBox(width: 6),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyDocuments extends StatelessWidget {
  const _EmptyDocuments({
    required this.title,
    required this.message,
    required this.icon,
    this.action,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
        child: Column(
          children: [
            Icon(icon, size: 42, color: theme.colorScheme.primary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      content: Text(message),
      leading: const Icon(Icons.error_outline_rounded),
      actions: [
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    );
  }
}

class _DocumentDraft {
  const _DocumentDraft({
    required this.title,
    required this.category,
    required this.file,
  });

  final String title;
  final String category;
  final SelectedFile file;
}

class _UploadDocumentDialog extends StatefulWidget {
  const _UploadDocumentDialog();

  @override
  State<_UploadDocumentDialog> createState() => _UploadDocumentDialogState();
}

class _UploadDocumentDialogState extends State<_UploadDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');
  SelectedFile? _file;
  String? _pickerError;

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final file = await pickCompanyDocumentFile();
      if (file == null || !mounted) return;
      setState(() {
        _file = file;
        _pickerError = null;
        if (_titleController.text.trim().isEmpty) {
          _titleController.text = file.name.replaceFirst(
            RegExp(r'\.[^.]+$'),
            '',
          );
        }
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _pickerError = error.toString());
    } on UnsupportedError catch (error) {
      if (mounted) setState(() => _pickerError = error.toString());
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final file = _file;
    if (file == null) {
      setState(() => _pickerError = 'Selecciona un archivo para continuar.');
      return;
    }
    Navigator.pop(
      context,
      _DocumentDraft(
        title: _titleController.text.trim(),
        category: _categoryController.text.trim(),
        file: file,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Subir documentación'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del documento',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Escribe un nombre'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _categoryController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    hintText: 'Ej. Procedimientos, políticas, formatos…',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Escribe una categoría'
                      : null,
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(
                    _file == null ? 'Elegir archivo' : 'Cambiar archivo',
                  ),
                ),
                if (_file != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_file!.name} · ${formatCompanyDocumentSize(_file!.bytes.length)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (_pickerError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _pickerError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'PDF, Word, Excel o imágenes · Máximo 20 MB',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.upload_file_rounded),
          label: const Text('Subir'),
        ),
      ],
    );
  }
}

class _EditDocumentDialog extends StatefulWidget {
  const _EditDocumentDialog({required this.document});

  final CompanyDocument document;

  @override
  State<_EditDocumentDialog> createState() => _EditDocumentDialogState();
}

class _EditDocumentDialogState extends State<_EditDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(
    text: widget.document.title,
  );
  late final _categoryController = TextEditingController(
    text: widget.document.category,
  );

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'title': _titleController.text.trim(),
      'category': _categoryController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar documento'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Escribe un nombre'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Escribe una categoría'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
