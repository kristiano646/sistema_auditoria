import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/services/audit_service.dart';
import '../../core/services/audit_report_service.dart';
import '../../core/services/company_service.dart';
import '../../core/services/file_download.dart';
import '../../core/services/process_service.dart';
import '../../core/services/standards_service.dart';

class AuditsPage extends StatefulWidget {
  const AuditsPage({
    required this.auditService,
    required this.companyService,
    required this.standardsService,
    this.processService,
    super.key,
  });

  final AuditService auditService;
  final CompanyService companyService;
  final StandardsService standardsService;
  final ProcessService? processService;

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
        builder: (_) => _CreateAuditDialog(
          companies: companies,
          standards: standards,
          processService: widget.processService,
        ),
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

  Future<void> _addProcessToAudit() async {
    final audit = _selectedAudit;
    final processService = widget.processService;
    if (audit == null || processService == null) return;
    try {
      final existingIds = audit.processes.map((process) => process.id).toSet();
      final availableProcesses = (await processService.list(audit.companyId))
          .where(
            (process) =>
                process.status == 'ACTIVE' && !existingIds.contains(process.id),
          )
          .toList(growable: false);
      if (!mounted) return;
      if (availableProcesses.isEmpty) {
        _showMessage('No hay otros procesos activos para agregar.');
        return;
      }
      final processId = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Agregar proceso a la auditoría'),
          content: SizedBox(
            width: 480,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final process in availableProcesses)
                  ListTile(
                    leading: const Icon(Icons.account_tree_outlined),
                    title: Text('${process.code} · ${process.name}'),
                    subtitle: process.department == null
                        ? null
                        : Text(process.department!),
                    onTap: () => Navigator.pop(context, process.id),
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
        ),
      );
      if (processId == null) return;
      final updatedAudit = await widget.auditService.addProcess(
        audit.id,
        processId,
      );
      if (!mounted) return;
      setState(() {
        _selectedAudit = updatedAudit;
        _audits = [
          for (final existing in _audits)
            if (existing.id == updatedAudit.id) updatedAudit else existing,
        ];
      });
      _showMessage('Proceso agregado con sus preguntas preparadas.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo agregar un proceso a la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo agregar el proceso.', isError: true);
      }
    }
  }

  Future<void> _editAuditItem({AuditItem? item}) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AuditItemDialog(
        initialPrompt: item?.prompt,
        initialProcessId: item?.processId,
        initialDepartment: item?.department,
        initialNotes: item?.notes,
        processes: audit.processes,
      ),
    );
    if (values == null) {
      return;
    }

    try {
      if (item == null) {
        await widget.auditService.createItem(
          audit.id,
          values['prompt']! as String,
          processId: values['processId'] as String?,
          department: values['department'] as String?,
          notes: values['notes'] as String?,
        );
      } else {
        await widget.auditService.updateItem(audit.id, item.id, values);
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

  Future<void> _editAuditFinding({AuditFinding? finding}) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AuditFindingDialog(items: audit.items, finding: finding),
    );
    if (values == null) return;

    try {
      if (finding == null) {
        await widget.auditService.createFinding(audit.id, values);
      } else {
        await widget.auditService.updateFinding(audit.id, finding.id, values);
      }
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el hallazgo de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo guardar el hallazgo.', isError: true);
      }
    }
  }

  Future<void> _deleteAuditFinding(AuditFinding finding) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar hallazgo'),
        content: Text('¿Quieres eliminar ${finding.reference}?'),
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
    if (confirmed != true) return;
    try {
      await widget.auditService.deleteFinding(audit.id, finding.id);
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el hallazgo de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo eliminar el hallazgo.', isError: true);
      }
    }
  }

  Future<void> _exportAuditReport(
    AuditRecord audit, {
    required bool asPdf,
  }) async {
    final auditorCompanyName = await showDialog<String>(
      context: context,
      builder: (_) => _AuditReportCompanyDialog(
        initialCompanyName: audit.auditorCompanyName,
      ),
    );
    if (auditorCompanyName == null) return;

    try {
      final updatedAudit = await widget.auditService.update(audit.id, {
        'auditorCompanyName': auditorCompanyName,
      });
      final reportService = const AuditReportService();
      final bytes = asPdf
          ? await reportService.createPdf(
              updatedAudit,
              auditorCompanyName: auditorCompanyName,
            )
          : reportService.createDocx(
              updatedAudit,
              auditorCompanyName: auditorCompanyName,
            );
      final extension = asPdf ? 'pdf' : 'docx';
      final fileName = '${_safeFileName(audit.name)}-informe.$extension';
      await downloadFile(
        name: fileName,
        contentType: asPdf ? 'application/pdf' : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _selectedAudit = updatedAudit;
        _audits = [
          for (final existing in _audits)
            if (existing.id == updatedAudit.id) updatedAudit else existing,
        ];
      });
      _showMessage('Informe $extension generado para $auditorCompanyName.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo generar el informe de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo generar el informe.', isError: true);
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
    final nextStatus = switch (audit.status) {
      'DRAFT' => 'IN_PROGRESS',
      'IN_PROGRESS' => 'IN_REVIEW',
      'IN_REVIEW' => 'COMPLETED',
      _ => null,
    };
    final statusButton = PopupMenuButton<String>(
      tooltip: 'Avanzar etapa de auditoría',
      enabled: nextStatus != null,
      onSelected: (status) => _setAuditStatus(audit, status),
      itemBuilder: (context) => nextStatus == null
          ? const []
          : [
              PopupMenuItem(
                value: nextStatus,
                child: Text(_auditStatusActionLabel(nextStatus)),
              ),
            ],
      child: Chip(label: Text(_auditStatusLabel(audit.status))),
    );
    final archiveButton = IconButton(
      tooltip: 'Archivar auditoría',
      onPressed: () => _archiveAudit(audit),
      icon: const Icon(Icons.archive_outlined),
    );

    final processTabs = audit.processes;
    final tabNames = [
      'Todas',
      ...processTabs.map((process) => '${process.code} · ${process.name}'),
      'Resultados',
    ];
    final canAddQuestions = audit.status == 'IN_PROGRESS';
    final addProcessButton = OutlinedButton.icon(
      onPressed: canAddQuestions && widget.processService != null
          ? _addProcessToAudit
          : null,
      icon: const Icon(Icons.account_tree_outlined),
      label: const Text('Agregar proceso'),
    );
    final addButton = FilledButton.icon(
      onPressed: canAddQuestions ? () => _editAuditItem() : null,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Pregunta ad hoc'),
    );

    return DefaultTabController(
      length: tabNames.length,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 12),
            child: LayoutBuilder(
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
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runSpacing: 4,
                        children: [statusButton, archiveButton],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.processService != null) addProcessButton,
                          addButton,
                        ],
                      ),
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
                    const SizedBox(width: 8),
                    if (widget.processService != null) ...[
                      addProcessButton,
                      const SizedBox(width: 8),
                    ],
                    addButton,
                  ],
                );
              },
            ),
          ),
          if (tabNames.length > 1)
            TabBar(
              isScrollable: true,
              tabs: [
                for (final tabName in tabNames)
                  Tab(text: tabName == 'Todas' ? 'Todas' : tabName),
              ],
            ),
          Expanded(
            child: TabBarView(
              children: [
                _buildAuditItemsList(audit.items, audit),
                for (final process in processTabs)
                  _buildAuditItemsList(
                    audit.items
                        .where((item) => item.processId == process.id)
                        .toList(growable: false),
                    audit,
                  ),
                _buildAuditFindingsList(audit),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditItemsList(List<AuditItem> items, AuditRecord audit) {
    if (items.isEmpty) {
      return const _AuditItemsEmptyState();
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return _AuditItemCard(
          item: item,
          canEdit: audit.status == 'IN_PROGRESS',
          canClassify:
              audit.status == 'IN_REVIEW' || audit.status == 'COMPLETED',
          onEdit: () => _editAuditItem(item: item),
          onChooseClause: () => _chooseClause(item),
          onShowClause: () => _showClauseInfo(item),
          onStatusChanged: (status) => _setItemStatus(item, status),
          onDelete: () => _deleteAuditItem(item),
        );
      },
    );
  }

  Widget _buildAuditFindingsList(AuditRecord audit) {
    final itemsById = {for (final item in audit.items) item.id: item};
    final canReview =
        audit.status == 'IN_REVIEW' || audit.status == 'COMPLETED';
    final canExport = audit.status == 'COMPLETED';
    if (!canReview) {
      return ListView(
        key: const ValueKey('audit-results-list'),
        padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('El análisis final aún no está habilitado'),
              subtitle: Text(
                'Durante la ejecución registra evidencias en las preguntas. Al terminar, avanza a “Análisis final” para clasificar y consolidar los resultados.',
              ),
            ),
          ),
        ],
      );
    }
    return ListView(
      key: const ValueKey('audit-results-list'),
      padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final heading = Text(
              'Resultados consolidados: ${audit.findings.length}',
              style: Theme.of(context).textTheme.titleMedium,
            );
            final resultActions = <Widget>[
              if (canReview)
                FilledButton.icon(
                  onPressed: () => _editAuditFinding(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar resultado'),
                ),
              if (canExport) ...[
                OutlinedButton.icon(
                  onPressed: () => _exportAuditReport(audit, asPdf: true),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _exportAuditReport(audit, asPdf: false),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Word'),
                ),
              ],
            ];
            final reportButtons = Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: resultActions,
            );
            if (constraints.maxWidth < 500) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [heading, const SizedBox(height: 8), reportButtons],
              );
            }
            return Row(
              children: [
                Expanded(child: heading),
                reportButtons,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (canReview)
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              Chip(
                label: Text(
                  'NC: ${audit.findings.where((item) => item.type == 'NC').length}',
                ),
              ),
              Chip(
                label: Text(
                  'Conformidades: ${audit.findings.where((item) => item.type == 'CON').length}',
                ),
              ),
              Chip(
                label: Text(
                  'Observaciones: ${audit.findings.where((item) => item.type == 'OBS').length}',
                ),
              ),
              Chip(
                label: Text(
                  'OM: ${audit.findings.where((item) => item.type == 'OM').length}',
                ),
              ),
            ],
          ),
        if (canReview) const SizedBox(height: 12),
        if (audit.findings.isEmpty)
          const _AuditFindingsEmptyState()
        else
          for (final finding in audit.findings)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AuditFindingCard(
                finding: finding,
                item: itemsById[finding.itemId],
                onEdit: () => _editAuditFinding(finding: finding),
                onDelete: () => _deleteAuditFinding(finding),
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
    required this.canEdit,
    required this.canClassify,
    required this.onEdit,
    required this.onChooseClause,
    required this.onShowClause,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final AuditItem item;
  final bool canEdit;
  final bool canClassify;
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.prompt),
                      if (item.processName != null ||
                          item.department != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (item.processName != null) item.processName!,
                            if (item.department != null) item.department!,
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (item.source == 'GENERATED') ...[
                        const SizedBox(height: 4),
                        Text(
                          'Generada desde proceso y norma',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                      if (item.source == 'PREPARED') ...[
                        const SizedBox(height: 4),
                        Text(
                          'Preparada en PreAuditoría',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                      if (item.notes?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Evidencia / notas: ${item.notes}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: clause == null
                      ? 'Buscar cláusula relacionada'
                      : 'Ver cláusula ISO',
                  onPressed: onShowClause,
                  icon: const Icon(Icons.info_outline_rounded),
                ),
                IconButton(
                  tooltip: 'Editar punto',
                  onPressed: canEdit ? onEdit : null,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar punto',
                  onPressed: canEdit ? onDelete : null,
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
                if (canEdit)
                  TextButton.icon(
                    onPressed: onChooseClause,
                    icon: const Icon(Icons.link_rounded),
                    label: Text(
                      item.selectedClause == null
                          ? 'Elegir cláusula'
                          : 'Cambiar cláusula',
                    ),
                  ),
                if (canClassify)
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
                      if (value != null) onStatusChanged(value);
                    },
                  )
                else
                  Text(
                    'Clasificación: análisis final',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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
  const _CreateAuditDialog({
    required this.companies,
    required this.standards,
    this.processService,
  });

  final List<Company> companies;
  final List<IsoStandard> standards;
  final ProcessService? processService;

  @override
  State<_CreateAuditDialog> createState() => _CreateAuditDialogState();
}

class _CreateAuditDialogState extends State<_CreateAuditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _otherAuditorCompany = TextEditingController();
  late String _companyId = widget.companies.first.id;
  late String _standardId = widget.standards.first.id;
  String _auditorCompanyName = 'BCCOMPLY';
  List<ProcessRecord> _processes = const [];
  final Set<String> _selectedProcessIds = {};
  bool _isLoadingProcesses = false;

  @override
  void initState() {
    super.initState();
    _loadProcesses(_companyId);
  }

  @override
  void dispose() {
    _name.dispose();
    _otherAuditorCompany.dispose();
    super.dispose();
  }

  Future<void> _loadProcesses(String companyId) async {
    final service = widget.processService;
    if (service == null) return;
    setState(() {
      _isLoadingProcesses = true;
      _processes = const [];
      _selectedProcessIds.clear();
    });
    try {
      final processes = await service.list(companyId);
      if (mounted && companyId == _companyId) {
        setState(() {
          _processes = processes
              .where((process) => process.status == 'ACTIVE')
              .toList(growable: false);
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar procesos para la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudieron cargar los procesos.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingProcesses = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final auditorCompanyName = _auditorCompanyName == 'Otra'
        ? _otherAuditorCompany.text.trim()
        : _auditorCompanyName;
    Navigator.pop(context, <String, Object?>{
      'name': _name.text.trim(),
      'companyId': _companyId,
      'standardId': _standardId,
      'processIds': _selectedProcessIds.toList(growable: false),
      'auditorCompanyName': auditorCompanyName,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva auditoría'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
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
                      setState(() {
                        _companyId = value;
                        _processes = const [];
                        _selectedProcessIds.clear();
                      });
                      _loadProcesses(value);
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
                DropdownButtonFormField<String>(
                  initialValue: _auditorCompanyName,
                  decoration: const InputDecoration(
                    labelText: 'Compañía auditora',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'BCCOMPLY',
                      child: Text('BCCOMPLY'),
                    ),
                    DropdownMenuItem(value: 'OISEA', child: Text('OISEA')),
                    DropdownMenuItem(value: 'Otra', child: Text('Otra')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _auditorCompanyName = value);
                    }
                  },
                ),
                if (_auditorCompanyName == 'Otra')
                  TextFormField(
                    controller: _otherAuditorCompany,
                    maxLength: 160,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la compañía auditora',
                    ),
                    validator: (value) =>
                        _auditorCompanyName == 'Otra' &&
                            (value?.trim().isEmpty ?? true)
                        ? 'Escribe el nombre'
                        : null,
                  ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Procesos a auditar',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (_isLoadingProcesses)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  )
                else if (_processes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text('No hay procesos activos para esta empresa.'),
                  )
                else
                  for (final process in _processes)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _selectedProcessIds.contains(process.id),
                      title: Text('${process.code} · ${process.name}'),
                      subtitle: process.department == null
                          ? null
                          : Text(process.department!),
                      onChanged: (selected) => setState(() {
                        if (selected == true) {
                          _selectedProcessIds.add(process.id);
                        } else {
                          _selectedProcessIds.remove(process.id);
                        }
                      }),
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
  const _AuditItemDialog({
    required this.processes,
    this.initialPrompt,
    this.initialProcessId,
    this.initialDepartment,
    this.initialNotes,
  });

  final List<AuditProcessRecord> processes;
  final String? initialPrompt;
  final String? initialProcessId;
  final String? initialDepartment;
  final String? initialNotes;

  @override
  State<_AuditItemDialog> createState() => _AuditItemDialogState();
}

class _AuditItemDialogState extends State<_AuditItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _prompt = TextEditingController(text: widget.initialPrompt);
  late final _department = TextEditingController(
    text: widget.initialDepartment,
  );
  late final _notes = TextEditingController(text: widget.initialNotes);
  String? _processId;

  @override
  void initState() {
    super.initState();
    _processId = widget.initialProcessId;
  }

  @override
  void dispose() {
    _prompt.dispose();
    _department.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialPrompt != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar pregunta' : 'Agregar pregunta'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String?>(
                initialValue: _processId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Proceso'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Pregunta general, sin proceso'),
                  ),
                  for (final process in widget.processes)
                    DropdownMenuItem<String?>(
                      value: process.id,
                      child: Text(
                        '${process.code} · ${process.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  final selectedProcess = widget.processes
                      .where((process) => process.id == value)
                      .toList(growable: false);
                  setState(() {
                    _processId = value;
                    _department.text = selectedProcess.isEmpty
                        ? ''
                        : selectedProcess.first.department ?? '';
                  });
                },
              ),
              if (_processId == null)
                TextFormField(
                  controller: _department,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Departamento (opcional)',
                  ),
                )
              else if (_department.text.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Departamento: ${_department.text}'),
                  ),
                ),
              TextFormField(
                controller: _prompt,
                autofocus: true,
                maxLength: 1000,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '¿Qué se va a verificar?',
                  hintText:
                      'Describe el control, proceso o evidencia a revisar',
                ),
                validator: (value) => (value?.trim().length ?? 0) < 3
                    ? 'Describe el punto con al menos 3 caracteres'
                    : null,
              ),
              TextFormField(
                controller: _notes,
                maxLength: 2000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Evidencia / notas de ejecución',
                  hintText: 'Registra hechos observados y evidencias revisadas',
                ),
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
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, <String, Object?>{
                'prompt': _prompt.text.trim(),
                'processId': _processId,
                'department':
                    _processId == null && _department.text.trim().isNotEmpty
                    ? _department.text.trim()
                    : null,
                'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
              });
            }
          },
          child: Text(isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }
}

