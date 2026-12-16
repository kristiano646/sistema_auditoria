import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../core/services/api_client.dart';
import '../../core/services/audit_service.dart';
import '../../core/services/company_service.dart';
import '../../core/services/process_service.dart';
import '../../core/services/standards_service.dart';

class PreAuditPage extends StatefulWidget {
  const PreAuditPage({
    required this.auditService,
    required this.companyService,
    required this.standardsService,
    required this.processService,
    super.key,
  });

  final AuditService auditService;
  final CompanyService companyService;
  final StandardsService standardsService;
  final ProcessService processService;

  @override
  State<PreAuditPage> createState() => _PreAuditPageState();
}

class _PreAuditPageState extends State<PreAuditPage> {
  List<Company> _companies = const [];
  List<IsoStandard> _standards = const [];
  List<ProcessRecord> _processes = const [];
  List<IsoClauseSummary> _clauses = const [];
  List<AuditQuestionTemplate> _templates = const [];
  String? _companyId;
  String? _standardId;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final companies = (await widget.companyService.list())
          .where(
            (company) => company.companyType == 'AUDITEE' && company.isActive,
          )
          .toList(growable: false);
      final standards = (await widget.standardsService.list())
          .where(
            (standard) => standard.isActive && standard.pdfFileName != null,
          )
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _companies = companies;
        _standards = standards;
        _companyId ??= companies.firstOrNull?.id;
        _standardId ??= standards.firstOrNull?.id;
      });
      await _loadQuestionContext();
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar los datos de PreAuditoría',
        name: 'KrisSoft.PreAudit',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => _errorMessage = 'No se pudo cargar PreAuditoría.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadQuestionContext() async {
    final companyId = _companyId;
    final standardId = _standardId;
    if (companyId == null || standardId == null) {
      setState(() {
        _processes = const [];
        _clauses = const [];
        _templates = const [];
      });
      return;
    }
    try {
      final values = await Future.wait([
        widget.processService.list(companyId),
        widget.standardsService.clauses(standardId),
        widget.auditService.listQuestionTemplates(
          companyId: companyId,
          standardId: standardId,
        ),
      ]);
      if (!mounted || companyId != _companyId || standardId != _standardId) {
        return;
      }
      setState(() {
        _processes = values[0] as List<ProcessRecord>;
        _clauses = values[1] as List<IsoClauseSummary>;
        _templates = values[2] as List<AuditQuestionTemplate>;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar preguntas preparadas',
        name: 'KrisSoft.PreAudit',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => _errorMessage = 'No se pudieron cargar las preguntas.');
      }
    }
  }

  Future<void> _changeSelection({String? companyId, String? standardId}) async {
    setState(() {
      if (companyId != null) _companyId = companyId;
      if (standardId != null) _standardId = standardId;
      _errorMessage = null;
      _isLoading = true;
      _processes = const [];
      _clauses = const [];
      _templates = const [];
    });
    try {
      await _loadQuestionContext();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _editQuestion({AuditQuestionTemplate? template}) async {
    final companyId = _companyId;
    final standardId = _standardId;
    if (companyId == null || standardId == null) return;
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _PreAuditQuestionDialog(
        processes: _processes,
        clauses: _clauses,
        onShowClause: _showClauseDetails,
        template: template,
      ),
    );
    if (values == null) return;
    setState(() => _isSaving = true);
    try {
      if (template == null) {
        await widget.auditService.createQuestionTemplate({
          ...values,
          'companyId': companyId,
          'standardId': standardId,
        });
      } else {
        await widget.auditService.updateQuestionTemplate(template.id, values);
      }
      await _loadQuestionContext();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la pregunta preparada',
        name: 'KrisSoft.PreAudit',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo guardar la pregunta.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showClauseDetails(IsoClauseSummary clause) async {
    final standardId = _standardId;
    if (standardId == null) return;
    try {
      final detail = await widget.standardsService.getClause(
        standardId,
        clause.id,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text('${detail.code} · ${detail.title}'),
          content: SizedBox(width: 600, child: SelectableText(detail.content)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo consultar el contenido de la cláusula',
        name: 'KrisSoft.PreAudit',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage(
          'No se pudo cargar el contenido de la cláusula.',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteQuestion(AuditQuestionTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar pregunta preparada'),
        content: const Text(
          'Esta acción no modifica preguntas que ya fueron copiadas a auditorías.',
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
    if (confirmed != true) return;
    setState(() => _isSaving = true);
    try {
      await widget.auditService.deleteQuestionTemplate(template.id);
      await _loadQuestionContext();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar la pregunta preparada',
        name: 'KrisSoft.PreAudit',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo eliminar la pregunta.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        return SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 16 : 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PreAuditoría',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Prepara preguntas y vincúlalas con los procesos y cláusulas ISO antes de ejecutar la auditoría.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Las preguntas se reutilizan para esta empresa, norma y proceso. Al crear una auditoría, se copia una versión independiente de las preguntas de los procesos seleccionados.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_companies.isNotEmpty && _standards.isNotEmpty)
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: compact ? double.infinity : 320,
                          child: DropdownButtonFormField<String>(
                            initialValue: _companyId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Empresa',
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
                            onChanged: _isSaving || _isLoading
                                ? null
                                : (value) {
                                    if (value != null) {
                                      _changeSelection(companyId: value);
                                    }
                                  },
                          ),
                        ),
                        SizedBox(
                          width: compact ? double.infinity : 320,
                          child: DropdownButtonFormField<String>(
                            initialValue: _standardId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Norma ISO',
                            ),
                            items: [
                              for (final standard in _standards)
                                DropdownMenuItem(
                                  value: standard.id,
                                  child: Text(
                                    '${standard.code} ${standard.version}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _isSaving || _isLoading
                                ? null
                                : (value) {
                                    if (value != null) {
                                      _changeSelection(standardId: value);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  if (_isLoading || _isSaving) const LinearProgressIndicator(),
                  if (_errorMessage != null)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(_errorMessage!),
                        trailing: IconButton(
                          tooltip: 'Reintentar',
                          onPressed: _loadOptions,
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    )
                  else if (_companies.isEmpty)
                    const _PreAuditEmptyMessage(
                      message: 'Primero crea una empresa activa.',
                    )
                  else if (_standards.isEmpty)
                    const _PreAuditEmptyMessage(
                      message: 'Carga una norma ISO activa con sus cláusulas.',
                    )
                  else if (_processes.isEmpty)
                    const _PreAuditEmptyMessage(
                      message:
                          'La empresa no tiene procesos activos para preparar.',
                    )
                  else if (_clauses.isEmpty)
                    const _PreAuditEmptyMessage(
                      message: 'La norma seleccionada no tiene cláusulas disponibles.',
                    )
                  else ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : () => _editQuestion(),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Preparar pregunta'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_templates.isEmpty)
                      const _PreAuditEmptyMessage(
                        message: 'Aún no hay preguntas preparadas para esta empresa y norma.',
                      )
                    else
                      for (final template in _templates)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              title: Text(template.prompt),
                              subtitle: Text(
                                '${template.processCode} · ${template.processName}\n'
                                '${template.clauseCode == null ? 'Cláusula no disponible' : '${template.clauseCode} · ${template.clauseTitle}'}',
                              ),
                              isThreeLine: true,
                              trailing: Wrap(
                                children: [
                                  IconButton(
                                    tooltip: 'Editar pregunta',
                                    onPressed: _isSaving
                                        ? null
                                        : () =>
                                              _editQuestion(template: template),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar pregunta',
                                    onPressed: _isSaving
                                        ? null
                                        : () => _deleteQuestion(template),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PreAuditQuestionDialog extends StatefulWidget {
  const _PreAuditQuestionDialog({
    required this.processes,
    required this.clauses,
    required this.onShowClause,
    this.template,
  });

  final List<ProcessRecord> processes;
  final List<IsoClauseSummary> clauses;
  final Future<void> Function(IsoClauseSummary clause) onShowClause;
  final AuditQuestionTemplate? template;

  @override
  State<_PreAuditQuestionDialog> createState() =>
      _PreAuditQuestionDialogState();
}

class _PreAuditQuestionDialogState extends State<_PreAuditQuestionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _processSearch = TextEditingController();
  late final _prompt = TextEditingController(text: widget.template?.prompt);
  late String? _processId =
      widget.template?.processId ??
      (widget.processes.isEmpty ? null : widget.processes.first.id);
  late String? _clauseId =
      widget.template?.clauseId ??
      (widget.clauses.isEmpty ? null : widget.clauses.first.id);

  @override
  void dispose() {
    _processSearch.dispose();
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.template != null;
    final selectedClause = widget.clauses
        .where((clause) => clause.id == _clauseId)
        .firstOrNull;
    final processSearch = _processSearch.text.trim().toLowerCase().trim();
    final filteredProcesses = widget.processes
        .where((process) {
          if (processSearch.isEmpty) return true;
          final searchable = [
            process.code,
            process.name,
            process.department,
            process.classification,
            process.responsible,
          ].whereType<String>().join(' ').toLowerCase();
          return searchable.contains(processSearch);
        })
        .toList(growable: false);
    final selectedProcess = widget.processes
        .where((process) => process.id == _processId)
        .firstOrNull;
    return AlertDialog(
      scrollable: true,
      title: Text(
        isEditing ? 'Editar pregunta preparada' : 'Preparar pregunta',
      ),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _processSearch,
                enabled: !isEditing,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Buscar proceso',
                  hintText: 'Código, nombre, departamento o responsable',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              if (selectedProcess != null && isEditing)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${selectedProcess.code} · ${selectedProcess.name}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                )
              else
                SizedBox(
                  height: 180,
                  child: filteredProcesses.isEmpty
                      ? const Center(
                          child: Text(
                            'No hay procesos que coincidan con la búsqueda.',
                          ),
                        )
                      : RadioGroup<String>(
                          groupValue: _processId,
                          onChanged: (value) =>
                              setState(() => _processId = value),
                          child: ListView.builder(
                            itemCount: filteredProcesses.length,
                            itemBuilder: (context, index) {
                              final process = filteredProcesses[index];
                              final department = process.department?.trim();
                              return RadioListTile<String>(
                                value: process.id,
                                title: Text(
                                  '${process.code} · ${process.name}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle:
                                    department == null || department.isEmpty
                                    ? null
                                    : Text(department),
                              );
                            },
                          ),
                        ),
                ),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _clauseId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Cláusula / ítem de la norma *',
                      ),
                      items: [
                        for (final clause in widget.clauses)
                          DropdownMenuItem(
                            value: clause.id,
                            child: Text(
                              '${clause.code} · ${clause.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _clauseId = value),
                      validator: (value) => value == null
                          ? 'Vincula una cláusula de la norma'
                          : null,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ver contenido de la cláusula',
                    onPressed: selectedClause == null
                        ? null
                        : () => widget.onShowClause(selectedClause),
                    icon: const Icon(Icons.help_outline_rounded),
                  ),
                ],
              ),
              TextFormField(
                controller: _prompt,
                autofocus: true,
                maxLength: 1000,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Pregunta de auditoría *',
                  hintText: '¿Qué se va a verificar en este proceso?',
                ),
                validator: (value) => (value?.trim().length ?? 0) < 3
                    ? 'Escribe una pregunta de al menos 3 caracteres'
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
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            if (_processId == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Selecciona un proceso')),
              );
              return;
            }
            Navigator.pop(context, <String, Object?>{
              'prompt': _prompt.text.trim(),
              'processId': _processId,
              'clauseId': _clauseId,
            });
          },
          child: Text(isEditing ? 'Guardar' : 'Preparar'),
        ),
      ],
    );
  }
}

class _PreAuditEmptyMessage extends StatelessWidget {
  const _PreAuditEmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: Text(message, textAlign: TextAlign.center)),
    ),
  );
}
