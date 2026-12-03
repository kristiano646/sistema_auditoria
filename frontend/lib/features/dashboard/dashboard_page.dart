import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_destinations.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/module_shortcut_card.dart';
import '../../core/widgets/section_heading.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({required this.onOpenDestination, super.key});

  final ValueChanged<AppDestination> onOpenDestination;

  @override
  Widget build(BuildContext context) {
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
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WelcomeBanner(
                    onExplore: () =>
                        onOpenDestination(AppDestinations.companies),
                  ),
                  const SizedBox(height: 30),
                  const SectionHeading(
                    title: 'Indicadores de gestión',
                    description: 'Los valores aparecerán cuando se conecte una fuente de datos.',
                  ),
                  const SizedBox(height: 14),
                  _MetricGrid(
                    width: constraints.maxWidth - horizontalPadding * 2,
                  ),
                  const SizedBox(height: 30),
                  const SectionHeading(
                    title: 'Acceso a módulos',
                    description: 'Explora las áreas que formarán parte de la plataforma.',
                  ),
                  const SizedBox(height: 14),
                  _ShortcutGrid(
                    width: constraints.maxWidth - horizontalPadding * 2,
                    onOpenDestination: onOpenDestination,
                  ),
                  const SizedBox(height: 30),
                  const _EmptyActivityCard(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3448), Color(0xFF31536D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'PLATAFORMA DE GESTIÓN',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Auditorías y cumplimiento, en un solo lugar.',
                style:
                    (compact
                            ? theme.textTheme.headlineSmall
                            : theme.textTheme.headlineMedium)
                        ?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
              ),
              const SizedBox(height: 10),
              Text(
                'Prepara el espacio de trabajo para centralizar la gestión '
                'de tu sistema de cumplimiento.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onExplore,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.ink,
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Explorar empresas'),
              ),
            ],
          );

          if (compact) {
            return copy;
          }

          return Row(
            children: [
              Expanded(flex: 7, child: copy),
              const SizedBox(width: 32),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fact_check_outlined,
                      color: Colors.white,
                      size: 62,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final columns = width >= ResponsiveBreakpoints.dashboardWide
        ? 4
        : width >= ResponsiveBreakpoints.dashboardMedium
        ? 2
        : 1;
    const spacing = 16.0;
    final itemWidth = (width - spacing * (columns - 1)) / columns;
    final metrics = [
      (
        title: 'Empresas',
        icon: Icons.apartment_outlined,
        tint: const Color(0xFF4675A5),
        description: 'Aún no hay organizaciones conectadas.',
      ),
      (
        title: 'Auditorías activas',
        icon: Icons.fact_check_outlined,
        tint: const Color(0xFF17877B),
        description: 'No hay auditorías registradas todavía.',
      ),
      (
        title: 'Hallazgos',
        icon: Icons.assignment_late_outlined,
        tint: const Color(0xFFD18A3B),
        description: 'Los hallazgos se mostrarán aquí.',
      ),
      (
        title: 'Cumplimiento',
        icon: Icons.verified_outlined,
        tint: const Color(0xFF6D79A8),
        description: 'El estado estará disponible al configurar datos.',
      ),
    ];

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        for (final metric in metrics)
          SizedBox(
            width: itemWidth,
            height: 184,
            child: MetricCard(
              title: metric.title,
              icon: metric.icon,
              tint: metric.tint,
              description: metric.description,
            ),
          ),
      ],
    );
  }
}

class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({required this.width, required this.onOpenDestination});

  final double width;
  final ValueChanged<AppDestination> onOpenDestination;

  @override
  Widget build(BuildContext context) {
    final columns = width >= ResponsiveBreakpoints.shortcutWide
        ? 3
        : width >= ResponsiveBreakpoints.shortcutMedium
        ? 2
        : 1;
    const spacing = 14.0;
    final itemWidth = (width - spacing * (columns - 1)) / columns;
    const destinations = [
      AppDestinations.companies,
      AppDestinations.audits,
      AppDestinations.standards,
      AppDestinations.processes,
      AppDestinations.documents,
    ];

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        for (final destination in destinations)
          SizedBox(
            width: itemWidth,
            child: ModuleShortcutCard(
              destination: destination,
              onTap: () => onOpenDestination(destination),
            ),
          ),
      ],
    );
  }
}

class _EmptyActivityCard extends StatelessWidget {
  const _EmptyActivityCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu espacio de trabajo está listo para empezar',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Este panel no contiene registros de ejemplo. La actividad '
                  'aparecerá cuando se incorporen datos reales.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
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
