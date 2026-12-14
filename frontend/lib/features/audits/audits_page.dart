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

  // --------------------------------------------------------------------------
  // Carga y refresco
  // --------------------------------------------------------------------------

  Future<void> _loadAudits({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final audits = await widget.auditService.list();
      if (!mounted) return;
      setState(() {
        _audits = audits;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar las auditorías',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'No se pudo conectar con el servidor. Intenta de nuevo.',
      );
    } finally {
      if (mounted && showLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _reloadSelectedAudit() async {
    final audit = _selectedAudit;
    if (audit == null) return;
    try {
      final refreshed = await widget.auditService.get(audit.id);
      if (!mounted) return;
      setState(() => _selectedAudit = refreshed);
      await _loadAudits(showLoading: false);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar la vista de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage(
        'No se pudo actualizar la vista de auditoría.',
        isError: true,
      );
    }
  }

  // --------------------------------------------------------------------------
  // Guardas de estado
  // --------------------------------------------------------------------------

  bool _requireInProgress() {
    final audit = _selectedAudit;
    if (audit == null) return false;
    if (audit.status != 'IN_PROGRESS') {
      _showMessage(
        'Esta acción solo está disponible durante la ejecución.',
        isError: true,
      );
      return false;
    }
    return true;
  }

  // --------------------------------------------------------------------------
  // Apertura / creación / edición de auditoría
  // --------------------------------------------------------------------------

  Future<void> _openAudit(AuditRecord audit) async {
    try {
      final detail = await widget.auditService.get(audit.id);
      if (!mounted) return;
      setState(() => _selectedAudit = detail);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo abrir la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo cargar la auditoría.', isError: true);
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

      if (!mounted) return;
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
      if (data == null || !mounted) return;

      final audit = await widget.auditService.create(data);
      await _loadAudits(showLoading: false);
      if (!mounted) return;
      await _openAudit(audit);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo crear la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo crear la auditoría.', isError: true);
    }
  }

  Future<void> _renameAudit(AuditRecord audit) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _AuditNameDialog(initialName: audit.name),
    );
    if (name == null || name == audit.name || !mounted) return;
    await _updateAudit(audit.id, {'name': name});
  }

  Future<void> _setAuditStatus(AuditRecord audit, String status) async {
    if (audit.status == status) return;
    await _updateAudit(audit.id, {'status': status});
  }

  Future<void> _updateAudit(String id, Map<String, Object?> data) async {
    try {
      final audit = await widget.auditService.update(id, data);
      await _loadAudits(showLoading: false);
      if (!mounted) return;
      if (_selectedAudit?.id == audit.id) {
        setState(() => _selectedAudit = audit);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo actualizar la auditoría.', isError: true);
    }
  }

  Future<void> _archiveAudit(AuditRecord audit) async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Archivar auditoría'),
        content: Text('¿Quieres archivar “${audit.name}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (shouldArchive != true || !mounted) return;

    try {
      await widget.auditService.archive(audit.id);
      if (!mounted) return;
      setState(() => _selectedAudit = null);
      await _loadAudits(showLoading: false);
      if (!mounted) return;
      _showMessage('Auditoría archivada');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo archivar la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo archivar la auditoría.', isError: true);
    }
  }

  // --------------------------------------------------------------------------
  // Procesos e ítems
  // --------------------------------------------------------------------------

  Future<void> _addProcessToAudit() async {
    final audit = _selectedAudit;
    final processService = widget.processService;
    if (audit == null || processService == null) return;
    if (audit.status != 'IN_PROGRESS') {
      _showMessage(
        'Solo puedes agregar procesos durante la ejecución.',
        isError: true,
      );
      return;
    }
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
        builder: (context) => _ProcessPickerDialog(
          processes: availableProcesses,
        ),
      );
      if (processId == null || !mounted) return;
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
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo agregar un proceso a la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo agregar el proceso.', isError: true);
    }
  }

  Future<void> _editAuditItem({AuditItem? item}) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    if (audit.status != 'IN_PROGRESS') {
      _showMessage(
        'Las preguntas solo se modifican durante la ejecución.',
        isError: true,
      );
      return;
    }
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AuditItemDialog(
        initialPrompt: item?.prompt,
        initialProcessId: item?.processId,
        initialDepartment: item?.department,
        initialResponse: item?.response,
        initialNotes: item?.notes,
        processes: audit.processes,
      ),
    );
    if (values == null || !mounted) return;

    try {
      if (item == null) {
        await widget.auditService.createItem(
          audit.id,
          values['prompt']! as String,
          processId: values['processId'] as String?,
          department: values['department'] as String?,
          response: values['response'] as String?,
          notes: values['notes'] as String?,
        );
      } else {
        await widget.auditService.updateItem(audit.id, item.id, values);
      }
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el punto de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage(
        'No se pudo guardar el punto de auditoría.',
        isError: true,
      );
    }
  }

  Future<void> _saveItemOpinion(
    AuditItem item, {
    required String? response,
    required String? notes,
  }) async {
    if (!_requireInProgress()) return;
    final audit = _selectedAudit!;
    try {
      await widget.auditService.updateItem(audit.id, item.id, {
        'response': response,
        'notes': notes,
      });
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la opinión del punto',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo guardar la opinión.', isError: true);
    }
  }

  Future<void> _classifyItem(AuditItem item, String status) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    if (audit.status != 'IN_REVIEW') {
      _showMessage(
        'La clasificación de preguntas se habilita durante el análisis final.',
        isError: true,
      );
      return;
    }
    try {
      await widget.auditService.updateItem(audit.id, item.id, {
        'status': status,
      });
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo clasificar el punto',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo clasificar el punto.', isError: true);
    }
  }

  Future<void> _chooseClause(AuditItem item) async {
    if (!_requireInProgress()) return;
    final audit = _selectedAudit!;
    try {
      final suggestions = await widget.auditService.suggestions(
        audit.id,
        item.id,
      );
      if (!mounted) return;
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
      if (clauseId == null || !mounted) return;

      await widget.auditService.updateItem(audit.id, item.id, {
        'selectedClauseId': clauseId,
      });
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron buscar cláusulas para la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudieron cargar las sugerencias.', isError: true);
    }
  }

  Future<void> _showClauseInfo(AuditItem item) async {
    final clause = item.selectedClause ?? item.suggestedClause;
    if (clause == null) {
      await _chooseClause(item);
      return;
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) => _ClauseInfoDialog(
        clause: clause,
        confirmed: item.selectedClause != null,
      ),
    );
  }

  Future<void> _deleteAuditItem(AuditItem item) async {
    if (!_requireInProgress()) return;
    final audit = _selectedAudit!;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar punto'),
        content: Text('¿Quieres eliminar “${item.prompt}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      await widget.auditService.deleteItem(audit.id, item.id);
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el punto de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage(
        'No se pudo eliminar el punto de auditoría.',
        isError: true,
      );
    }
  }

  // --------------------------------------------------------------------------
  // Hallazgos (válidos en IN_REVIEW)
  // --------------------------------------------------------------------------

  Future<void> _editAuditFinding({
    AuditFinding? finding,
    AuditItem? item,
  }) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    if (audit.status != 'IN_REVIEW') {
      _showMessage(
        'Los hallazgos se consolidan durante el análisis final.',
        isError: true,
      );
      return;
    }
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AuditFindingDialog(
        items: audit.items,
        finding: finding,
        initialItemId: item?.id ?? finding?.itemId,
        initialType: finding?.type ?? _findingTypeForStatus(item?.status),
      ),
    );
    if (values == null || !mounted) return;

    try {
      if (finding == null) {
        await widget.auditService.createFinding(audit.id, values);
      } else {
        await widget.auditService.updateFinding(audit.id, finding.id, values);
      }
      await _reloadSelectedAudit();
      if (!mounted) return;
      _showMessage(
        finding == null
            ? 'Hallazgo documentado correctamente'
            : 'Hallazgo actualizado',
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el hallazgo de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo guardar el hallazgo.', isError: true);
    }
  }

  Future<void> _deleteAuditFinding(AuditFinding finding) async {
    final audit = _selectedAudit;
    if (audit == null) return;
    if (audit.status != 'IN_REVIEW') {
      _showMessage(
        'Los hallazgos solo se modifican durante el análisis final.',
        isError: true,
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar hallazgo'),
        content: Text('¿Quieres eliminar ${finding.reference}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.auditService.deleteFinding(audit.id, finding.id);
      await _reloadSelectedAudit();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el hallazgo de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo eliminar el hallazgo.', isError: true);
    }
  }

  // --------------------------------------------------------------------------
  // Exportación
  // --------------------------------------------------------------------------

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
    if (auditorCompanyName == null || !mounted) return;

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
        contentType: asPdf
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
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
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo generar el informe de auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _showMessage('No se pudo generar el informe.', isError: true);
    }
  }

  // --------------------------------------------------------------------------
  // Utilidades
  // --------------------------------------------------------------------------

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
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

  // --------------------------------------------------------------------------
  // Build principal
  // --------------------------------------------------------------------------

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
              'Ejecución, análisis y cierre de auditorías.',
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
                        key: ValueKey('audit-${audit.id}'),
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

    final statusButton = _AuditStatusSelector(
      currentStatus: audit.status,
      onChanged: (status) => _setAuditStatus(audit, status),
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
    final canEditQuestions = audit.status == 'IN_PROGRESS';
    final addProcessButton = OutlinedButton.icon(
      onPressed: canEditQuestions && widget.processService != null
          ? _addProcessToAudit
          : null,
      icon: const Icon(Icons.account_tree_outlined),
      label: const Text('Agregar proceso'),
    );
    final addButton = FilledButton.icon(
      onPressed: canEditQuestions ? () => _editAuditItem() : null,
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
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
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
                    const SizedBox(width: 8),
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
                for (final tabName in tabNames) Tab(text: tabName),
              ],
            ),
          Expanded(
            child: Column(
              children: [
                if (!canEditQuestions)
                  _ReadOnlyBanner(status: audit.status),
                Expanded(
                  child: TabBarView(
                    key: ValueKey(
                      'tabview-${audit.id}-${audit.status}-${audit.findings.length}',
                    ),
                    children: [
                      _buildAuditItemsList(
                        audit.items,
                        audit,
                        keyPrefix: 'all',
                      ),
                      for (final process in processTabs)
                        _buildAuditItemsList(
                          audit.items
                              .where((item) => item.processId == process.id)
                              .toList(growable: false),
                          audit,
                          keyPrefix: 'proc-${process.id}',
                        ),
                      _buildAuditFindingsList(audit),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditItemsList(
  List<AuditItem> items,
  AuditRecord audit, {
  required String keyPrefix,
}) {
  if (items.isEmpty) return const _AuditItemsEmptyState();

  final canEditOpinion = audit.status == 'IN_PROGRESS';
  final canClassify = audit.status == 'IN_REVIEW';

  // Mapa: itemId -> hallazgo asociado
  final findingsByItem = <String, AuditFinding>{};
  for (final f in audit.findings) {
    if (f.itemId != null) findingsByItem[f.itemId!] = f;
  }

  return ListView.separated(
    key: ValueKey('items-list-$keyPrefix-${audit.id}'),
    padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: 12),
    itemBuilder: (context, index) {
      final item = items[index];
      final finding = findingsByItem[item.id];
      return _AuditItemCard(
        key: ValueKey('item-${item.id}-${audit.status}-${finding?.id ?? 'none'}'),
        item: item,
        finding: finding, // ← nuevo
        canEdit: canEditOpinion,
        canClassify: canClassify,
        onEdit: () => _editAuditItem(item: item),
        onChooseClause: () => _chooseClause(item),
        onShowClause: () => _showClauseInfo(item),
        onSaveOpinion: (response, notes) => _saveItemOpinion(
          item,
          response: response,
          notes: notes,
        ),
        onClassify: (status) => _classifyItem(item, status),
        onDelete: () => _deleteAuditItem(item),
        onFinding: () => finding == null
            ? _editAuditFinding(item: item)
            : _editAuditFinding(item: item, finding: finding), // ← nuevo
      );
    },
  );
}
  Widget _buildAuditFindingsList(AuditRecord audit) {
    final itemsById = {for (final item in audit.items) item.id: item};
    final canReview = audit.status == 'IN_REVIEW';
    final canExport = audit.status == 'COMPLETED';

    if (!canReview && !canExport) {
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
      key: ValueKey('audit-results-list-${audit.findings.length}'),
      padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final classifiedCount = audit.items
                .where((item) => item.status != 'PENDING')
                .length;
            final heading = Text(
              'Resultados por pregunta: $classifiedCount de ${audit.items.length}',
              style: Theme.of(context).textTheme.titleMedium,
            );
            final resultActions = <Widget>[
              if (canReview)
                FilledButton.icon(
                  onPressed: audit.items.isEmpty
                      ? null
                      : () => _editAuditFinding(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar hallazgo'),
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
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _SummaryChip(
              label: 'NC',
              count: audit.items
                  .where((item) => item.status == 'NON_COMPLIANT')
                  .length,
              color: Theme.of(context).colorScheme.error,
            ),
            _SummaryChip(
              label: 'Conformes',
              count: audit.items
                  .where((item) => item.status == 'COMPLIANT')
                  .length,
              color: Theme.of(context).colorScheme.primary,
            ),
            _SummaryChip(
              label: 'Observaciones',
              count: audit.items
                  .where((item) => item.status == 'OBSERVATION')
                  .length,
              color: Theme.of(context).colorScheme.secondary,
            ),
            _SummaryChip(
              label: 'OM',
              count: audit.items
                  .where((item) => item.status == 'IMPROVEMENT_OPPORTUNITY')
                  .length,
              color: Theme.of(context).colorScheme.tertiary,
            ),
            _SummaryChip(
              label: 'No aplica',
              count: audit.items
                  .where((item) => item.status == 'NOT_APPLICABLE')
                  .length,
              color: Theme.of(context).colorScheme.outline,
            ),
            _SummaryChip(
              label: 'Pendientes',
              count: audit.items
                  .where((item) => item.status == 'PENDING')
                  .length,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Hallazgos documentados: ${audit.findings.length}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (audit.findings.isEmpty)
          const _AuditFindingsEmptyState()
        else
          for (final finding in audit.findings)
            Padding(
              key: ValueKey('finding-${finding.id}'),
              padding: const EdgeInsets.only(bottom: 12),
              child: _AuditFindingCard(
                finding: finding,
                item: itemsById[finding.itemId],
                canEdit: canReview,
                onEdit: () => _editAuditFinding(finding: finding),
                onDelete: () => _deleteAuditFinding(finding),
              ),
            ),
      ],
    );
  }
}

// ============================================================================
// SELECTOR DE ESTADO
// ============================================================================

class _AuditStatusSelector extends StatelessWidget {
  const _AuditStatusSelector({
    required this.currentStatus,
    required this.onChanged,
  });

  final String currentStatus;
  final ValueChanged<String> onChanged;

  static const _statuses = <String>[
    'DRAFT',
    'IN_PROGRESS',
    'IN_REVIEW',
    'COMPLETED',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, color, icon) = _auditStatusVisual(theme, currentStatus);

    return PopupMenuButton<String>(
      tooltip: 'Cambiar etapa de auditoría',
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final status in _statuses)
          PopupMenuItem<String>(
            value: status,
            enabled: status != currentStatus,
            child: Row(
              children: [
                Icon(
                  _auditStatusVisual(theme, status).$3,
                  size: 18,
                  color: status == currentStatus
                      ? colors.outline
                      : _auditStatusVisual(theme, status).$2,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _auditStatusLabel(status),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: status == currentStatus
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: status == currentStatus
                              ? colors.outline
                              : colors.onSurface,
                        ),
                      ),
                      if (status == currentStatus)
                        Text(
                          'Etapa actual',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.outline,
                          ),
                        ),
                    ],
                  ),
                ),
                if (status == currentStatus)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = switch (status) {
      'IN_REVIEW' =>
        'Las opiniones y notas están en solo lectura. Clasifica cada pregunta y documenta hallazgos.',
      'COMPLETED' =>
        'Auditoría completada. Todo está en solo lectura; puedes exportar el informe.',
      'DRAFT' =>
        'La auditoría está en borrador. Avanza a “En progreso” para ejecutar las verificaciones.',
      _ =>
        'Las preguntas estarán disponibles cuando inicies la ejecución.',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TARJETAS
// ============================================================================

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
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
    final (label, color, icon) = _auditStatusVisual(theme, audit.status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fact_check_outlined,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      audit.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${audit.companyName} · ${audit.standardCode} ${audit.standardVersion} · ${audit.itemCount} puntos',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Archivar auditoría',
                onPressed: onArchive,
                icon: const Icon(Icons.archive_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuditItemCard extends StatefulWidget {
  const _AuditItemCard({
    required this.item,
    required this.canEdit,
    required this.canClassify,
    required this.onEdit,
    required this.onChooseClause,
    required this.onShowClause,
    required this.onSaveOpinion,
    required this.onClassify,
    required this.onDelete,
    required this.finding, // ← nuevo
    required this.onFinding,
    super.key,
  });
  final AuditFinding? finding; // ← nuevo
  final AuditItem item;
  final bool canEdit;
  final bool canClassify;
  final VoidCallback onEdit;
  final VoidCallback onChooseClause;
  final VoidCallback onShowClause;
  final void Function(String? response, String? notes) onSaveOpinion;
  final ValueChanged<String> onClassify;
  final VoidCallback onDelete;
  final VoidCallback onFinding;

  @override
  State<_AuditItemCard> createState() => _AuditItemCardState();
}

class _AuditItemCardState extends State<_AuditItemCard> {
  bool _expanded = false;
  late String _status;
  late final TextEditingController _responseController;
  late final TextEditingController _notesController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.item.status;
    _responseController = TextEditingController(
      text: widget.item.response ?? '',
    );
    _notesController = TextEditingController(text: widget.item.notes ?? '');
  }

  @override
  void didUpdateWidget(covariant _AuditItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.status != widget.item.status ||
        oldWidget.item.response != widget.item.response ||
        oldWidget.item.notes != widget.item.notes) {
      _status = widget.item.status;
      final currentResponse = _responseController.text.trim();
      final newResponse = (widget.item.response ?? '').trim();
      if (currentResponse != newResponse) {
        _responseController.text = widget.item.response ?? '';
      }
      final currentNotes = _notesController.text.trim();
      final newNotes = (widget.item.notes ?? '').trim();
      if (currentNotes != newNotes) {
        _notesController.text = widget.item.notes ?? '';
      }
    }
  }

  @override
  void dispose() {
    _responseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveOpinion() async {
    if (_saving) return;
    setState(() => _saving = true);
    final response = _responseController.text.trim();
    final notes = _notesController.text.trim();
    widget.onSaveOpinion(
      response.isEmpty ? null : response,
      notes.isEmpty ? null : notes,
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _classify(String status) async {
    if (_status == status) return;
    setState(() => _status = status);
    widget.onClassify(status);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final clause = item.selectedClause ?? item.suggestedClause;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: _expanded ? 3 : 1,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatusDot(status: item.status),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.prompt,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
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
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusChip(status: item.status),
                if (clause != null)
                  ActionChip(
                    avatar: const Icon(Icons.link_rounded, size: 16),
                    label: Text(
                      '${item.selectedClause == null ? 'Sugerida' : 'Vinculada'}: ${clause.code}',
                    ),
                    onPressed: widget.onShowClause,
                  )
                else
                  ActionChip(
                    avatar: const Icon(Icons.link_off_rounded, size: 16),
                    label: const Text('Sin cláusula'),
                    onPressed: widget.onShowClause,
                  ),
                if (item.response?.trim().isNotEmpty == true)
                const Chip(
                  avatar: Icon(Icons.chat_bubble_outline, size: 16),
                  label: Text('Con opinión'),
                  visualDensity: VisualDensity.compact,
                ),
              if (widget.finding != null)
                Chip(
                  avatar: const Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 16,
                  ),
                  label: Text('Hallazgo ${widget.finding!.reference}'),
                  backgroundColor:
                      theme.colorScheme.primaryContainer.withOpacity(0.6),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          if (_expanded) _buildExpandedPanel(theme, item),
        ],
      ),
    );
  }

  Widget _buildExpandedPanel(ThemeData theme, AuditItem item) {
    final canEdit = widget.canEdit;
    final canClassify = widget.canClassify;
    final isInProgress = canEdit;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          if (canEdit)
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: widget.onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar punto'),
                ),
                TextButton.icon(
                  onPressed: widget.onChooseClause,
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: Text(
                    item.selectedClause == null
                        ? 'Elegir cláusula'
                        : 'Cambiar cláusula',
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Eliminar'),
                ),
              ],
            ),
          if (canEdit) ...[
            const SizedBox(height: 8),
            Text(
              'Opinión del auditor',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _responseController,
              maxLines: 3,
              maxLength: 6000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Describe lo que observaste durante la auditoría…',
                filled: true,
                fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Evidencia / notas',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 2,
              maxLength: 2000,
              decoration: InputDecoration(
                hintText: 'Documentos, registros, hechos verificados…',
                filled: true,
                fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _saving ? null : _saveOpinion,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: const Text('Guardar opinión'),
            ),
          ] else ...[
            const SizedBox(height: 8),
            _ReadOnlyField(
              label: 'Opinión del auditor',
              value: item.response,
              fallback: 'Sin opinión registrada',
              icon: Icons.chat_bubble_outline,
            ),
            const SizedBox(height: 8),
            _ReadOnlyField(
              label: 'Evidencia / notas',
              value: item.notes,
              fallback: 'Sin notas registradas',
              icon: Icons.fact_check_outlined,
            ),
          ],
          if (canClassify) ...[
            const SizedBox(height: 14),
            Text(
              'Clasificación del hallazgo',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ClassifyOption(
                  label: 'NC',
                  tooltip: 'No conformidad',
                  color: theme.colorScheme.error,
                  selected: _status == 'NON_COMPLIANT',
                  onTap: () => _classify('NON_COMPLIANT'),
                ),
                _ClassifyOption(
                  label: 'CON',
                  tooltip: 'Conformidad',
                  color: theme.colorScheme.primary,
                  selected: _status == 'COMPLIANT',
                  onTap: () => _classify('COMPLIANT'),
                ),
                _ClassifyOption(
                  label: 'OBS',
                  tooltip: 'Observación',
                  color: theme.colorScheme.secondary,
                  selected: _status == 'OBSERVATION',
                  onTap: () => _classify('OBSERVATION'),
                ),
                _ClassifyOption(
                  label: 'OM',
                  tooltip: 'Oportunidad de mejora',
                  color: theme.colorScheme.tertiary,
                  selected: _status == 'IMPROVEMENT_OPPORTUNITY',
                  onTap: () => _classify('IMPROVEMENT_OPPORTUNITY'),
                ),
                _ClassifyOption(
                  label: 'NA',
                  tooltip: 'No aplica',
                  color: theme.colorScheme.outline,
                  selected: _status == 'NOT_APPLICABLE',
                  onTap: () => _classify('NOT_APPLICABLE'),
                ),
              ],
            ),
          ],
          if (canClassify) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'La clasificación se guarda automáticamente al elegir una opción.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!isInProgress && !canClassify) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Esta etapa está en solo lectura.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
           if (!isInProgress &&
            canClassify &&
            item.status != 'PENDING' &&
            item.status != 'NOT_APPLICABLE')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: widget.finding == null
                ? FilledButton.icon(
                    onPressed: widget.onFinding,
                    icon: const Icon(Icons.assignment_outlined),
                    label: const Text('Documentar hallazgo'),
                  )
                : OutlinedButton.icon(
                    onPressed: widget.onFinding,
                    icon: const Icon(Icons.assignment_outlined),
                    label: Text(
                      'Editar hallazgo ${widget.finding!.reference}',
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.fallback,
    required this.icon,
  });

  final String label;
  final String? value;
  final String fallback;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasValue = value?.trim().isNotEmpty == true;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasValue ? value! : fallback,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: hasValue
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
              fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = _statusVisual(context, status);
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color) = _statusVisualLabel(theme, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ClassifyOption extends StatelessWidget {
  const _ClassifyOption({
    required this.label,
    required this.tooltip,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withOpacity(0.15)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : theme.colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: selected ? color : theme.colorScheme.onSurface,
                ),
              ),
              Text(
                tooltip.length > 12
                    ? '${tooltip.substring(0, 10)}…'
                    : tooltip,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? color : theme.colorScheme.onSurfaceVariant,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// DIÁLOGOS
// ============================================================================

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
      if (!mounted || companyId != _companyId) return;
      setState(() {
        _processes = processes
            .where((process) => process.status == 'ACTIVE')
            .toList(growable: false);
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar procesos para la auditoría',
        name: 'KrisSoft.Audits',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No se pudieron cargar los procesos.')),
        );
    } finally {
      if (mounted) setState(() => _isLoadingProcesses = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final auditorCompanyName = _auditorCompanyName == 'Otra'
        ? _otherAuditorCompany.text.trim()
        : _auditorCompanyName;
    Navigator.of(context).pop(<String, Object?>{
      'name': _name.text.trim(),
      'companyId': _companyId,
      'standardId': _standardId,
      'processIds': _selectedProcessIds.toList(growable: false),
      'auditorCompanyName': auditorCompanyName,
    });
  }

  @override
  Widget build(BuildContext context) {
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
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.add_task_rounded,
              title: 'Nueva auditoría',
              subtitle: 'Configura empresa, norma y procesos a verificar',
              onClose: () => Navigator.of(context).pop(),
            ),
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
                        title: 'Datos básicos',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _name,
                        autofocus: true,
                        maxLength: 160,
                        decoration: InputDecoration(
                          labelText: 'Nombre *',
                          hintText: 'Ej. Auditoría interna Q1 2026',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 2
                            ? 'Ingresa al menos 2 caracteres'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _companyId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Empresa *',
                          prefixIcon: const Icon(Icons.business_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        items: [
                          for (final company in widget.companies)
                            DropdownMenuItem(
                              value: company.id,
                              child: Text(
                                company.name,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _standardId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Norma ISO *',
                          prefixIcon: const Icon(Icons.menu_book_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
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
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.badge_outlined,
                        title: 'Compañía auditora',
                      ),
                      const SizedBox(height: 12),
                      _CompanySelector(
                        value: _auditorCompanyName,
                        onChanged: (value) =>
                            setState(() => _auditorCompanyName = value),
                      ),
                      if (_auditorCompanyName == 'Otra') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _otherAuditorCompany,
                          maxLength: 160,
                          decoration: InputDecoration(
                            labelText: 'Nombre de la compañía auditora',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                          validator: (value) =>
                              _auditorCompanyName == 'Otra' &&
                                  (value?.trim().isEmpty ?? true)
                              ? 'Escribe el nombre'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.account_tree_outlined,
                        title: 'Procesos a auditar',
                      ),
                      const SizedBox(height: 12),
                      if (_isLoadingProcesses)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_processes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'No hay procesos activos para esta empresa.',
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (final process in _processes)
                              _ProcessCheckTile(
                                key: ValueKey('process-${process.id}'),
                                process: process,
                                selected: _selectedProcessIds.contains(
                                  process.id,
                                ),
                                onChanged: (selected) => setState(() {
                                  if (selected) {
                                    _selectedProcessIds.add(process.id);
                                  } else {
                                    _selectedProcessIds.remove(process.id);
                                  }
                                }),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: _submit,
              confirmLabel: 'Crear auditoría',
              confirmIcon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanySelector extends StatelessWidget {
  const _CompanySelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _options = <_CompanyOption>[
    _CompanyOption(
      value: 'BCCOMPLY',
      label: 'BCCOMPLY',
      description: 'Compañía auditora principal',
      icon: Icons.verified_outlined,
    ),
    _CompanyOption(
      value: 'OISEA',
      label: 'OISEA',
      description: 'Organismo de inspección',
      icon: Icons.fact_check_outlined,
    ),
    _CompanyOption(
      value: 'Otra',
      label: 'Otra',
      description: 'Especificar manualmente',
      icon: Icons.edit_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in _options)
          InkWell(
            onTap: () => onChanged(option.value),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: value == option.value
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: value == option.value
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  width: value == option.value ? 2 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    option.icon,
                    size: 18,
                    color: value == option.value
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: value == option.value
                              ? theme.colorScheme.onPrimaryContainer
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        option.description,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: value == option.value
                              ? theme.colorScheme.onPrimaryContainer
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (value == option.value) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CompanyOption {
  const _CompanyOption({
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

class _ProcessCheckTile extends StatelessWidget {
  const _ProcessCheckTile({
    required this.process,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final ProcessRecord process;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onChanged(!selected),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: selected,
                onChanged: (value) => onChanged(value ?? false),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${process.code} · ${process.name}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (process.department != null)
                      Text(
                        process.department!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProcessPickerDialog extends StatelessWidget {
  const _ProcessPickerDialog({required this.processes});

  final List<ProcessRecord> processes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.account_tree_outlined,
              title: 'Agregar proceso',
              subtitle: 'Selecciona el proceso a auditar',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(12),
                children: [
                  for (final process in processes)
                    Padding(
                      key: ValueKey('pick-${process.id}'),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(process.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.account_tree_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${process.code} · ${process.name}',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (process.department != null)
                                      Text(
                                        process.department!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: null,
              cancelLabel: 'Cancelar',
            ),
          ],
        ),
      ),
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
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.edit_outlined,
              title: 'Editar auditoría',
              subtitle: 'Cambia el nombre de la auditoría',
              onClose: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 160,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 2
                      ? 'Ingresa al menos 2 caracteres'
                      : null,
                ),
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                if (_formKey.currentState!.validate()) {
                  Navigator.of(context).pop(_name.text.trim());
                }
              },
              confirmLabel: 'Guardar',
              confirmIcon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditItemDialog extends StatefulWidget {
  const _AuditItemDialog({
    required this.processes,
    this.initialPrompt,
    this.initialProcessId,
    this.initialDepartment,
    this.initialResponse,
    this.initialNotes,
  });

  final List<AuditProcessRecord> processes;
  final String? initialPrompt;
  final String? initialProcessId;
  final String? initialDepartment;
  final String? initialResponse;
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
  late final _response = TextEditingController(text: widget.initialResponse);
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
    _response.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialPrompt != null;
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
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: isEditing
                  ? Icons.edit_outlined
                  : Icons.add_comment_outlined,
              title: isEditing ? 'Editar pregunta' : 'Agregar pregunta',
              subtitle: isEditing
                  ? 'Actualiza la pregunta o su evidencia'
                  : 'Nueva pregunta para verificar en la auditoría',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionTitle(
                        icon: Icons.link_rounded,
                        title: 'Vinculación',
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        value: _processId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Proceso',
                          prefixIcon: const Icon(
                            Icons.account_tree_outlined,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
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
                      if (_processId == null) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _department,
                          maxLength: 120,
                          decoration: InputDecoration(
                            labelText: 'Departamento (opcional)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ] else if (_department.text.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.business_outlined,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Departamento: ${_department.text}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.help_outline_rounded,
                        title: 'Pregunta',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _prompt,
                        autofocus: true,
                        maxLength: 1000,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: '¿Qué se va a verificar?',
                          hintText:
                              'Describe el control, proceso o evidencia a revisar',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 3
                            ? 'Describe el punto con al menos 3 caracteres'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.note_alt_outlined,
                        title: 'Registro de la verificación',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _response,
                        maxLength: 6000,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Respuesta del auditor',
                          hintText:
                              'Registra la respuesta obtenida durante la auditoría',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notes,
                        maxLength: 2000,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Evidencia / notas de ejecución',
                          hintText:
                              'Registra documentos, registros y hechos verificados',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                if (_formKey.currentState!.validate()) {
                  Navigator.of(context).pop(<String, Object?>{
                    'prompt': _prompt.text.trim(),
                    'processId': _processId,
                    'department':
                        _processId == null &&
                            _department.text.trim().isNotEmpty
                        ? _department.text.trim()
                        : null,
                    'response': _response.text.trim().isEmpty
                        ? null
                        : _response.text.trim(),
                    'notes': _notes.text.trim().isEmpty
                        ? null
                        : _notes.text.trim(),
                  });
                }
              },
              confirmLabel: isEditing ? 'Guardar' : 'Agregar',
              confirmIcon: isEditing ? Icons.save_rounded : Icons.add_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Diálogo de hallazgo con cláusula heredada
// ---------------------------------------------------------------------------

class _AuditFindingDialog extends StatefulWidget {
  const _AuditFindingDialog({
    required this.items,
    this.finding,
    this.initialItemId,
    this.initialType = 'NC',
  });

  final List<AuditItem> items;
  final AuditFinding? finding;
  final String? initialItemId;
  final String initialType;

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
  late String _type = widget.initialType;
  late String? _itemId = widget.initialItemId;
  String? _lastAutoFilledRequirement;

  @override
  void initState() {
    super.initState();
    _autoFillRequirementFromItem();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _requirement.dispose();
    _evidence.dispose();
    _actionPlan.dispose();
    super.dispose();
  }

  AuditItem? _findItem(String? id) {
    if (id == null) return null;
    for (final item in widget.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _autoFillRequirementFromItem() {
    final item = _findItem(_itemId);
    final clause = item?.selectedClause ?? item?.suggestedClause;
    if (clause == null) return;
    final suggested = '${clause.code} · ${clause.title}';
    if (_requirement.text.trim().isEmpty ||
        _requirement.text.trim() == suggested) {
      _requirement.text = suggested;
      _lastAutoFilledRequirement = suggested;
    }
  }

  void _onItemChanged(String? value) {
    setState(() {
      _itemId = value;
      _autoFillRequirementFromItem();
    });
  }

  Future<void> _openRequirementHelper() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _RequirementHelperDialog(
        initialText: _requirement.text,
      ),
    );
    if (result != null && mounted) {
      setState(() => _requirement.text = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.finding != null;
    final theme = Theme.of(context);
    final isCompact = MediaQuery.of(context).size.width < 600;

    final selectedItem = _findItem(_itemId);
    final selectedResponse = selectedItem?.response?.trim();
    final selectedClause =
        selectedItem?.selectedClause ?? selectedItem?.suggestedClause;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 40,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: isEditing
                  ? Icons.assignment_outlined
                  : Icons.assignment_add,
              title: isEditing ? 'Editar hallazgo' : 'Agregar hallazgo',
              subtitle: isEditing
                  ? 'Actualiza la información del hallazgo'
                  : 'Documenta un hallazgo formal',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionTitle(
                        icon: Icons.category_outlined,
                        title: 'Clasificación',
                      ),
                      const SizedBox(height: 12),
                      _FindingTypeSelector(
                        value: _type,
                        onChanged: (value) => setState(() => _type = value),
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.link_rounded,
                        title: 'Pregunta y cláusula relacionada',
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        value: _itemId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Pregunta relacionada (opcional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Hallazgo general (sin pregunta)'),
                          ),
                          for (final item in widget.items)
                            DropdownMenuItem<String?>(
                              value: item.id,
                              child: Text(
                                item.prompt,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        selectedItemBuilder: (context) => [
                          const Text(
                            'Sin pregunta',
                            overflow: TextOverflow.ellipsis,
                          ),
                          for (var index = 0;
                              index < widget.items.length;
                              index++)
                            Text(
                              'Pregunta ${index + 1}',
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                        onChanged: _onItemChanged,
                      ),
                      if (selectedItem != null) ...[
                        const SizedBox(height: 12),
                        _LinkedItemPreview(
                          item: selectedItem,
                          selectedResponse: selectedResponse,
                        ),
                      ],
                      if (selectedClause != null) ...[
  const SizedBox(height: 12),
  _LinkedClauseSelector(
    clause: selectedClause,
    confirmed: selectedItem?.selectedClause != null,
   onUse: () {
  final content = '${selectedClause.code} · ${selectedClause.title}\n\n${selectedClause.content}';
  setState(() {
    _requirement.text = content;
    _lastAutoFilledRequirement = content;
  });
},
    onView: () {
      showDialog<void>(
        context: context,
        builder: (_) => _ClauseInfoDialog(
          clause: selectedClause,
          confirmed: selectedItem?.selectedClause != null,
          onCopyToRequirement: () {
            final content = '${selectedClause.code} · ${selectedClause.title}\n\n${selectedClause.content}';
            setState(() {
              _requirement.text = content;
              _lastAutoFilledRequirement = content;
            });
          },
        ),
      );
    },
  ),
],
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.description_outlined,
                        title: 'Descripción del hallazgo',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _title,
                        maxLength: 200,
                        decoration: InputDecoration(
                          labelText: 'Título',
                          hintText: 'Resumen breve del hallazgo',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 2
                            ? 'Ingresa un título'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        maxLength: 6000,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Descripción del hallazgo',
                          hintText: 'Describe el hallazgo de forma detallada',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 5
                            ? 'Describe el hallazgo'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.fact_check_outlined,
                        title: 'Soporte del hallazgo',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _requirement,
                        maxLength: 6000,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Requisito o criterio',
                          hintText: 'Cláusula o requisito de la norma',
                          suffixIcon: IconButton(
                            tooltip: 'Ayuda para copiar la norma',
                            onPressed: _openRequirementHelper,
                            icon: const Icon(Icons.help_outline_rounded),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _evidence,
                        maxLength: 6000,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Evidencia objetiva',
                          hintText: 'Documentos o hechos verificados',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 5
                            ? 'Registra la evidencia objetiva'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      const _SectionTitle(
                        icon: Icons.build_circle_outlined,
                        title: 'Acción propuesta',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _actionPlan,
                        maxLength: 6000,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText:
                              'Plan de contingencia / acción correctiva',
                          hintText: 'Acción propuesta o correctiva',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                if (_formKey.currentState!.validate()) {
                  Navigator.of(context).pop(<String, Object?>{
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
              confirmLabel: isEditing ? 'Guardar' : 'Agregar',
              confirmIcon: isEditing ? Icons.save_rounded : Icons.add_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkedClauseSelector extends StatelessWidget {
  const _LinkedClauseSelector({
    required this.clause,
    required this.confirmed,
    required this.onUse,
    required this.onView,
  });

  final IsoClause clause;
  final bool confirmed;
  final VoidCallback onUse;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 16,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${confirmed ? 'Cláusula vinculada' : 'Cláusula sugerida'}: ${clause.code} · ${clause.title}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onUse,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Usar como requisito'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ver cláusula completa',
                onPressed: onView,
                icon: const Icon(Icons.open_in_new_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequirementHelperDialog extends StatefulWidget {
  const _RequirementHelperDialog({this.initialText});

  final String? initialText;

  @override
  State<_RequirementHelperDialog> createState() =>
      _RequirementHelperDialogState();
}

class _RequirementHelperDialogState extends State<_RequirementHelperDialog> {
  late final _controller = TextEditingController(
    text: widget.initialText ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.content_paste_rounded,
              title: 'Requisito o criterio de la norma',
              subtitle: 'Copia y pega aquí el texto de la cláusula ISO',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Abre la norma ISO, copia el fragmento de la cláusula y pégalo aquí. El texto se aplicará al campo “Requisito o criterio”.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        maxLines: null,
                        expands: true,
                        maxLength: 6000,
                        autofocus: true,
                        textAlignVertical: TextAlignVertical.top,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText:
                              'Pega aquí el texto de la cláusula o requisito…',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceContainerHighest,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                final text = _controller.text.trim();
                Navigator.of(context).pop(text.isEmpty ? null : text);
              },
              confirmLabel: 'Usar este texto',
              confirmIcon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _FindingTypeSelector extends StatelessWidget {
  const _FindingTypeSelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final options = <_FindingTypeOption>[
      _FindingTypeOption(
        value: 'NC',
        label: 'No conformidad',
        code: 'NC',
        description: 'Incumple el requisito',
        color: colors.error,
        icon: Icons.cancel_rounded,
      ),
      _FindingTypeOption(
        value: 'CON',
        label: 'Conformidad',
        code: 'CON',
        description: 'Cumple el requisito',
        color: colors.primary,
        icon: Icons.check_circle_rounded,
      ),
      _FindingTypeOption(
        value: 'OBS',
        label: 'Observación',
        code: 'OBS',
        description: 'Situación a vigilar',
        color: colors.secondary,
        icon: Icons.visibility_rounded,
      ),
      _FindingTypeOption(
        value: 'OM',
        label: 'Oportunidad de mejora',
        code: 'OM',
        description: 'Mejora posible',
        color: colors.tertiary,
        icon: Icons.trending_up_rounded,
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          InkWell(
            onTap: () => onChanged(option.value),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: value == option.value
                    ? option.color.withOpacity(0.15)
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: value == option.value
                      ? option.color
                      : theme.colorScheme.outlineVariant,
                  width: value == option.value ? 2 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    option.icon,
                    size: 18,
                    color: value == option.value
                        ? option.color
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.code,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: value == option.value
                              ? option.color
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        option.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: value == option.value
                              ? option.color
                              : theme.colorScheme.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FindingTypeOption {
  const _FindingTypeOption({
    required this.value,
    required this.label,
    required this.code,
    required this.description,
    required this.color,
    required this.icon,
  });

  final String value;
  final String label;
  final String code;
  final String description;
  final Color color;
  final IconData icon;
}

class _LinkedItemPreview extends StatelessWidget {
  const _LinkedItemPreview({required this.item, this.selectedResponse});

  final AuditItem item;
  final String? selectedResponse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.question_answer_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'Pregunta',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(item.prompt, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'Respuesta del auditor',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            selectedResponse != null && selectedResponse!.isNotEmpty
                ? selectedResponse!
                : 'No se registró una respuesta para esta pregunta.',
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle:
                  selectedResponse != null && selectedResponse!.isNotEmpty
                  ? FontStyle.normal
                  : FontStyle.italic,
              color:
                  selectedResponse != null && selectedResponse!.isNotEmpty
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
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
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Compañía auditora del informe',
              subtitle: 'Selecciona qué compañía aparecerá en el encabezado',
              onClose: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _CompanySelector(
                    value: _company,
                    onChanged: (value) => setState(() => _company = value),
                  ),
                  if (_company == 'Otra') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _otherCompany,
                      autofocus: true,
                      maxLength: 160,
                      decoration: InputDecoration(
                        labelText: 'Nombre de la compañía',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                final companyName = _company == 'Otra'
                    ? _otherCompany.text.trim()
                    : _company;
                if (companyName.isNotEmpty) {
                  Navigator.of(context).pop(companyName);
                }
              },
              confirmLabel: 'Generar informe',
              confirmIcon: Icons.download_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _ClauseInfoDialog extends StatelessWidget {
  const _ClauseInfoDialog({
    required this.clause, 
    required this.confirmed,
    this.onCopyToRequirement,
    });

  final IsoClause clause;
  final bool confirmed;
  final VoidCallback? onCopyToRequirement;
  @override
  Widget build(BuildContext context) {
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
          maxWidth: 720,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.menu_book_rounded,
              title: '${clause.code} · ${clause.title}',
              subtitle:
                  'Página ${clause.page} · ${confirmed ? 'Cláusula confirmada' : 'Sugerencia por confirmar'}',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SelectableText(
                  clause.content,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ),
            ),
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
                  if (onCopyToRequirement != null) ...[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          onCopyToRequirement!();
                          Navigator.of(context).pop();
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.content_copy_rounded),
                        label: const Text('Copiar a requisito'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cerrar'),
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
}

class _ClauseSuggestionsDialog extends StatelessWidget {
  const _ClauseSuggestionsDialog({required this.suggestions});

  final List<ClauseSuggestion> suggestions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogHeader(
              icon: Icons.auto_awesome_outlined,
              title: 'Cláusulas sugeridas',
              subtitle: 'Elige la cláusula ISO más relevante',
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(12),
                children: [
                  for (final suggestion in suggestions)
                    Padding(
                      key: ValueKey('sug-${suggestion.clause.id}'),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () =>
                            Navigator.of(context).pop(suggestion.clause.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${(suggestion.score * 100).round()}%',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${suggestion.clause.code} · ${suggestion.clause.title}',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Página ${suggestion.clause.page}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _DialogFooter(
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: null,
              cancelLabel: 'Cancelar',
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// COMPONENTES COMUNES DE DIÁLOGO
// ============================================================================

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: onClose,
            icon: Icon(
              Icons.close_rounded,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogFooter extends StatelessWidget {
  const _DialogFooter({
    required this.onCancel,
    required this.onConfirm,
    this.cancelLabel = 'Cancelar',
    this.confirmLabel = 'Guardar',
    this.confirmIcon,
  });

  final VoidCallback onCancel;
  final VoidCallback? onConfirm;
  final String cancelLabel;
  final String confirmLabel;
  final IconData? confirmIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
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
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(cancelLabel),
            ),
          ),
          if (onConfirm != null) ...[
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(confirmIcon ?? Icons.check_rounded),
                label: Text(confirmLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }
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

// ============================================================================
// TARJETAS DE HALLAZGO Y ESTADOS VACÍOS
// ============================================================================

class _AuditFindingCard extends StatelessWidget {
  const _AuditFindingCard({
    required this.finding,
    required this.item,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final AuditFinding finding;
  final AuditItem? item;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, color, icon) = switch (finding.type) {
      'NC' => ('No conformidad', colors.error, Icons.cancel_rounded),
      'CON' => ('Conformidad', colors.primary, Icons.check_circle_rounded),
      'OBS' => ('Observación', colors.secondary, Icons.visibility_rounded),
      _ => (
        'Oportunidad de mejora',
        colors.tertiary,
        Icons.trending_up_rounded,
      ),
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              border: Border(
                bottom: BorderSide(color: color.withOpacity(0.25)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${finding.reference} · ${finding.title}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canEdit) ...[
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(finding.description),
                if (finding.requirement?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.rule_rounded,
                    label: 'Criterio',
                    value: finding.requirement!,
                  ),
                ],
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.fact_check_outlined,
                  label: 'Evidencia',
                  value: finding.evidence,
                ),
                if (finding.actionPlan?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.build_circle_outlined,
                    label: 'Plan de acción',
                    value: finding.actionPlan!,
                  ),
                ],
                if (item != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pregunta relacionada',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(item!.prompt, style: theme.textTheme.bodySmall),
                        if (item!.response?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Respuesta del auditor',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item!.response!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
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
          'Aún no hay hallazgos formales. Puedes documentar uno desde la pregunta correspondiente.',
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

// ============================================================================
// HELPERS
// ============================================================================

(Color, IconData) _statusVisual(BuildContext context, String status) {
  final colors = Theme.of(context).colorScheme;
  return switch (status) {
    'COMPLIANT' => (colors.primary, Icons.check_circle_rounded),
    'NON_COMPLIANT' => (colors.error, Icons.cancel_rounded),
    'OBSERVATION' => (colors.secondary, Icons.visibility_rounded),
    'IMPROVEMENT_OPPORTUNITY' => (
      colors.tertiary,
      Icons.trending_up_rounded,
    ),
    'NOT_APPLICABLE' => (colors.outline, Icons.block_rounded),
    _ => (colors.outline, Icons.help_outline_rounded),
  };
}

(String, Color) _statusVisualLabel(ThemeData theme, String status) {
  final colors = theme.colorScheme;
  return switch (status) {
    'COMPLIANT' => ('Conforme', colors.primary),
    'NON_COMPLIANT' => ('No conforme', colors.error),
    'OBSERVATION' => ('Observación', colors.secondary),
    'IMPROVEMENT_OPPORTUNITY' => ('Oportunidad de mejora', colors.tertiary),
    'NOT_APPLICABLE' => ('No aplica', colors.outline),
    _ => ('Pendiente', colors.outline),
  };
}

(String, Color, IconData) _auditStatusVisual(ThemeData theme, String status) {
  final colors = theme.colorScheme;
  return switch (status) {
    'IN_PROGRESS' => (
      'En progreso',
      colors.primary,
      Icons.play_circle_outline_rounded,
    ),
    'IN_REVIEW' => (
      'Análisis final',
      colors.tertiary,
      Icons.rate_review_outlined,
    ),
    'COMPLETED' => (
      'Completada',
      colors.secondary,
      Icons.verified_outlined,
    ),
    _ => ('Borrador', colors.outline, Icons.edit_note_rounded),
  };
}

String _auditStatusLabel(String status) => _auditStatusVisualLabel(status);

String _auditStatusVisualLabel(String status) => switch (status) {
  'IN_PROGRESS' => 'En progreso',
  'IN_REVIEW' => 'Análisis final',
  'COMPLETED' => 'Completada',
  _ => 'Borrador',
};

String _findingTypeForStatus(String? status) => switch (status) {
  'COMPLIANT' => 'CON',
  'OBSERVATION' => 'OBS',
  'IMPROVEMENT_OPPORTUNITY' => 'OM',
  _ => 'NC',
};

String _safeFileName(String value) {
  final normalized = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return normalized.isEmpty ? 'auditoria' : normalized;
}