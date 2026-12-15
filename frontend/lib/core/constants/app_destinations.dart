import 'package:material_ui/material_ui.dart';

class AppDestination {
  const AppDestination({
    required this.route,
    required this.label,
    required this.description,
    required this.icon,
  });

  final String route;
  final String label;
  final String description;
  final IconData icon;
}

abstract final class AppDestinations {
  static const dashboard = AppDestination(
    route: '/dashboard',
    label: 'Panel general',
    description: 'Vista general del espacio de auditoría',
    icon: Icons.space_dashboard_outlined,
  );
  static const companies = AppDestination(
    route: '/companies',
    label: 'Empresas',
    description: 'Organizaciones y espacios de trabajo',
    icon: Icons.apartment_outlined,
  );
  static const auditorCompanies = AppDestination(
    route: '/auditor-companies',
    label: 'Empresa auditora',
    description: 'Firmas, identidad visual y repositorio de documentos',
    icon: Icons.business_center_outlined,
  );
  static const audits = AppDestination(
    route: '/audits',
    label: 'Auditorías',
    description: 'Ejecución, análisis y cierre de auditorías',
    icon: Icons.fact_check_outlined,
  );
  static const preAudit = AppDestination(
    route: '/pre-audit',
    label: 'PreAuditoría',
    description: 'Preparación de preguntas por norma y proceso',
    icon: Icons.checklist_outlined,
  );
  static const standards = AppDestination(
    route: '/standards',
    label: 'Normas ISO',
    description: 'Normas, versiones y requisitos',
    icon: Icons.verified_outlined,
  );
  static const processes = AppDestination(
    route: '/processes',
    label: 'Procesos',
    description: 'Procesos y caracterizaciones',
    icon: Icons.account_tree_outlined,
  );
  static const documents = AppDestination(
    route: '/documents',
    label: 'Documentos',
    description: 'Documentación y evidencias',
    icon: Icons.folder_open_outlined,
  );
  static const settings = AppDestination(
    route: '/settings',
    label: 'Configuración',
    description: 'Preferencias del espacio de trabajo',
    icon: Icons.settings_outlined,
  );

  static const List<AppDestination> all = [
    dashboard,
    companies,
    auditorCompanies,
    audits,
    preAudit,
    standards,
    processes,
    documents,
    settings,
  ];

  static AppDestination? fromRoute(String? route) {
    for (final destination in all) {
      if (destination.route == route) {
        return destination;
      }
    }
    return null;
  }
}
