import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_destinations.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../../core/widgets/brand_header.dart';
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
        final contentWidth = constraints.maxWidth - horizontalPadding * 2;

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
                    onViewAudits: () =>
                        onOpenDestination(AppDestinations.audits),
                  ),
                  const SizedBox(height: 32),
                  const SectionHeading(
                    title: 'Indicadores de gestión',
                    description:
                        'Los valores aparecerán cuando se conecte una fuente de datos.',
                  ),
                  const SizedBox(height: 14),
                  _MetricGrid(width: contentWidth),
                  const SizedBox(height: 32),
                  const SectionHeading(
                    title: 'Acceso a módulos',
                    description:
                        'Explora las áreas que formarán parte de la plataforma.',
                  ),
                  const SizedBox(height: 14),
                  _ShortcutGrid(
                    width: contentWidth,
                    onOpenDestination: onOpenDestination,
                  ),
                  const SizedBox(height: 32),
                  _EmptyActivityCard(
                    onAction: () =>
                        onOpenDestination(AppDestinations.companies),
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

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.onExplore, required this.onViewAudits});

  final VoidCallback onExplore;
  final VoidCallback onViewAudits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: BrandColors.gradient),
        child: Stack(
          children: [
            // Círculos decorativos
            Positioned(
              top: -60,
              right: -40,
              child: _DecorCircle(size: 220, alpha: 0.06),
            ),
            Positioned(
              bottom: -80,
              left: -50,
              child: _DecorCircle(size: 200, alpha: 0.05),
            ),
            Padding(
              padding: const EdgeInsets.all(30),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 600;

                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(31, 158, 22, 22),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color.fromARGB(51, 196, 46, 46),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF5BD6A8),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'PLATAFORMA DE GESTIÓN',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Auditorías y cumplimiento, en un solo lugar.',
                        style:
                            (compact
                                    ? theme.textTheme.headlineSmall
                                    : theme.textTheme.headlineMedium)
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Prepara el espacio de trabajo para centralizar la gestión '
                        'de tu sistema de cumplimiento.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: onExplore,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.ink,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text('Explorar empresas'),
                          ),
                          OutlinedButton.icon(
                            onPressed: onViewAudits,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                            ),
                            icon: const Icon(
                              Icons.fact_check_outlined,
                              size: 18,
                            ),
                            label: const Text('Ver auditorías'),
                          ),
                        ],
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
                      const Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.center,
                          child: _BannerLogo(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }
}

/// Logo blanco sobre un círculo de "vidrio" translúcido.
class _BannerLogo extends StatelessWidget {
  const _BannerLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
     child: ClipRect(
  child: Transform.scale(
    scale: 1.45, // Ajusta el valor según sea necesario
    child: Image.asset(
      BrandHeader.logoAsset,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(
        Icons.fact_check_outlined,
        color: Colors.white,
        size: 62,
      ),
    ),
  ),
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
  const _EmptyActivityCard({required this.onAction});

  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;

          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.rocket_launch_outlined,
                  size: 22,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu espacio de trabajo está listo para empezar',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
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
          );

          final action = FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Registrar primera empresa'),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 16), action],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 20),
              action,
            ],
          );
        },
      ),
    );
  }
}