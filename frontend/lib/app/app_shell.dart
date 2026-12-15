import 'package:material_ui/material_ui.dart';

import '../core/constants/app_destinations.dart';
import '../core/services/audit_service.dart';
import '../core/services/auth_service.dart';
import '../core/services/company_document_service.dart';
import '../core/services/company_service.dart';
import '../core/services/process_service.dart';
import '../core/services/standards_service.dart';
import '../core/utils/responsive_breakpoints.dart';
import '../core/widgets/module_placeholder_view.dart';
import '../core/widgets/side_navigation.dart';
import '../features/audits/audits_page.dart';
import '../features/audits/pre_audit_page.dart';
import '../features/auditor_companies/auditor_companies_page.dart';
import '../features/companies/companies_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/documents/documents_page.dart';
import '../features/processes/processes_page.dart';
import '../features/settings/settings_page.dart';
import '../features/standards/standards_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.initialDestination,
    required this.authService,
    super.key,
  });

  final AppDestination initialDestination;
  final AuthService authService;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final CompanyService _companyService = CompanyService(
    widget.authService,
  );
  late final CompanyDocumentService _companyDocumentService =
      CompanyDocumentService(widget.authService);
  late final StandardsService _standardsService = StandardsService(
    widget.authService,
  );
  late final AuditService _auditService = AuditService(widget.authService);
  late final ProcessService _processService = ProcessService(
    widget.authService,
  );
  late AppDestination _currentDestination;

  @override
  void initState() {
    super.initState();
    _currentDestination = widget.initialDestination;
  }

  void _selectDestination(AppDestination destination) {
    if (destination.route == _currentDestination.route) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    setState(() => _currentDestination = destination);
    _scaffoldKey.currentState?.closeDrawer();
  }

  Future<void> _signOut() => widget.authService.signOut();

  Widget _buildPage() {
    return switch (_currentDestination) {
      AppDestinations.dashboard => DashboardPage(
        onOpenDestination: _selectDestination,
      ),
      AppDestinations.companies => CompaniesPage(
        companyService: _companyService,
      ),
      AppDestinations.auditorCompanies => AuditorCompaniesPage(
        companyService: _companyService,
        documentService: _companyDocumentService,
        auditService: _auditService,
      ),
      AppDestinations.audits => AuditsPage(
        auditService: _auditService,
        companyService: _companyService,
        companyDocumentService: _companyDocumentService,
        standardsService: _standardsService,
        processService: _processService,
      ),
      AppDestinations.preAudit => PreAuditPage(
        auditService: _auditService,
        companyService: _companyService,
        standardsService: _standardsService,
        processService: _processService,
      ),
      AppDestinations.standards => StandardsPage(
        standardsService: _standardsService,
      ),
      AppDestinations.processes => ProcessesPage(
        companyService: _companyService,
        processService: _processService,
      ),
      AppDestinations.documents => DocumentsPage(
        companyService: _companyService,
        documentService: _companyDocumentService,
      ),
      AppDestinations.settings => const SettingsPage(),
      _ => ModulePlaceholderView(destination: _currentDestination),
    };
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile =
            constraints.maxWidth < ResponsiveBreakpoints.mobileNavigation;
        final isCompact =
            constraints.maxWidth < ResponsiveBreakpoints.expandedNavigation;

        return Scaffold(
          key: _scaffoldKey,
          drawer: isMobile
              ? Drawer(
                  width: 288,
                  child: SafeArea(
                    child: SideNavigation(
                      compact: false,
                      currentDestination: _currentDestination,
                      onSelected: _selectDestination,
                      onLogout: _signOut,
                      authService: widget.authService,
                    ),
                  ),
                )
              : null,
          body: SafeArea(
            child: Row(
              children: [
                if (!isMobile)
                  SizedBox(
                    width: isCompact ? 88 : 264,
                    child: SideNavigation(
                      compact: isCompact,
                      currentDestination: _currentDestination,
                      onSelected: _selectDestination,
                      onLogout: _signOut,
                      authService: widget.authService,
                    ),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _PageHeader(
                        destination: _currentDestination,
                        showMenu: isMobile,
                        onMenuPressed: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                      ),
                      Expanded(child: _buildPage()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.destination,
    required this.showMenu,
    required this.onMenuPressed,
  });

  final AppDestination destination;
  final bool showMenu;
  final VoidCallback onMenuPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          if (showMenu) ...[
            IconButton(
              tooltip: 'Abrir menú',
              onPressed: onMenuPressed,
              icon: const Icon(Icons.menu_rounded),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  destination.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!showMenu) ...[
            const SizedBox(width: 16),
            Icon(
              Icons.shield_outlined,
              color: theme.colorScheme.primary,
              size: 23,
            ),
            const SizedBox(width: 9),
            Text(
              'KrisSoft · Auditorías',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
