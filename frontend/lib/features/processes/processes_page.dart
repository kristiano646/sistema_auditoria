import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/services/company_service.dart';
import '../../core/services/process_service.dart';

class ProcessesPage extends StatefulWidget {
  const ProcessesPage({
    required this.companyService,
    required this.processService,
    super.key,
  });

  final CompanyService companyService;
  final ProcessService processService;

  @override
  State<ProcessesPage> createState() => _ProcessesPageState();
}

class _ProcessesPageState extends State<ProcessesPage> {
  final _searchController = TextEditingController();
  List<Company> _companies = const [];
  List<ProcessRecord> _processes = const [];
  String? _selectedCompanyId;
  bool _isLoading = true;
  String? _errorMessage;

  Company? get _selectedCompany {
    for (final company in _companies) {
      if (company.id == _selectedCompanyId) {
        return company;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCompanies() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final companies = (await widget.companyService.list())
          .where((company) => company.isActive)
          .toList(growable: false);
      final selectedCompanyId =
          companies.any((company) => company.id == _selectedCompanyId)
          ? _selectedCompanyId
          : companies.isEmpty
          ? null
          : companies.first.id;
      final processes = selectedCompanyId == null
          ? const <ProcessRecord>[]
          : await widget.processService.list(selectedCompanyId);

      if (mounted) {
        setState(() {
          _companies = companies;
          _selectedCompanyId = selectedCompanyId;
          _processes = processes;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar los procesos',
        name: 'KrisSoft.Processes',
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
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectCompany(String? companyId) async {
    if (companyId == null || companyId == _selectedCompanyId) {
      return;
    }
    setState(() {
      _selectedCompanyId = companyId;
      _isLoading = true;
      _errorMessage = null;
    });
    await _loadProcesses();
  }

  Future<void> _loadProcesses({bool showLoading = false}) async {
    final companyId = _selectedCompanyId;
    if (companyId == null) {
      setState(() => _processes = const []);
      return;
    }
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final processes = await widget.processService.list(
        companyId,
        search: _searchController.text,
      );
      if (mounted) {
        setState(() {
          _processes = processes;
          _errorMessage = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron consultar los procesos de la empresa',
        name: 'KrisSoft.Processes',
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
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _editProcess({ProcessRecord? process}) async {
    final company = _selectedCompany;
    if (company == null) {
      _showMessage('Selecciona una empresa activa.', isError: true);
      return;
    }

    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ProcessFormDialog(process: process),
    );
    if (data == null) {
      return;
    }

    try {
      if (process == null) {
        await widget.processService.create(company.id, data);
      } else {
        await widget.processService.update(company.id, process.id, data);
      }
      await _loadProcesses();
      if (mounted) {
        _showMessage(
          process == null
              ? 'Proceso creado correctamente'
              : 'Cambios guardados correctamente',
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el proceso',
        name: 'KrisSoft.Processes',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
    }
  }

  Future<void> _archiveProcess(ProcessRecord process) async {
    final company = _selectedCompany;
    if (company == null) {
      return;
    }

    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archivar proceso'),
        content: Text(
          '¿Quieres archivar “${process.name}”? Se conservará su información.',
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
      await widget.processService.archive(company.id, process.id);
      await _loadProcesses();
      if (mounted) {
        _showMessage('Proceso archivado');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo archivar el proceso',
        name: 'KrisSoft.Processes',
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
        final compact = constraints.maxWidth < 560;
        final padding = compact ? 16.0 : 28.0;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Procesos de la empresa',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Administra la caracterización y el orden de los procesos.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final createButton = FilledButton.icon(
          onPressed: _selectedCompany == null ? null : () => _editProcess(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nuevo proceso'),
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(padding, 26, padding, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (compact)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: createButton,
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(child: heading),
                        const SizedBox(width: 12),
                        createButton,
                      ],
                    ),
                  const SizedBox(height: 20),
                  if (_companies.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCompanyId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Empresa',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final company in _companies)
                          DropdownMenuItem(
                            value: company.id,
                            child: Text(
                              company.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _selectCompany,
                    ),
                  if (_companies.isNotEmpty) const SizedBox(height: 14),
                  if (_selectedCompanyId != null)
                    if (compact)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _searchField(),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonalIcon(
                              onPressed: () =>
                                  _loadProcesses(showLoading: true),
                              icon: const Icon(Icons.search_rounded),
                              label: const Text('Buscar'),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(child: _searchField()),
                          const SizedBox(width: 12),
                          FilledButton.tonalIcon(
                            onPressed: () => _loadProcesses(showLoading: true),
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Buscar'),
                          ),
                        ],
                      ),
                  const SizedBox(height: 20),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(48),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_errorMessage != null)
                    _ProcessesError(
                      message: _errorMessage!,
                      onRetry: _loadCompanies,
                    )
                  else if (_companies.isEmpty)
                    const _ProcessesEmptyState(
                      message: 'Primero registra una empresa activa.',
                    )
                  else if (_processes.isEmpty)
                    const _ProcessesEmptyState(
                      message: 'Aún no hay procesos para esta empresa.',
                    )
                  else
                    for (final process in _processes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ProcessCard(
                          process: process,
                          onEdit: () => _editProcess(process: process),
                          onArchive: () => _archiveProcess(process),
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

  Widget _searchField() => TextField(
    controller: _searchController,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => _loadProcesses(showLoading: true),
    decoration: const InputDecoration(
      labelText: 'Buscar procesos',
      hintText: 'Código, nombre, clasificación o responsable',
      prefixIcon: Icon(Icons.search_rounded),
      border: OutlineInputBorder(),
    ),
  );
}

class _ProcessCard extends StatelessWidget {
  const _ProcessCard({
    required this.process,
    required this.onEdit,
    required this.onArchive,
  });

  final ProcessRecord process;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${process.code} · ${process.name}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        process.classification,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar proceso',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Archivar proceso',
                  onPressed: onArchive,
                  icon: const Icon(Icons.archive_outlined),
                ),
              ],
            ),
            if (process.objective?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(process.objective!),
            ],
            if (process.responsible?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(
                'Responsable: ${process.responsible}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(
                  label: Text(_processStatusLabel(process.status)),
                  visualDensity: VisualDensity.compact,
                ),
                if (process.indicators?.isNotEmpty ?? false)
                  const Chip(
                    label: Text('Con indicadores'),
                    visualDensity: VisualDensity.compact,
                  ),
                if (process.risks?.isNotEmpty ?? false)
                  const Chip(
                    label: Text('Con riesgos'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcessesEmptyState extends StatelessWidget {
  const _ProcessesEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.account_tree_outlined,
            size: 40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ProcessesError extends StatelessWidget {
  const _ProcessesError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

// ============================================================================
// MODAL DE PROCESO (rediseñado)
// ============================================================================

class _ProcessFormDialog extends StatefulWidget {
  const _ProcessFormDialog({this.process});

  final ProcessRecord? process;

  @override
  State<_ProcessFormDialog> createState() => _ProcessFormDialogState();
}

class _ProcessFormDialogState extends State<_ProcessFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  late String _status;
  late String _classification ="";

  static const List<_ClassificationOption> _classifications = [
    _ClassificationOption(
      value: 'Estratégico',
      label: 'Estratégico',
      description: 'Direcciona la organización',
      icon: Icons.flag_outlined,
    ),
    _ClassificationOption(
      value: 'Misional',
      label: 'Misional',
      description: 'Genera valor al cliente',
      icon: Icons.star_outline_rounded,
    ),
    _ClassificationOption(
      value: 'Operativo',
      label: 'Operativo',
      description: 'Soporta la operación diaria',
      icon: Icons.settings_outlined,
    ),
    _ClassificationOption(
      value: 'Apoyo',
      label: 'Apoyo',
      description: 'Recursos y soporte interno',
      icon: Icons.support_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final process = widget.process;
    final values = <String, String>{
      'code': process?.code ?? '',
      'name': process?.name ?? '',
      'department': process?.department ?? '',
      'objective': process?.objective ?? '',
      'responsible': process?.responsible ?? '',
      'scope': process?.scope ?? '',
      'inputs': process?.inputs ?? '',
      'outputs': process?.outputs ?? '',
      'activities': process?.activities ?? '',
      'suppliers': process?.suppliers ?? '',
      'customers': process?.customers ?? '',
      'resources': process?.resources ?? '',
      'indicators': process?.indicators ?? '',
      'risks': process?.risks ?? '',
      'controls': process?.controls ?? '',
      'observations': process?.observations ?? '',
      'sortOrder': '${process?.sortOrder ?? 0}',
    };
    for (final entry in values.entries) {
      _controllers[entry.key] = TextEditingController(text: entry.value);
    }
    _status = process?.status ?? 'DRAFT';
    _classification = _normalizeClassification(
      process?.classification ?? 'Operativo',
    );
  }

  String _normalizeClassification(String value) {
    final lower = value.toLowerCase();
    for (final option in _classifications) {
      if (option.label.toLowerCase() == lower) {
        return option.value;
      }
    }
    return 'Operativo';
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final data = <String, Object?>{};
    for (final field in _processFields) {
      final value = _controllers[field.key]!.text.trim();
      data[field.key] = field.required
          ? value
          : value.isEmpty
          ? null
          : value;
    }
    data['classification'] = _classification;
    data['sortOrder'] = int.parse(_controllers['sortOrder']!.text.trim());
    data['status'] = _status;
    Navigator.pop(context, data);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.process != null;
    final theme = Theme.of(context);
    final isCompact = MediaQuery.of(context).size.width < 600;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 40,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      editing ? Icons.edit_rounded : Icons.add_rounded,
                      color: theme.colorScheme.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing ? 'Editar proceso' : 'Nuevo proceso',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          editing
                              ? 'Actualiza la caracterización del proceso'
                              : 'Completa la caracterización del proceso',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionTitle(
                        icon: Icons.info_outline_rounded,
                        title: 'Información general',
                      ),
                      const SizedBox(height: 12),
                      _FieldGrid(
                        children: [
                          _buildField('code'),
                          _buildField('name'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildField('department'),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.category_outlined,
                        title: 'Tipo de proceso',
                      ),
                      const SizedBox(height: 12),
                      _ClassificationSelector(
                        options: _classifications,
                        selected: _classification,
                        onChanged: (value) =>
                            setState(() => _classification = value),
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.description_outlined,
                        title: 'Caracterización',
                      ),
                      const SizedBox(height: 12),
                      _buildField('objective'),
                      const SizedBox(height: 12),
                      _FieldGrid(
                        children: [
                          _buildField('responsible'),
                          _buildField('sortOrder'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildField('scope'),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.swap_horiz_rounded,
                        title: 'Entradas y salidas',
                      ),
                      const SizedBox(height: 12),
                      _FieldGrid(
                        children: [
                          _buildField('inputs'),
                          _buildField('outputs'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.list_alt_rounded,
                        title: 'Actividades',
                      ),
                      const SizedBox(height: 12),
                      _buildField('activities'),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.people_outline_rounded,
                        title: 'Partes interesadas',
                      ),
                      const SizedBox(height: 12),
                      _FieldGrid(
                        children: [
                          _buildField('suppliers'),
                          _buildField('customers'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.insights_outlined,
                        title: 'Recursos, indicadores y riesgos',
                      ),
                      const SizedBox(height: 12),
                      _buildField('resources'),
                      const SizedBox(height: 12),
                      _buildField('indicators'),
                      const SizedBox(height: 12),
                      _buildField('risks'),
                      const SizedBox(height: 12),
                      _buildField('controls'),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.notes_rounded,
                        title: 'Observaciones y estado',
                      ),
                      const SizedBox(height: 12),
                      _buildField('observations'),
                      const SizedBox(height: 12),
                      _buildStatusSelector(theme),
                    ],
                  ),
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        editing ? Icons.save_rounded : Icons.check_rounded,
                      ),
                      label: Text(
                        editing ? 'Guardar cambios' : 'Crear proceso',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String key) {
    final field = _processFields.firstWhere((f) => f.key == key);
    return TextFormField(
      key: ValueKey('process-$key-field'),
      controller: _controllers[key],
      maxLines: field.maxLines,
      textCapitalization: key == 'code'
          ? TextCapitalization.characters
          : TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: field.label,
        alignLabelWithHint: field.maxLines > 1,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      validator: (value) {
        if (key == 'sortOrder') {
          final order = int.tryParse(value?.trim() ?? '');
          return order == null || order < 0
              ? 'Ingresa un número entero mayor o igual a cero'
              : null;
        }
        if (field.required && (value?.trim().isEmpty ?? true)) {
          return 'Este campo es obligatorio';
        }
        if (key == 'name' && (value?.trim().length ?? 0) < 2) {
          return 'Ingresa al menos 2 caracteres';
        }
        return null;
      },
    );
  }

  Widget _buildStatusSelector(ThemeData theme) {
    return DropdownButtonFormField<String>(
      initialValue: _status,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Estado',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest,
        prefixIcon: Icon(_statusIcon(_status)),
      ),
      items: const [
        DropdownMenuItem(value: 'DRAFT', child: Text('Borrador')),
        DropdownMenuItem(value: 'ACTIVE', child: Text('Activo')),
        DropdownMenuItem(value: 'INACTIVE', child: Text('Inactivo')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _status = value);
        }
      },
    );
  }

  IconData _statusIcon(String status) => switch (status) {
    'ACTIVE' => Icons.check_circle_outline_rounded,
    'INACTIVE' => Icons.pause_circle_outline_rounded,
    _ => Icons.edit_note_rounded,
  };
}

// ============================================================================
// WIDGETS AUXILIARES
// ============================================================================

class _ClassificationOption {
  const _ClassificationOption({
    required this.value,
    required this.label,
    required this.description,
    required this.icon,
  });

  final String value;
  final String label;
  final String description;
  final IconData icon;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Divider(color: theme.colorScheme.outlineVariant, height: 1),
        ),
      ],
    );
  }
}

class _FieldGrid extends StatelessWidget {
  const _FieldGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 560;
    if (isCompact || children.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            children[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            flex: children.length == 2 && i == 1 ? 2 : 1,
            child: children[i],
          ),
        ],
      ],
    );
  }
}

class _ClassificationSelector extends StatelessWidget {
  const _ClassificationSelector({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<_ClassificationOption> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 560;
    final theme = Theme.of(context);

    if (isCompact) {
      return Column(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _buildOption(context, options[i], theme),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildOption(context, options[0], theme)),
            const SizedBox(width: 8),
            Expanded(child: _buildOption(context, options[1], theme)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildOption(context, options[2], theme)),
            const SizedBox(width: 8),
            Expanded(child: _buildOption(context, options[3], theme)),
          ],
        ),
      ],
    );
  }

  Widget _buildOption(
    BuildContext context,
    _ClassificationOption option,
    ThemeData theme,
  ) {
    final isSelected = option.value == selected;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(option.value),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  option.icon,
                  size: 18,
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      option.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isSelected
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProcessField {
  const _ProcessField(
    this.key,
    this.label, {
    this.required = false,
    this.maxLines = 1,
  });

  final String key;
  final String label;
  final bool required;
  final int maxLines;
}

const _processFields = <_ProcessField>[
  _ProcessField('code', 'Código *', required: true),
  _ProcessField('name', 'Nombre *', required: true),
  _ProcessField('department', 'Departamento'),
  _ProcessField('objective', 'Objetivo', maxLines: 3),
  _ProcessField('responsible', 'Responsable'),
  _ProcessField('scope', 'Alcance', maxLines: 3),
  _ProcessField('inputs', 'Entradas', maxLines: 3),
  _ProcessField('outputs', 'Salidas', maxLines: 3),
  _ProcessField('activities', 'Actividades', maxLines: 4),
  _ProcessField('suppliers', 'Proveedores', maxLines: 3),
  _ProcessField('customers', 'Clientes internos o externos', maxLines: 3),
  _ProcessField('resources', 'Recursos', maxLines: 3),
  _ProcessField('indicators', 'Indicadores', maxLines: 3),
  _ProcessField('risks', 'Riesgos', maxLines: 3),
  _ProcessField('controls', 'Controles', maxLines: 3),
  _ProcessField('observations', 'Observaciones', maxLines: 3),
  _ProcessField('sortOrder', 'Orden de presentación'),
];

String _processStatusLabel(String status) => switch (status) {
  'ACTIVE' => 'Activo',
  'INACTIVE' => 'Inactivo',
  _ => 'Borrador',
};