class _AuditFindingDialog extends StatefulWidget {
  const _AuditFindingDialog({required this.items, this.finding});

  final List<AuditItem> items;
  final AuditFinding? finding;

  @override
  State<_AuditFindingDialog> createState() => _AuditFindingDialogState();
}

class _AuditFindingDialogState extends State<_AuditFindingDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.finding?.title);
  late final _description = TextEditingController(
    text: widget.finding?.description,
  );
  late final _requirement = TextEditingController(
    text: widget.finding?.requirement,
  );
  late final _evidence = TextEditingController(text: widget.finding?.evidence);
  late final _actionPlan = TextEditingController(
    text: widget.finding?.actionPlan,
  );
  late String _type = widget.finding?.type ?? 'NC';
  late String? _itemId = widget.finding?.itemId;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _requirement.dispose();
    _evidence.dispose();
    _actionPlan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.finding != null;
    return AlertDialog(
      scrollable: true,
      title: Text(isEditing ? 'Editar hallazgo' : 'Agregar hallazgo'),
      content: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Clasificación'),
                items: const [
                  DropdownMenuItem(
                    value: 'NC',
                    child: Text('NC · No conformidad'),
                  ),
                  DropdownMenuItem(
                    value: 'CON',
                    child: Text('CON · Conformidad'),
                  ),
                  DropdownMenuItem(
                    value: 'OBS',
                    child: Text('OBS · Observación'),
                  ),
                  DropdownMenuItem(
                    value: 'OM',
                    child: Text('OM · Oportunidad de mejora'),
                  ),
                ],
                selectedItemBuilder: (context) => const [
                  Text('NC'),
                  Text('CON'),
                  Text('OBS'),
                  Text('OM'),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              DropdownButtonFormField<String?>(
                initialValue: _itemId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pregunta relacionada (opcional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Sin pregunta vinculada'),
                  ),
                  for (final item in widget.items)
                    DropdownMenuItem<String?>(
                      value: item.id,
                      child: Text(item.prompt, overflow: TextOverflow.ellipsis),
                    ),
                ],
                selectedItemBuilder: (context) => [
                  const Text(
                    'Sin pregunta vinculada',
                    overflow: TextOverflow.ellipsis,
                  ),
                  for (var index = 0; index < widget.items.length; index++)
                    Text(
                      'Pregunta ${index + 1}',
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
                onChanged: (value) => setState(() => _itemId = value),
              ),
              TextFormField(
                controller: _title,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? 'Ingresa un título'
                    : null,
              ),
              TextFormField(
                controller: _description,
                maxLength: 6000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción del hallazgo',
                ),
                validator: (value) => (value?.trim().length ?? 0) < 5
                    ? 'Describe el hallazgo'
                    : null,
              ),
              TextFormField(
                controller: _requirement,
                maxLength: 6000,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Requisito o criterio',
                ),
              ),
              TextFormField(
                controller: _evidence,
                maxLength: 6000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Evidencia objetiva',
                ),
                validator: (value) => (value?.trim().length ?? 0) < 5
                    ? 'Registra la evidencia objetiva'
                    : null,
              ),
              TextFormField(
                controller: _actionPlan,
                maxLength: 6000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Plan de contingencia / acción correctiva',
                ),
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
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, <String, Object?>{
                'type': _type,
                'itemId': _itemId,
                'title': _title.text.trim(),
                'description': _description.text.trim(),
                'requirement': _requirement.text.trim().isEmpty
                    ? null
                    : _requirement.text.trim(),
                'evidence': _evidence.text.trim(),
                'actionPlan': _actionPlan.text.trim().isEmpty
                    ? null
                    : _actionPlan.text.trim(),
              });
            }
          },
          child: Text(isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }
}

