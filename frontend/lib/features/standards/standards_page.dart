import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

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
    required this.onActiveChanged,
  });

  final IsoStandard standard;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUploadPdf;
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
                  TextButton.icon(
                    onPressed: onUploadPdf,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: Text(
                      standard.pdfFileName == null ? 'Subir PDF' : 'Cambiar PDF',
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
