import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../constants/app_destinations.dart';
import '../services/auth_service.dart';
import 'brand_header.dart';

class SideNavigation extends StatelessWidget {
  const SideNavigation({
    required this.compact,
    required this.currentDestination,
    required this.onSelected,
    required this.onLogout,
    required this.authService,
    super.key,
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
      key: const ValueKey('side-navigation'),
      decoration: BoxDecoration(
        gradient: BrandColors.gradient,
        border: Border(
          right: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            // Más aire arriba/abajo, pero sin márgenes laterales que lo encojan
            padding: EdgeInsets.fromLTRB(0, 12, 0, 12),
            child: SizedBox(
              // 🔥 Clave 1: dejamos que el logo ocupe todo el ancho disponible
              width: double.infinity,
              // 🔥 Clave 2: altura generosa según breakpoint
              height: compact ? 240 : 160,
              child: Image.asset(
                BrandHeader.logoAsset,
                fit: BoxFit.contain,
                alignment: Alignment.center, // alinea al inicio del panel
                semanticLabel: 'KrisSoft Auditorías',
              ),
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
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.apartment_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        authService.session?.tenant.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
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
                    color: Colors.white.withValues(alpha: 0.72),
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
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      authService.session?.login.userName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ],
                Tooltip(
                  message: 'Cerrar sesión',
                  child: IconButton(
                    onPressed: () => unawaited(onLogout()),
                    icon: const Icon(Icons.logout_rounded),
                    color: Colors.white,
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
        ? Colors.white
        : Colors.white.withValues(alpha: 0.76);
    final item = Material(
      color: selected
          ? Colors.white.withValues(alpha: 0.16)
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
                    decoration: const BoxDecoration(
                      color: Color(0xFF5BD6A8),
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