class _AuditReportCompanyDialog extends StatefulWidget {
  const _AuditReportCompanyDialog({this.initialCompanyName});

  final String? initialCompanyName;

  @override
  State<_AuditReportCompanyDialog> createState() =>
      _AuditReportCompanyDialogState();
}

class _AuditReportCompanyDialogState extends State<_AuditReportCompanyDialog> {
  late final _otherCompany = TextEditingController(
    text:
        widget.initialCompanyName == 'BCCOMPLY' ||
            widget.initialCompanyName == 'OISEA'
        ? ''
        : widget.initialCompanyName ?? '',
  );
  late String _company = switch (widget.initialCompanyName) {
    'BCCOMPLY' => 'BCCOMPLY',
    'OISEA' => 'OISEA',
    _ => 'Otra',
  };

  @override
  void dispose() {
    _otherCompany.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Compañía auditora del informe'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _company,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Compañía auditora'),
              items: const [
                DropdownMenuItem(value: 'BCCOMPLY', child: Text('BCCOMPLY')),
                DropdownMenuItem(value: 'OISEA', child: Text('OISEA')),
                DropdownMenuItem(value: 'Otra', child: Text('Otra')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _company = value);
              },
            ),
            if (_company == 'Otra')
              TextField(
                controller: _otherCompany,
                autofocus: true,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la compañía',
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final companyName = _company == 'Otra'
                ? _otherCompany.text.trim()
                : _company;
            if (companyName.isNotEmpty) {
              Navigator.pop(context, companyName);
            }
          },
          child: const Text('Generar informe'),
        ),
      ],
    );
  }
}

