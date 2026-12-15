import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/services/api_client.dart';
import '../../core/services/audit_report_service.dart';
import '../../core/services/audit_service.dart';
import '../../core/services/company_document_service.dart';
import '../../core/services/company_service.dart';
import '../../core/services/file_download.dart';
import '../../core/services/file_picker.dart';

class AuditorCompaniesPage extends StatefulWidget {
  const AuditorCompaniesPage({
    required this.companyService,
    required this.documentService,
    required this.auditService,
    super.key,
  });

  final CompanyService companyService;
  final CompanyDocumentService documentService;
  final AuditService auditService;

  @override
  State<AuditorCompaniesPage> createState() => _AuditorCompaniesPageState();
}

class _AuditorCompaniesPageState extends State<AuditorCompaniesPage> {
  List<Company> _companies = const [];
  List<AuditRecord> _audits = const [];
  List<CompanyDocument> _documents = const [];
  Company? _selectedCompany;
  bool _isLoading = true;
  bool _isLoadingDocuments = false;
  bool _isWorking = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies({String? preferredId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final companiesFuture = widget.companyService.list();
      final auditsFuture = widget.auditService.list();
      final companies = (await companiesFuture)
          .where((company) => company.companyType == 'AUDITOR')
          .toList(growable: false);
      final audits = await auditsFuture;
      final selected =
          companies.where((company) {
            return company.id == (preferredId ?? _selectedCompany?.id);
          }).firstOrNull ??
          companies.firstOrNull;
      if (!mounted) return;
      setState(() {
        _companies = companies;
        _audits = audits;
        _selectedCompany = selected;
        _isLoading = false;
      });
      if (selected != null) {
        await _loadDocuments(selected.id);
      } else {
        setState(() => _documents = const []);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoading = false;
        });
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar las empresas auditoras',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _errorMessage = 'No se pudieron cargar las empresas auditoras.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadDocuments(String companyId) async {
    setState(() => _isLoadingDocuments = true);
    try {
      final documents = await widget.documentService.list(companyId);
      if (mounted && _selectedCompany?.id == companyId) {
        setState(() => _documents = documents);
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudieron cargar los documentos de la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudieron cargar los documentos.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoadingDocuments = false);
    }
  }

  Future<void> _createCompany() async {
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => const _AuditorCompanyDialog(),
    );
    if (data == null) return;
    try {
      final company = await widget.companyService.create({
        ...data,
        'companyType': 'AUDITOR',
        'isActive': true,
      });
      await _loadCompanies(preferredId: company.id);
      if (mounted) {
        _showMessage('Empresa auditora creada.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo crear la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo crear la empresa auditora.', isError: true);
      }
    }
  }

