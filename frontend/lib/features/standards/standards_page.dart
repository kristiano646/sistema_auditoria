import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/services/pdf_file_picker.dart';
import '../../core/services/standards_service.dart';

class StandardsPage extends StatefulWidget {
  const StandardsPage({required this.standardsService, super.key});

  final StandardsService standardsService;

  @override
  State<StandardsPage> createState() => _StandardsPageState();
}

class _StandardsPageState extends State<StandardsPage> {
  final _searchController = TextEditingController();
  List<IsoStandard> _standards = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadStandards();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStandards({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final standards = await widget.standardsService.list(
        search: _searchController.text,
      );
      if (mounted) {
        setState(() {
          _standards = standards;
          _errorMessage = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar las normas ISO',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(
          () => _errorMessage =
              'No se pudo conectar con el servidor. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted && showLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _editStandard({IsoStandard? standard}) async {
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _StandardFormDialog(standard: standard),
    );
    if (data == null) {
      return;
    }

    try {
      if (standard == null) {
        await widget.standardsService.create(data);
      } else {
        await widget.standardsService.update(standard.id, data);
      }
      await _loadStandards(showLoading: false);
      if (mounted) {
        _showMessage(
          standard == null
              ? 'Norma ISO creada correctamente'
              : 'Cambios guardados correctamente',
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la norma ISO',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
    }
  }

  Future<void> _setStandardActive(IsoStandard standard, bool isActive) async {
    try {
      await widget.standardsService.update(standard.id, {'isActive': isActive});
      await _loadStandards(showLoading: false);
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar el estado de la norma ISO',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
    }
  }

  Future<void> _uploadPdf(IsoStandard standard) async {
    if (standard.pdfFileName != null) {
      final shouldReplace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reemplazar PDF'),
          content: Text(
            'Al reemplazar “${standard.pdfFileName}” se actualizará también el '
            'índice de cláusulas. Tendrás que confirmar de nuevo las cláusulas '
            'vinculadas en las auditorías existentes.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continuar'),
            ),
          ],
        ),
      );
      if (shouldReplace != true) {
        return;
      }
    }

    try {
      final selectedPdf = await pickPdfFile();
      if (selectedPdf == null) {
        return;
      }
      if (selectedPdf.bytes.length > 20 * 1024 * 1024) {
        _showMessage('El PDF no puede superar 20 MB.', isError: true);
        return;
      }

      final upload = await widget.standardsService.uploadPdf(
        standard.id,
        fileName: selectedPdf.name,
        bytes: selectedPdf.bytes,
      );
      await _loadStandards(showLoading: false);
      if (mounted) {
        _showMessage(
          'PDF procesado: ${upload.clauseCount} cláusulas detectadas.',
        );
      }
    } on UnsupportedError {
      if (mounted) {
        _showMessage('La carga de PDF no está disponible.', isError: true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo cargar el PDF de la norma',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo procesar el PDF.', isError: true);
      }
    }
  }

  Future<void> _reviewClauses(IsoStandard standard) async {
    try {
      final values = await Future.wait([
        widget.standardsService.reviewClauses(standard.id),
        widget.standardsService.pdfBytes(standard.id),
      ]);
      if (!mounted) return;
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => _ClauseReviewDialog(
          standard: standard,
          clauses: values[0] as List<IsoClauseReviewEntry>,
          pdfBytes: values[1] as List<int>,
          standardsService: widget.standardsService,
        ),
      );
      if (saved == true && mounted) {
        _showMessage('Selección de numerales guardada.');
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron revisar los numerales de la norma',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudieron cargar los numerales.', isError: true);
      }
    }
  }

  Future<void> _archiveStandard(IsoStandard standard) async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archivar norma ISO'),
        content: Text(
          '¿Quieres archivar “${standard.code}”? Se conservará su información, '
          'pero dejará de aparecer en el catálogo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (shouldArchive != true) {
      return;
    }

    try {
      await widget.standardsService.archive(standard.id);
      await _loadStandards(showLoading: false);
      if (mounted) {
        _showMessage('Norma ISO archivada');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo archivar la norma ISO',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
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
              : AppTheme.ink,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Catálogo de normas ISO',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Administra las normas y versiones de este espacio.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final searchField = TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _loadStandards(),
                        decoration: InputDecoration(
                          labelText: 'Buscar normas',
                          hintText: 'Código, nombre o versión',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: IconButton(
                            tooltip: 'Buscar',
                            onPressed: _loadStandards,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      );
                      final createButton = FilledButton.icon(
                        onPressed: () => _editStandard(),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Nueva norma'),
                      );

                      if (constraints.maxWidth < 600) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            searchField,
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: createButton,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: searchField),
                          const SizedBox(width: 12),
                          createButton,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(48),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_errorMessage != null)
                    _StandardsError(
                      message: _errorMessage!,
                      onRetry: _loadStandards,
                    )
                  else if (_standards.isEmpty)
                    const _StandardsEmptyState()
                  else
                    for (final standard in _standards)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _StandardCard(
                          standard: standard,
                          onEdit: () => _editStandard(standard: standard),
                          onArchive: () => _archiveStandard(standard),
                          onUploadPdf: () => _uploadPdf(standard),
                          onReviewClauses: standard.pdfFileName == null
                              ? null
                              : () => _reviewClauses(standard),
                          onActiveChanged: (value) =>
                              _setStandardActive(standard, value),
                        ),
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

class _StandardCard extends StatelessWidget {
  const _StandardCard({
    required this.standard,
    required this.onEdit,
    required this.onArchive,
    required this.onUploadPdf,
    required this.onReviewClauses,
    required this.onActiveChanged,
  });

  final IsoStandard standard;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUploadPdf;
  final VoidCallback? onReviewClauses;
  final ValueChanged<bool> onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = constraints.maxWidth < 380
              ? constraints.maxWidth
              : 430.0;

          return Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: contentWidth,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.verified_outlined,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            standard.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${standard.name} · ${standard.version}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                standard.pdfFileName == null
                                    ? Icons.picture_as_pdf_outlined
                                    : Icons.task_alt_rounded,
                                size: 15,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  standard.pdfFileName == null
                                      ? 'PDF sin cargar'
                                      : '${standard.clauseCount} cláusulas · ${standard.pdfFileName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (standard.description != null &&
                              standard.description!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              standard.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onReviewClauses != null)
                    TextButton.icon(
                      onPressed: onReviewClauses,
                      icon: const Icon(Icons.checklist_rounded),
                      label: const Text('Revisar numerales'),
                    ),
                  TextButton.icon(
                    onPressed: onUploadPdf,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: Text(
                      standard.pdfFileName == null
                          ? 'Subir PDF'
                          : 'Cambiar PDF',
                    ),
                  ),
                  Text(
                    standard.isActive ? 'Activa' : 'Inactiva',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Switch.adaptive(
                    value: standard.isActive,
                    onChanged: onActiveChanged,
                  ),
                  IconButton(
                    tooltip: 'Editar norma',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Archivar norma',
                    onPressed: onArchive,
                    icon: const Icon(Icons.archive_outlined),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StandardsEmptyState extends StatelessWidget {
  const _StandardsEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.verified_outlined,
            size: 42,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            'Aún no hay normas ISO en este espacio',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Crea una norma para comenzar a gestionar el catálogo.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StandardsError extends StatelessWidget {
  const _StandardsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _StandardFormDialog extends StatefulWidget {
  const _StandardFormDialog({this.standard});

  final IsoStandard? standard;

  @override
  State<_StandardFormDialog> createState() => _StandardFormDialogState();
}

class _StandardFormDialogState extends State<_StandardFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.standard?.code);
  late final _name = TextEditingController(text: widget.standard?.name);
  late final _version = TextEditingController(text: widget.standard?.version);
  late final _description = TextEditingController(
    text: widget.standard?.description,
  );

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _version.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final description = _description.text.trim();
    Navigator.of(context).pop(<String, Object?>{
      'code': _code.text.trim(),
      'name': _name.text.trim(),
      'version': _version.text.trim(),
      'description': description.isEmpty ? null : description,
      if (widget.standard == null) 'isActive': true,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.standard != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar norma ISO' : 'Nueva norma ISO'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _code,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Código *',
                    hintText: 'ISO 9001',
                  ),
                  validator: (value) {
                    final code = value?.trim() ?? '';
                    if (code.length < 2) {
                      return 'Ingresa al menos 2 caracteres';
                    }
                    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ./-]*$')
                        .hasMatch(code)) {
                      return 'Usa letras, números, espacios, punto, / o -';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _name,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre *'),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 2) {
                      return 'Ingresa al menos 2 caracteres';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _version,
                  maxLength: 40,
                  decoration: const InputDecoration(labelText: 'Versión *'),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 1) {
                      return 'Ingresa la versión de la norma';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _description,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Descripción'),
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
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Guardar cambios' : 'Crear norma'),
        ),
      ],
    );
  }
}