class _AuditFindingCard extends StatelessWidget {
  const _AuditFindingCard({
    required this.finding,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final AuditFinding finding;
  final AuditItem? item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, color) = switch (finding.type) {
      'NC' => ('No conformidad', colors.error),
      'CON' => ('Conformidad', colors.primary),
      'OBS' => ('Observación', colors.secondary),
      _ => ('Oportunidad de mejora', colors.tertiary),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${finding.reference} · ${finding.title}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Editar hallazgo',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar hallazgo',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Chip(
              label: Text(label),
              labelStyle: TextStyle(color: color),
              side: BorderSide(color: color),
            ),
            Text(finding.description),
            if (finding.requirement?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text('Criterio: ${finding.requirement}'),
            ],
            const SizedBox(height: 8),
            Text(
              'Evidencia: ${finding.evidence}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (finding.actionPlan?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text('Plan de acción: ${finding.actionPlan}'),
            ],
            if (item != null) ...[
              const SizedBox(height: 8),
              Text(
                'Pregunta relacionada: ${item!.prompt}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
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

class _AuditFindingsEmptyState extends StatelessWidget {
  const _AuditFindingsEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: Text(
          'Aún no hay hallazgos. Registra evidencia y confirma su clasificación.',
          textAlign: TextAlign.center,
        ),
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
  'IN_REVIEW' => 'Análisis final',
  'COMPLETED' => 'Completada',
  _ => 'Borrador',
};

String _auditStatusActionLabel(String status) => switch (status) {
  'IN_PROGRESS' => 'Iniciar ejecución',
  'IN_REVIEW' => 'Iniciar análisis final',
  'COMPLETED' => 'Cerrar auditoría',
  _ => 'Avanzar',
};

String _safeFileName(String value) {
  final normalized = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return normalized.isEmpty ? 'auditoria' : normalized;
}
