import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/services/company_service.dart';

class CompaniesPage extends StatefulWidget {
  const CompaniesPage({required this.companyService, super.key});

  final CompanyService companyService;

  @override
  State<CompaniesPage> createState() => _CompaniesPageState();
}

class _CompaniesPageState extends State<CompaniesPage> {
  List<Company> _companies = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final companies = (await widget.companyService.list())
          .where((company) => company.companyType == 'AUDITEE')
          .toList(growable: false);
      if (mounted) {
        setState(() {
          _companies = companies;
          _errorMessage = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo cargar el directorio de empresas',
        name: 'KrisSoft.Companies',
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

  Future<void> _editCompany({Company? company}) async {
    final data = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _CompanyFormDialog(company: company),
    );
    if (data == null) {
      return;
    }

    try {
      if (company == null) {
        await widget.companyService.create(data);
      } else {
        await widget.companyService.update(company.id, data);
      }
      await _loadCompanies(showLoading: false);
      if (mounted) {
        _showMessage(
          company == null
              ? 'Empresa creada correctamente'
              : 'Cambios guardados correctamente',
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la empresa',
        name: 'KrisSoft.Companies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
    }
  }

  Future<void> _setCompanyActive(Company company, bool isActive) async {
    try {
      await widget.companyService.update(company.id, {'isActive': isActive});
      await _loadCompanies(showLoading: false);
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo actualizar el estado de la empresa',
        name: 'KrisSoft.Companies',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        _showMessage('No se pudo conectar con el servidor.', isError: true);
      }
    }
  }

  Future<void> _archiveCompany(Company company) async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archivar empresa'),
        content: Text(
          '¿Quieres archivar “${company.name}”? Se conservará su información, '
          'pero dejará de aparecer en el directorio.',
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
      await widget.companyService.archive(company.id);
      await _loadCompanies(showLoading: false);
      if (mounted) {
        _showMessage('Empresa archivada');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'No se pudo archivar la empresa',
        name: 'KrisSoft.Companies',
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
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final heading = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Directorio de empresas',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gestiona las organizaciones de este espacio.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      );
                      final createButton = FilledButton.icon(
                        onPressed: () => _editCompany(),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Nueva empresa'),
                      );

                      if (constraints.maxWidth < 560) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            heading,
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: createButton,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: heading),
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
                    _CompaniesError(
                      message: _errorMessage!,
                      onRetry: _loadCompanies,
                    )
                  else if (_companies.isEmpty)
                    const _CompaniesEmptyState()
                  else
                    for (final company in _companies)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CompanyCard(
                          company: company,
                          onEdit: () => _editCompany(company: company),
                          onArchive: () => _archiveCompany(company),
                          onActiveChanged: (value) =>
                              _setCompanyActive(company, value),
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

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({
    required this.company,
    required this.onEdit,
    required this.onArchive,
    required this.onActiveChanged,
  });

  final Company company;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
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
          final companyWidth = constraints.maxWidth < 380
              ? constraints.maxWidth
              : 340.0;

          return Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: companyWidth,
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
                        Icons.apartment_outlined,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            company.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            company.industry ?? company.taxId ?? 'Empresa',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
              if (company.taxId != null)
                _CompanyDetail(
                  icon: Icons.badge_outlined,
                  value: company.taxId!,
                ),
              if (company.contactEmail != null)
                _CompanyDetail(
                  icon: Icons.mail_outline_rounded,
                  value: company.contactEmail!,
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    company.isActive ? 'Activa' : 'Inactiva',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Switch.adaptive(
                    value: company.isActive,
                    onChanged: onActiveChanged,
                  ),
                  IconButton(
                    tooltip: 'Editar empresa',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Archivar empresa',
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

class _CompanyDetail extends StatelessWidget {
  const _CompanyDetail({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 230),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

class _CompaniesEmptyState extends StatelessWidget {
  const _CompaniesEmptyState();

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
            Icons.apartment_outlined,
            size: 42,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            'Aún no hay empresas en este espacio',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Crea una empresa para comenzar. Aquí solo aparecerán datos guardados.',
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

class _CompaniesError extends StatelessWidget {
  const _CompaniesError({required this.message, required this.onRetry});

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

class _CompanyFormDialog extends StatefulWidget {
  const _CompanyFormDialog({this.company});

  final Company? company;

  @override
  State<_CompanyFormDialog> createState() => _CompanyFormDialogState();
}

class _CompanyFormDialogState extends State<_CompanyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.company?.name);
  late final _taxId = TextEditingController(text: widget.company?.taxId);
  late final _industry = TextEditingController(text: widget.company?.industry);
  late final _contactName = TextEditingController(
    text: widget.company?.contactName,
  );
  late final _contactEmail = TextEditingController(
    text: widget.company?.contactEmail,
  );
  late final _contactPhone = TextEditingController(
    text: widget.company?.contactPhone,
  );
  late final _address = TextEditingController(text: widget.company?.address);

  @override
  void dispose() {
    _name.dispose();
    _taxId.dispose();
    _industry.dispose();
    _contactName.dispose();
    _contactEmail.dispose();
    _contactPhone.dispose();
    _address.dispose();
    super.dispose();
  }

  String? _optionalEmailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Ingresa un correo válido';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    String? optionalValue(TextEditingController controller) {
      final value = controller.text.trim();
      return value.isEmpty ? null : value;
    }

    Navigator.of(context).pop(<String, Object?>{
      'name': _name.text.trim(),
      'taxId': optionalValue(_taxId),
      'industry': optionalValue(_industry),
      'contactName': optionalValue(_contactName),
      'contactEmail': optionalValue(_contactEmail),
      'contactPhone': optionalValue(_contactPhone),
      'address': optionalValue(_address),
      if (widget.company == null) 'isActive': true,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.company != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar empresa' : 'Nueva empresa'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la empresa *',
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 2) {
                      return 'Ingresa al menos 2 caracteres';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _taxId,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'Identificación fiscal',
                  ),
                ),
                TextFormField(
                  controller: _industry,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Sector'),
                ),
                TextFormField(
                  controller: _contactName,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Persona de contacto',
                  ),
                ),
                TextFormField(
                  controller: _contactEmail,
                  maxLength: 254,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo de contacto',
                  ),
                  validator: _optionalEmailValidator,
                ),
                TextFormField(
                  controller: _contactPhone,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                TextFormField(
                  controller: _address,
                  maxLength: 300,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Dirección'),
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
          child: Text(isEditing ? 'Guardar cambios' : 'Crear empresa'),
        ),
      ],
    );
  }
}