class _ClauseReviewDialog extends StatefulWidget {
  const _ClauseReviewDialog({
    required this.standard,
    required this.clauses,
    required this.pdfBytes,
    required this.standardsService,
  });

  final IsoStandard standard;
  final List<IsoClauseReviewEntry> clauses;
  final List<int> pdfBytes;
  final StandardsService standardsService;

  @override
  State<_ClauseReviewDialog> createState() => _ClauseReviewDialogState();
}

class _ClauseReviewDialogState extends State<_ClauseReviewDialog> {
  final _search = TextEditingController();
  final _pdfController = PdfViewerController();
  late List<IsoClauseReviewEntry> _clauses = [...widget.clauses]
    ..sort(_compareClauses);
  String _selectedPdfText = '';
  int? _selectedPdfPage;
  bool _isSaving = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onPdfTextSelection(PdfTextSelection selection) async {
    if (!selection.hasSelectedText) {
      if (mounted) {
        setState(() {
          _selectedPdfText = '';
          _selectedPdfPage = null;
        });
      }
      return;
    }

    try {
      final text =
          selection.selectedTextIfLoaded ?? await selection.getSelectedText();
      final ranges = await selection.getSelectedTextRanges();
      if (!mounted) return;
      setState(() {
        _selectedPdfText = text.trim();
        _selectedPdfPage = ranges.firstOrNull?.pageNumber;
      });
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo leer el texto seleccionado en el PDF',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo leer el texto seleccionado.'),
          ),
        );
      }
    }
  }

  Future<void> _addSelectedPdfText() async {
    final firstLine = _selectedPdfText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    final match = RegExp(
      r'^([0-9]{1,2}(?:\.[0-9]{1,2}){0,4}|[A-Z](?:\.[0-9]{1,2}){0,4})[\s.)\-–—:]+(.+)$',
      caseSensitive: false,
    ).firstMatch(firstLine);
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ManualClauseDialog(
        initialCode: match?.group(1),
        initialTitle: match?.group(2) ?? firstLine,
        initialPage: _selectedPdfPage,
      ),
    );
    if (data == null || !mounted) return;
    await _createClause(data);
  }

  Future<void> _addClause() async {
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ManualClauseDialog(initialPage: _selectedPdfPage),
    );
    if (data == null || !mounted) return;
    await _createClause(data);
  }

  Future<void> _createClause(Map<String, Object?> data) async {
    try {
      final clause = await widget.standardsService.createManualClause(
        widget.standard.id,
        data,
      );
      if (!mounted) return;
      setState(() {
        _clauses = [..._clauses, clause]..sort(_compareClauses);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Numeral agregado e incluido.')),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo agregar el numeral manualmente',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo agregar el numeral.')),
        );
      }
    }
  }

  Future<void> _saveSelection() async {
    setState(() => _isSaving = true);
    try {
      await widget.standardsService.saveClauseSelection(
        widget.standard.id,
        _clauses
            .where((clause) => clause.isIncluded)
            .map((clause) => clause.id)
            .toList(growable: false),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la selección de numerales',
        name: 'KrisSoft.Standards',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar la selección.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visibleClauses = _clauses
        .where((clause) {
          if (query.isEmpty) return true;
          return '${clause.code} ${clause.title} ${clause.page} ${clause.content}'
              .toLowerCase()
              .contains(query);
        })
        .toList(growable: false);
    final includedCount = _clauses.where((clause) => clause.isIncluded).length;
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      child: SizedBox(
        width: screenSize.width > 1200 ? 1100 : screenSize.width * 0.92,
        height: screenSize.height * 0.82,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Revisar numerales · ${widget.standard.code}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final pdfPanel = _buildPdfPanel(context);
                    final clausesPanel = _buildClausesPanel(
                      context,
                      visibleClauses,
                      includedCount,
                    );
                    if (constraints.maxWidth < 760) {
                      return Column(
                        children: [
                          Expanded(child: pdfPanel),
                          const SizedBox(height: 12),
                          Expanded(child: clausesPanel),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 6, child: pdfPanel),
                        const SizedBox(width: 14),
                        Expanded(flex: 4, child: clausesPanel),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _isSaving ? null : _saveSelection,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Guardar selección'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPdfPanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Selecciona directamente el encabezado que falta en el PDF.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: widget.pdfBytes.isEmpty
                ? const Center(child: Text('No se pudo cargar el PDF.'))
                : PdfViewer.data(
                    Uint8List.fromList(widget.pdfBytes),
                    sourceName: widget.standard.pdfFileName ?? 'norma.pdf',
                    controller: _pdfController,
                    params: PdfViewerParams(
                      viewerOverlayBuilder: (context, size, handleLinkTap) => [
                        PdfViewerScrollThumb(
                          controller: _pdfController,
                          orientation: ScrollbarOrientation.right,
                        ),
                      ],
                      textSelectionParams: PdfTextSelectionParams(
                        onTextSelectionChange: _onPdfTextSelection,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                _selectedPdfText.isEmpty
                    ? 'Selecciona el texto del numeral en la página.'
                    : 'Página ${_selectedPdfPage ?? '?'}: $_selectedPdfText',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: _selectedPdfText.isEmpty ? null : _addSelectedPdfText,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agregar selección'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildClausesPanel(
    BuildContext context,
    List<IsoClauseReviewEntry> visibleClauses,
    int includedCount,
  ) {
    return Column(
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Buscar numeral',
            prefixIcon: Icon(Icons.search_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text('$includedCount de ${_clauses.length} incluidos'),
            ),
            IconButton(
              tooltip: 'Agregar numeral manualmente',
              onPressed: _addClause,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        Expanded(
          child: visibleClauses.isEmpty
              ? const Center(child: Text('No hay numerales que coincidan.'))
              : ListView.builder(
                  itemCount: visibleClauses.length,
                  itemBuilder: (context, index) {
                    final clause = visibleClauses[index];
                    return Card(
                      color: clause.isIncluded
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      child: CheckboxListTile(
                        value: clause.isIncluded,
                        onChanged: (value) {
                          setState(() {
                            _clauses = _clauses
                                .map(
                                  (entry) => entry.id == clause.id
                                      ? entry.copyWithIncluded(value ?? false)
                                      : entry,
                                )
                                .toList(growable: false);
                          });
                        },
                        title: Text('${clause.code} · ${clause.title}'),
                        subtitle: Text('Página PDF ${clause.page}'),
                        secondary: Icon(
                          clause.isIncluded
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

int _compareClauses(IsoClauseReviewEntry left, IsoClauseReviewEntry right) {
  final leftParts = left.code.split('.');
  final rightParts = right.code.split('.');
  final commonLength = leftParts.length < rightParts.length
      ? leftParts.length
      : rightParts.length;

  for (var index = 0; index < commonLength; index++) {
    final leftPart = leftParts[index];
    final rightPart = rightParts[index];
    final leftNumber = int.tryParse(leftPart);
    final rightNumber = int.tryParse(rightPart);
    final comparison = leftNumber != null && rightNumber != null
        ? leftNumber.compareTo(rightNumber)
        : leftPart.toLowerCase().compareTo(rightPart.toLowerCase());
    if (comparison != 0) return comparison;
  }

  final lengthComparison = leftParts.length.compareTo(rightParts.length);
  return lengthComparison != 0
      ? lengthComparison
      : left.page.compareTo(right.page);
}

class _ManualClauseDialog extends StatefulWidget {
  const _ManualClauseDialog({
    this.initialCode,
    this.initialTitle,
    this.initialPage,
  });

  final String? initialCode;
  final String? initialTitle;
  final int? initialPage;

  @override
  State<_ManualClauseDialog> createState() => _ManualClauseDialogState();
}

class _ManualClauseDialogState extends State<_ManualClauseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.initialCode);
  late final _title = TextEditingController(text: widget.initialTitle);
  late final _page = TextEditingController(text: '${widget.initialPage ?? 1}');
  final _content = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _page.dispose();
    _content.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'code': _code.text.trim(),
      'title': _title.text.trim(),
      'page': int.parse(_page.text.trim()),
      'content': _content.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar numeral omitido'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _code,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Numeral *',
                    hintText: 'Ej. A.5.1',
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Ingresa el numeral'
                      : null,
                ),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Título *'),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Ingresa el título'
                      : null,
                ),
                TextFormField(
                  controller: _page,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Página del PDF *',
                  ),
                  validator: (value) {
                    final page = int.tryParse(value?.trim() ?? '');
                    return page == null || page < 1
                        ? 'Ingresa una página válida'
                        : null;
                  },
                ),
                TextFormField(
                  controller: _content,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Contenido (opcional)',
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
        FilledButton(onPressed: _submit, child: const Text('Agregar')),
      ],
    );
  }
}