  Future<void> _editCompany() async {
    final company = _selectedCompany;
    if (company == null) return;
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AuditorCompanyDialog(company: company),
    );
    if (data == null) return;
    try {
      await widget.companyService.update(company.id, data);
      await _loadCompanies(preferredId: company.id);
      if (mounted) {
        _showMessage('Datos e identidad visual actualizados.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudieron guardar los cambios.', isError: true);
      }
    }
  }

  Future<void> _toggleActive() async {
    final company = _selectedCompany;
    if (company == null) return;
    try {
      await widget.companyService.update(company.id, {
        'isActive': !company.isActive,
      });
      await _loadCompanies(preferredId: company.id);
      if (mounted) {
        _showMessage(
          company.isActive
              ? 'Empresa auditora desactivada.'
              : 'Empresa auditora activada.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo cambiar el estado de la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo actualizar su estado.', isError: true);
      }
    }
  }

  Future<void> _uploadDocument() async {
    final company = _selectedCompany;
    if (company == null || _isWorking) return;
    final picked = await pickCompanyDocumentFile();
    if (picked == null || !mounted) return;
    final isLogo =
        picked.name.toLowerCase().endsWith('.png') ||
        picked.name.toLowerCase().endsWith('.jpg') ||
        picked.name.toLowerCase().endsWith('.jpeg');
    final metadata = await showDialog<_DocumentMetadata>(
      context: context,
      builder: (_) =>
          _DocumentMetadataDialog(fileName: picked.name, canSetLogo: isLogo),
    );
    if (metadata == null) return;
    setState(() => _isWorking = true);
    try {
      await widget.documentService.upload(
        companyId: company.id,
        title: metadata.title,
        category: metadata.isLogo ? 'Logo' : metadata.category,
        file: picked,
      );
      await _loadDocuments(company.id);
      if (mounted) {
        _showMessage('Documento agregado al repositorio.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo subir el documento de la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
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
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo descargar el documento de la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo descargar el documento.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _deleteDocument(CompanyDocument document) async {
    final company = _selectedCompany;
    if (company == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar documento'),
        content: Text('¿Eliminar “${document.title}” del repositorio?'),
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
    if (confirm != true) return;
    try {
      await widget.documentService.delete(company.id, document.id);
      await _loadDocuments(company.id);
      if (mounted) {
        _showMessage('Documento eliminado.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo eliminar el documento de la empresa auditora',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo eliminar el documento.', isError: true);
      }
    }
  }

  Future<void> _generateReport(AuditRecord summary) async {
    final company = _selectedCompany;
    if (company == null || _isWorking) return;
    setState(() => _isWorking = true);
    try {
      final audit = await widget.auditService.get(summary.id);
      final logo = _documents.where((document) {
        final contentType = document.contentType.toLowerCase();
        return document.category.toLowerCase() == 'logo' &&
            (contentType == 'image/png' || contentType == 'image/jpeg');
      }).firstOrNull;
      final logoBytes = logo == null
          ? null
          : (await widget.documentService.download(
              companyId: company.id,
              document: logo,
            )).bytes;
      final bytes = await const AuditReportService().createPdf(
        audit,
        auditorCompanyName: company.name,
        auditorName: company.contactName,
        primaryColor: company.primaryColor,
        accentColor: company.accentColor,
        logoBytes: logoBytes == null ? null : Uint8List.fromList(logoBytes),
      );
      await downloadFile(
        name: '${_safeFileName(audit.name)}-informe-final.pdf',
        contentType: 'application/pdf',
        bytes: bytes,
      );
      if (mounted) {
        _showMessage('Informe final generado.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo generar el informe final',
        name: 'KrisSoft.AuditorCompanies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo generar el informe final.', isError: true);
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
    final completedAudits = _audits
        .where(
          (audit) =>
              audit.status == 'COMPLETED' &&
              audit.auditorCompanyId == company?.id,
        )
        .toList(growable: false);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Empresas auditoras',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Administra firmas, su identidad para informes y los documentos de cada repositorio.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _isWorking ? null : _createCompany,
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva empresa auditora'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_errorMessage != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.error_outline),
                    title: Text(_errorMessage!),
                    trailing: IconButton(
                      onPressed: _loadCompanies,
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                )
              else if (_companies.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Icon(Icons.business_center_outlined, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          'Aún no hay empresas auditoras',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Crea una firma para poder asignarla al iniciar una auditoría.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in _companies)
                      ChoiceChip(
                        selected: item.id == company?.id,
                        label: Text(
                          '${item.name}${item.isActive ? '' : ' · inactiva'}',
                        ),
                        onSelected: _isWorking
                            ? null
                            : (selected) {
                                if (!selected) return;
                                setState(() {
                                  _selectedCompany = item;
                                  _documents = const [];
                                });
                                _loadDocuments(item.id);
                              },
                      ),
                  ],
                ),
                if (company != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _colorOr(company.primaryColor, 0xFF061844),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.business_center_outlined,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  company.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  company.contactName ??
                                      'Sin auditor líder configurado',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar empresa e identidad visual',
                            onPressed: _editCompany,
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          TextButton(
                            onPressed: _isWorking ? null : _toggleActive,
                            child: Text(
                              company.isActive ? 'Desactivar' : 'Activar',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _SectionHeading(
                    title: 'Repositorio de documentos',
                    action: OutlinedButton.icon(
                      onPressed: _isWorking ? null : _uploadDocument,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Subir documento'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_isLoadingDocuments)
                    const LinearProgressIndicator()
                  else if (_documents.isEmpty)
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.folder_open_outlined),
                        title: Text('Repositorio vacío'),
                        subtitle: Text(
                          'Sube plantillas, procedimientos y el logo de la empresa. El logo debe ser PNG o JPG.',
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < _documents.length;
                            index++
                          )
                            Column(
                              children: [
                                ListTile(
                                  leading: Icon(
                                    _documents[index].category.toLowerCase() ==
                                            'logo'
                                        ? Icons.image_outlined
                                        : Icons.description_outlined,
                                  ),
                                  title: Text(_documents[index].title),
                                  subtitle: Text(
                                    '${_documents[index].category} · ${_documents[index].fileName}',
                                  ),
                                  trailing: Wrap(
                                    children: [
                                      IconButton(
                                        tooltip: 'Descargar',
                                        onPressed: _isWorking
                                            ? null
                                            : () => _downloadDocument(
                                                _documents[index],
                                              ),
                                        icon: const Icon(
                                          Icons.download_outlined,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Eliminar',
                                        onPressed: _isWorking
                                            ? null
                                            : () => _deleteDocument(
                                                _documents[index],
                                              ),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ),
                                if (index < _documents.length - 1)
                                  const Divider(height: 1),
                              ],
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  _SectionHeading(
                    title: 'Informes finales disponibles',
                    subtitle: 'Solo aparecen auditorías cerradas asignadas a esta empresa.',
                  ),
                  const SizedBox(height: 8),
                  if (completedAudits.isEmpty)
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.picture_as_pdf_outlined),
                        title: Text('Sin auditorías cerradas'),
                        subtitle: Text(
                          'Al completar una auditoría asignada a esta firma, podrás generar aquí su informe final.',
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < completedAudits.length;
                            index++
                          )
                            Column(
                              children: [
                                ListTile(
                                  leading: const Icon(
                                    Icons.fact_check_outlined,
                                  ),
                                  title: Text(completedAudits[index].name),
                                  subtitle: Text(
                                    '${completedAudits[index].companyName} · ${completedAudits[index].standardCode} ${completedAudits[index].standardVersion}',
                                  ),
                                  trailing: FilledButton.tonalIcon(
                                    onPressed: _isWorking
                                        ? null
                                        : () => _generateReport(
                                            completedAudits[index],
                                          ),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                    ),
                                    label: const Text('Generar PDF'),
                                  ),
                                ),
                                if (index < completedAudits.length - 1)
                                  const Divider(height: 1),
                              ],
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.subtitle, this.action});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (subtitle != null) Text(subtitle!),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class _AuditorCompanyDialog extends StatefulWidget {
  const _AuditorCompanyDialog({this.company});

  final Company? company;

  @override
  State<_AuditorCompanyDialog> createState() => _AuditorCompanyDialogState();
}

class _AuditorCompanyDialogState extends State<_AuditorCompanyDialog> {
  late final _name = TextEditingController(text: widget.company?.name);
  late final _lead = TextEditingController(text: widget.company?.contactName);
  late final _primary = TextEditingController(
    text: widget.company?.primaryColor ?? '#061844',
  );
  late final _accent = TextEditingController(
    text: widget.company?.accentColor ?? '#F9D33D',
  );

  @override
  void dispose() {
    _name.dispose();
    _lead.dispose();
    _primary.dispose();
    _accent.dispose();
    super.dispose();
  }

  String? _validateColor(String? value) {
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(value?.trim() ?? '')) {
      return 'Usa formato #RRGGBB';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    return AlertDialog(
      title: Text(
        widget.company == null
            ? 'Nueva empresa auditora'
            : 'Editar empresa auditora',
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: formKey,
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
              TextFormField(
                controller: _lead,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Auditor líder / responsable del informe',
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _primary,
                      decoration: const InputDecoration(
                        labelText: 'Color principal',
                        hintText: '#061844',
                      ),
                      validator: _validateColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _accent,
                      decoration: const InputDecoration(
                        labelText: 'Color de acento',
                        hintText: '#F9D33D',
                      ),
                      validator: _validateColor,
                    ),
                  ),
                ],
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
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(context, <String, Object?>{
              'name': _name.text.trim(),
              'contactName': _lead.text.trim(),
              'primaryColor': _primary.text.trim().toUpperCase(),
              'accentColor': _accent.text.trim().toUpperCase(),
            });
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _DocumentMetadata {
  const _DocumentMetadata({
    required this.title,
    required this.category,
    required this.isLogo,
  });

  final String title;
  final String category;
  final bool isLogo;
}

class _DocumentMetadataDialog extends StatefulWidget {
  const _DocumentMetadataDialog({
    required this.fileName,
    required this.canSetLogo,
  });

  final String fileName;
  final bool canSetLogo;

  @override
  State<_DocumentMetadataDialog> createState() =>
      _DocumentMetadataDialogState();
}

class _DocumentMetadataDialogState extends State<_DocumentMetadataDialog> {
  late final _title = TextEditingController(
    text: widget.fileName.replaceFirst(RegExp(r'\.[^.]+$'), ''),
  );
  final _category = TextEditingController(text: 'Plantillas');
  bool _isLogo = false;

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar al repositorio'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _title,
            autofocus: true,
            maxLength: 160,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          if (!_isLogo)
            TextField(
              controller: _category,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Categoría'),
            ),
          if (widget.canSetLogo)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _isLogo,
              title: const Text('Usar como logo del informe'),
              subtitle: const Text(
                'PNG/JPG aparecerá en portada y encabezado.',
              ),
              onChanged: (value) => setState(() => _isLogo = value ?? false),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final title = _title.text.trim();
            final category = _category.text.trim();
            if (title.isEmpty || (!_isLogo && category.isEmpty)) return;
            Navigator.pop(
              context,
              _DocumentMetadata(
                title: title,
                category: category,
                isLogo: _isLogo,
              ),
            );
          },
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}

Color _colorOr(String? value, int fallback) {
  if (value == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(value)) {
    return Color(fallback);
  }
  return Color(int.parse(value.substring(1), radix: 16) | 0xFF000000);
}

String _safeFileName(String value) => value
    .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '-')
    .replaceAll(RegExp(r'\s+'), '-')
    .replaceAll(RegExp(r'-+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');
