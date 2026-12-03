import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_destinations.dart';
import '../core/services/auth_service.dart';
import '../core/services/company_service.dart';
import '../core/utils/responsive_breakpoints.dart';
import '../core/widgets/module_placeholder_view.dart';
import '../features/audits/audits_page.dart';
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
      AppDestinations.audits => const AuditsPage(),
      AppDestinations.standards => const StandardsPage(),
      AppDestinations.processes => const ProcessesPage(),
      AppDestinations.documents => const DocumentsPage(),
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
                    child: _SideNavigation(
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
                    child: _SideNavigation(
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

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.compact,
    required this.currentDestination,
    required this.onSelected,
    required this.onLogout,
    required this.authService,
  });

  final bool compact;
  final AppDestination currentDestination;
  final ValueChanged<AppDestination> onSelected;
  final Future<void> Function() onLogout;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 14 : 18, 18, 14, 16),
            child: compact
                ? const _BrandMark()
                : Image.asset(
                    'assets/img/krissoft.png',
                    height: 94,
                    fit: BoxFit.contain,
                    semanticLabel: 'KrisSoft Auditorías',
                  ),
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.apartment_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        authService.session?.tenant.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'ESPACIO DE TRABAJO',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12),
              children: [
                for (final destination in AppDestinations.all)
                  _NavigationItem(
                    compact: compact,
                    destination: destination,
                    selected: destination.route == currentDestination.route,
                    onTap: () => onSelected(destination),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 10 : 16, 12, 12, 18),
            child: Row(
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                if (!compact) ...[
                  Icon(
                    Icons.account_circle_outlined,
                    size: 19,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      authService.session?.login.userName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                Tooltip(
                  message: 'Cerrar sesión',
                  child: IconButton(
                    onPressed: () => unawaited(onLogout()),
                    icon: const Icon(Icons.logout_rounded),
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.compact,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final bool compact;
  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final item = Material(
      color: selected
          ? theme.colorScheme.primary.withValues(alpha: 0.08)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              const SizedBox(width: 14),
              Icon(destination.icon, size: 21, color: color),
              if (!compact) ...[
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ] else
                const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: compact ? Tooltip(message: destination.label, child: item) : item,
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        Icons.fact_check_outlined,
        color: colorScheme.onPrimary,
        size: 23,
      ),
    );
  }
}
