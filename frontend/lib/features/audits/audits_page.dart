import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/services/audit_service.dart';
import '../../core/services/company_service.dart';
import '../../core/services/standards_service.dart';

class AuditsPage extends StatefulWidget {
  const AuditsPage({
    required this.auditService,
    required this.companyService,
    required this.standardsService,
    super.key,
  });

  final AuditService auditService;
  final CompanyService companyService;
  final StandardsService standardsService;

  @override
  State<AuditsPage> createState() => _AuditsPageState();
}

class _AuditsPageState extends State<AuditsPage> {
  List<AuditRecord> _audits = const [];
  AuditRecord? _selectedAudit;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAudits();
  }

  Future<void> _loadAudits({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final audits = await widget.auditService.list();
      if (mounted) {
        setState(() {
          _audits = audits;
          _errorMessage = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar las auditorías',
        name: 'KrisSoft.Audits',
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

  Future<void> _openAudit(AuditRecord audit) async {
    try {
      final detail = await widget.auditService.get(audit.id);
      if (mounted) {
        setState(() => _selectedAudit = detail);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo abrir la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo cargar la auditoría.', isError: true);
      }
    }
  }

  Future<void> _createAudit() async {
    try {
      final companies = (await widget.companyService.list())
          .where((company) => company.isActive)
          .toList(growable: false);
      final standards = (await widget.standardsService.list())
          .where(
            (standard) => standard.isActive && standard.pdfFileName != null,
          )
          .toList(growable: false);

      if (!mounted) {
        return;
      }
      if (companies.isEmpty) {
        _showMessage('Primero crea una empresa activa.', isError: true);
        return;
      }
      if (standards.isEmpty) {
        _showMessage(
          'Primero carga el PDF de una norma ISO activa.',
          isError: true,
        );
        return;
      }

      final data = await showDialog<Map<String, Object?>>(
        context: context,
        builder: (_) =>
            _CreateAuditDialog(companies: companies, standards: standards),
      );
      if (data == null) {
        return;
      }

      final audit = await widget.auditService.create(data);
      await _loadAudits(showLoading: false);
      if (mounted) {
        await _openAudit(audit);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo crear la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo crear la auditoría.', isError: true);
      }
    }
  }

  Future<void> _renameAudit(AuditRecord audit) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _AuditNameDialog(initialName: audit.name),
    );
    if (name == null || name == audit.name) {
      return;
    }
    await _updateAudit(audit.id, {'name': name});
  }

  Future<void> _setAuditStatus(AuditRecord audit, String status) async {
    await _updateAudit(audit.id, {'status': status});
  }

  Future<void> _updateAudit(String id, Map<String, Object?> data) async {
    try {
      final audit = await widget.auditService.update(id, data);
      await _loadAudits(showLoading: false);
      if (mounted && _selectedAudit?.id == audit.id) {
        setState(() => _selectedAudit = audit);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo actualizar la auditoría.', isError: true);
      }
    }
  }

  Future<void> _archiveAudit(AuditRecord audit) async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archivar auditoría'),
        content: Text('¿Quieres archivar “${audit.name}”?'),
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
      await widget.auditService.archive(audit.id);
      if (mounted) {
        setState(() => _selectedAudit = null);
      }
      await _loadAudits(showLoading: false);
      if (mounted) {
        _showMessage('Auditoría archivada');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo archivar la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo archivar la auditoría.', isError: true);
      }
    }
  }

  Future<void> _editAuditItem({AuditItem? item}) async {
    final prompt = await showDialog<String>(
      context: context,
      builder: (_) => _AuditItemDialog(initialPrompt: item?.prompt),
    );
    final audit = _selectedAudit;
    if (prompt == null || audit == null) {
      return;
    }

    try {
      if (item == null) {
        await widget.auditService.createItem(audit.id, prompt);
      } else {
        await widget.auditService.updateItem(audit.id, item.id, {
          'prompt': prompt,
        });
      }
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el punto de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage(
          'No se pudo guardar el punto de auditoría.',
          isError: true,
        );
      }
    }
  }

  Future<void> _setItemStatus(AuditItem item, String status) async {
    final audit = _selectedAudit;
    if (audit == null) {
      return;
    }
    try {
      await widget.auditService.updateItem(audit.id, item.id, {
        'status': status,
      });
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar el punto de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage(
          'No se pudo actualizar el punto de auditoría.',
          isError: true,
        );
      }
    }
  }

  Future<void> _chooseClause(AuditItem item) async {
    final audit = _selectedAudit;
    if (audit == null) {
      return;
    }
    try {
      final suggestions = await widget.auditService.suggestions(
        audit.id,
        item.id,
      );
      if (!mounted) {
        return;
      }
      if (suggestions.isEmpty) {
        _showMessage(
          'No se encontraron cláusulas relacionadas.',
          isError: true,
        );
        return;
      }

      final clauseId = await showDialog<String>(
        context: context,
        builder: (_) => _ClauseSuggestionsDialog(suggestions: suggestions),
      );
      if (clauseId == null) {
        return;
      }

      await widget.auditService.updateItem(audit.id, item.id, {
        'selectedClauseId': clauseId,
      });
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron buscar cláusulas para la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudieron cargar las sugerencias.', isError: true);
      }
    }
  }

  Future<void> _showClauseInfo(AuditItem item) async {
    final clause = item.selectedClause ?? item.suggestedClause;
    if (clause == null) {
      await _chooseClause(item);
      return;
    }

    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${clause.code} · ${clause.title}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 560),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Página ${clause.page} · ${item.selectedClause == null ? 'Sugerencia por confirmar' : 'Cláusula confirmada'}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 16),
                SelectableText(clause.content),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAuditItem(AuditItem item) async {
    final audit = _selectedAudit;
    if (audit == null) {
      return;
    }
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar punto'),
        content: Text('¿Quieres eliminar “${item.prompt}”?'),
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
    if (shouldDelete != true) {
      return;
    }

    try {
      await widget.auditService.deleteItem(audit.id, item.id);
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el punto de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage(
          'No se pudo eliminar el punto de auditoría.',
          isError: true,
        );
      }
    }
  }

  Future<void> _reloadSelectedAudit() async {
    final audit = _selectedAudit;
    if (audit == null) {
      return;
    }
    try {
      final refreshed = await widget.auditService.get(audit.id);
      if (mounted) {
        setState(() => _selectedAudit = refreshed);
        await _loadAudits(showLoading: false);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar la vista de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage(
          'No se pudo actualizar la vista de auditoría.',
          isError: true,
        );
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
    return _selectedAudit == null ? _buildAuditList() : _buildAuditDetail();
  }

  Widget _buildAuditList() {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 560 ? 16.0 : 28.0;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Auditorías',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Planifica verificaciones y vincula cada punto con su cláusula ISO.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final createButton = FilledButton.icon(
          onPressed: _createAudit,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nueva auditoría'),
        );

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
                  if (constraints.maxWidth < 560)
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
                  const SizedBox(height: 22),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(48),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_errorMessage != null)
                    _AuditError(message: _errorMessage!, onRetry: _loadAudits)
                  else if (_audits.isEmpty)
                    const _AuditEmptyState()
                  else
                    for (final audit in _audits)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _AuditCard(
                          audit: audit,
                          onOpen: () => _openAudit(audit),
                          onArchive: () => _archiveAudit(audit),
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

  Widget _buildAuditDetail() {
    final audit = _selectedAudit!;
    final theme = Theme.of(context);
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          audit.name,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '${audit.companyName} · ${audit.standardCode} ${audit.standardVersion}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final backButton = IconButton(
      tooltip: 'Volver a auditorías',
      onPressed: () => setState(() => _selectedAudit = null),
      icon: const Icon(Icons.arrow_back_rounded),
    );
    final editButton = IconButton(
      tooltip: 'Editar nombre',
      onPressed: () => _renameAudit(audit),
      icon: const Icon(Icons.edit_outlined),
    );
    final statusButton = PopupMenuButton<String>(
      tooltip: 'Estado de auditoría',
      initialValue: audit.status,
      onSelected: (status) => _setAuditStatus(audit, status),
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'DRAFT', child: Text('Borrador')),
        PopupMenuItem(value: 'IN_PROGRESS', child: Text('En progreso')),
        PopupMenuItem(value: 'COMPLETED', child: Text('Completada')),
      ],
      child: Chip(label: Text(_auditStatusLabel(audit.status))),
    );
    final archiveButton = IconButton(
      tooltip: 'Archivar auditoría',
      onPressed: () => _archiveAudit(audit),
      icon: const Icon(Icons.archive_outlined),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 36),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      backButton,
                      const SizedBox(width: 8),
                      Expanded(child: title),
                      editButton,
                    ],
                  ),
                  Row(children: [statusButton, const Spacer(), archiveButton]),
                ],
              );
            }

            return Row(
              children: [
                backButton,
                const SizedBox(width: 8),
                Expanded(child: title),
                editButton,
                statusButton,
                archiveButton,
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final heading = Text(
              'Puntos de verificación',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            );
            final addButton = FilledButton.icon(
              onPressed: () => _editAuditItem(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agregar punto'),
            );

            if (constraints.maxWidth < 480) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: addButton),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: heading),
                addButton,
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        if (audit.items.isEmpty)
          const _AuditItemsEmptyState()
        else
          for (final item in audit.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AuditItemCard(
                item: item,
                onEdit: () => _editAuditItem(item: item),
                onChooseClause: () => _chooseClause(item),
                onShowClause: () => _showClauseInfo(item),
                onStatusChanged: (status) => _setItemStatus(item, status),
                onDelete: () => _deleteAuditItem(item),
              ),
            ),
      ],
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({
    required this.audit,
    required this.onOpen,
    required this.onArchive,
  });

  final AuditRecord audit;
  final VoidCallback onOpen;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onOpen,
        leading: Icon(
          Icons.fact_check_outlined,
          color: theme.colorScheme.primary,
        ),
        title: Text(audit.name),
        subtitle: Text(
          '${audit.companyName} · ${audit.standardCode} ${audit.standardVersion} · ${audit.itemCount} puntos',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(label: Text(_auditStatusLabel(audit.status))),
            IconButton(
              tooltip: 'Archivar auditoría',
              onPressed: onArchive,
              icon: const Icon(Icons.archive_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditItemCard extends StatelessWidget {
  const _AuditItemCard({
    required this.item,
    required this.onEdit,
    required this.onChooseClause,
    required this.onShowClause,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final AuditItem item;
  final VoidCallback onEdit;
  final VoidCallback onChooseClause;
  final VoidCallback onShowClause;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clause = item.selectedClause ?? item.suggestedClause;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(item.prompt)),
                IconButton(
                  tooltip: clause == null
                      ? 'Buscar cláusula relacionada'
                      : 'Ver cláusula ISO',
                  onPressed: onShowClause,
                  icon: const Icon(Icons.info_outline_rounded),
                ),
                IconButton(
                  tooltip: 'Editar punto',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar punto',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (clause != null)
                  Text(
                    '${item.selectedClause == null ? 'Sugerida' : 'Vinculada'}: ${clause.code} · ${clause.title}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Text(
                    'Sin cláusula vinculada',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                TextButton.icon(
                  onPressed: onChooseClause,
                  icon: const Icon(Icons.link_rounded),
                  label: Text(
                    item.selectedClause == null
                        ? 'Elegir cláusula'
                        : 'Cambiar cláusula',
                  ),
                ),
                DropdownButton<String>(
                  value: item.status,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                      value: 'PENDING',
                      child: Text('Pendiente'),
                    ),
                    DropdownMenuItem(
                      value: 'COMPLIANT',
                      child: Text('Conforme'),
                    ),
                    DropdownMenuItem(
                      value: 'NON_COMPLIANT',
                      child: Text('No conforme'),
                    ),
                    DropdownMenuItem(
                      value: 'NOT_APPLICABLE',
                      child: Text('No aplica'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onStatusChanged(value);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateAuditDialog extends StatefulWidget {
  const _CreateAuditDialog({required this.companies, required this.standards});

  final List<Company> companies;
  final List<IsoStandard> standards;

  @override
  State<_CreateAuditDialog> createState() => _CreateAuditDialogState();
}

class _CreateAuditDialogState extends State<_CreateAuditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late String _companyId = widget.companies.first.id;
  late String _standardId = widget.standards.first.id;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.pop(context, <String, Object?>{
      'name': _name.text.trim(),
      'companyId': _companyId,
      'standardId': _standardId,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva auditoría'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 160,
                decoration: const InputDecoration(labelText: 'Nombre *'),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? 'Ingresa al menos 2 caracteres'
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _companyId,
                decoration: const InputDecoration(labelText: 'Empresa *'),
                items: [
                  for (final company in widget.companies)
                    DropdownMenuItem(
                      value: company.id,
                      child: Text(company.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _companyId = value);
                  }
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: _standardId,
                decoration: const InputDecoration(labelText: 'Norma ISO *'),
                items: [
                  for (final standard in widget.standards)
                    DropdownMenuItem(
                      value: standard.id,
                      child: Text(
                        '${standard.code} · ${standard.version}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _standardId = value);
                  }
                },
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
        FilledButton(onPressed: _submit, child: const Text('Crear auditoría')),
      ],
    );
  }
}

class _AuditNameDialog extends StatefulWidget {
  const _AuditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_AuditNameDialog> createState() => _AuditNameDialogState();
}

class _AuditNameDialogState extends State<_AuditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar auditoría'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _name,
          autofocus: true,
          maxLength: 160,
          decoration: const InputDecoration(labelText: 'Nombre'),
          validator: (value) => (value?.trim().length ?? 0) < 2
              ? 'Ingresa al menos 2 caracteres'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _name.text.trim());
            }
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _AuditItemDialog extends StatefulWidget {
  const _AuditItemDialog({this.initialPrompt});

  final String? initialPrompt;

  @override
  State<_AuditItemDialog> createState() => _AuditItemDialogState();
}

class _AuditItemDialogState extends State<_AuditItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _prompt = TextEditingController(text: widget.initialPrompt);

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialPrompt != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar punto' : 'Agregar punto de verificación'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _prompt,
          autofocus: true,
          maxLength: 1000,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: '¿Qué se va a verificar?',
            hintText: 'Describe el control, proceso o evidencia a revisar',
          ),
          validator: (value) => (value?.trim().length ?? 0) < 3
              ? 'Describe el punto con al menos 3 caracteres'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _prompt.text.trim());
            }
          },
          child: Text(isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }
}

class _ClauseSuggestionsDialog extends StatelessWidget {
  const _ClauseSuggestionsDialog({required this.suggestions});

  final List<ClauseSuggestion> suggestions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Cláusulas sugeridas'),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final suggestion in suggestions)
              ListTile(
                title: Text(
                  '${suggestion.clause.code} · ${suggestion.clause.title}',
                ),
                subtitle: Text(
                  'Página ${suggestion.clause.page} · Coincidencia de texto ${(suggestion.score * 100).round()}%',
                  style: theme.textTheme.bodySmall,
                ),
                onTap: () => Navigator.pop(context, suggestion.clause.id),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

class _AuditEmptyState extends StatelessWidget {
  const _AuditEmptyState();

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
            Icons.fact_check_outlined,
            size: 42,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            'Aún no hay auditorías en este espacio',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Crea una auditoría para organizar los puntos que vas a verificar.',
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

class _AuditItemsEmptyState extends StatelessWidget {
  const _AuditItemsEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: Text('Agrega puntos de verificación para comenzar.'),
      ),
    );
  }
}

class _AuditError extends StatelessWidget {
  const _AuditError({required this.message, required this.onRetry});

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

String _auditStatusLabel(String status) => switch (status) {
  'IN_PROGRESS' => 'En progreso',
  'COMPLETED' => 'Completada',
  _ => 'Borrador',
};
