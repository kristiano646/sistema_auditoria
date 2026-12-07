import 'package:material_ui/material_ui.dart';

class BrandColors {
  const BrandColors._();

  static const Color dark = Color(0xFF1E3448);
  static const Color mid = Color(0xFF31536D);

  static const LinearGradient gradient = LinearGradient(
    colors: [dark, mid],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Encabezado oscuro para la parte superior de la navbar / sidebar.
/// Permite que un logo blanco se distinga correctamente.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    this.collapsed = false,
    this.title = 'KrisSoft Auditorias',
    super.key,
  });

  final bool collapsed;
  final String title;

  static const String logoAsset = 'assets/img/krissoft.png'; // ajusta la ruta

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 12 : 20,
        vertical: 18,
      ),
      decoration: const BoxDecoration(
        gradient: BrandColors.gradient,
        border: Border(
          bottom: BorderSide(color: Color(0x33FFFFFF)),
        ),
      ),
      child: Row(
        mainAxisAlignment:
            collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
       children: [
  Image.asset(
    logoAsset,
    height: collapsed ? 48 : 52,
    width: collapsed ? 48 : 65,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const Icon(
      Icons.fact_check_outlined,
      color: Colors.white,
      size: 42,
    ),
  ),
  if (!collapsed) ...[
    const SizedBox(width: 12),
    Expanded(
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    ),
  ],
],
      ),
    );
  }
}