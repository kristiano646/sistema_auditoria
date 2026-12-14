import 'package:material_ui/material_ui.dart';

import '../../core/services/api_client.dart';
import '../../core/services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({required this.authService, super.key});

  final AuthService authService;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  LoginResult? _pendingLogin;
  String? _errorMessage;

  bool _isSubmitting = false;
  bool _obscurePassword = true;

  // Paleta
  static const navy = Color(0xFF243B80);
  static const purple = Color(0xFF7657E8);
  static const background = Color(0xFFF5F6FC);
  static const textColor = Color(0xFF202A44);
  static const muted = Color(0xFF718096);

  // Breakpoints
  static const _bpDesktop = 1024.0;
  static const _bpTablet = 720.0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (result.tenants.length == 1) {
        widget.authService.selectTenant(result, result.tenants.single);
        return;
      }

      setState(() => _pendingLogin = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception {
      if (mounted) {
        setState(() {
          _errorMessage =
              'No se pudo conectar con el servidor. '
              'Verifica tu conexión e intenta de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _selectTenant(TenantMembership tenant) {
    final login = _pendingLogin;
    if (login == null) return;
    widget.authService.selectTenant(login, tenant);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= _bpDesktop;
    final isTablet = width >= _bpTablet && width < _bpDesktop;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactDesktop = isDesktop && constraints.maxHeight < 700;
            final verticalPadding = isDesktop
                ? (compactDesktop ? 12.0 : 40.0)
                : 20.0;
            final availableHeight =
                (constraints.maxHeight - verticalPadding * 2)
                    .clamp(0.0, 760.0)
                    .toDouble();

            return SingleChildScrollView(
              key: const ValueKey('login-page-scroll-view'),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 40 : 20,
                vertical: verticalPadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: availableHeight,
                    maxWidth: 1180,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Center(
                      child: isDesktop
                          ? _desktopLayout(
                              compact: compactDesktop,
                              availableHeight: availableHeight,
                            )
                          : _mobileLayout(isTablet: isTablet),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------- Layouts ----------

  Widget _desktopLayout({
    required bool compact,
    required double availableHeight,
  }) {
    return Container(
      key: const ValueKey('login-layout-card'),
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: compact ? 0 : 600,
        maxHeight: compact ? availableHeight : 760,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.12),
            blurRadius: 60,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: _BrandPanel(compact: compact)),
          Expanded(
            flex: 4,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 32 : 48,
                vertical: compact ? 18 : 40,
              ),
              child: _loginPanel(compact: compact),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileLayout({required bool isTablet}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _mobileBrand(isTablet: isTablet),
        SizedBox(height: isTablet ? 20 : 16),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isTablet ? 30 : 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: navy.withValues(alpha: 0.08),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: _loginPanel(),
        ),
      ],
    );
  }

  // ---------- Mobile brand ----------

  Widget _mobileBrand({required bool isTablet}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isTablet ? 28 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [navy, Color(0xFF4A46B0), Color(0xFF624DC1)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SizedBox(
              width: isTablet ? 140 : 120,
              height: isTablet ? 140 : 120,
              child: Image.asset(
                'assets/img/krissoft_login.png',
                fit: BoxFit.contain,
                semanticLabel: 'KrisSoft Auditorías',
                errorBuilder: (_, _, _) => const Icon(
                  Icons.layers_rounded,
                  color: Colors.white,
                  size: 50,
                ),
              ),
            ),
          ),
          SizedBox(height: isTablet ? 18 : 14),
          Text(
            'Haz que cada proceso cuente.',
            style: TextStyle(
              fontSize: isTablet ? 26 : 22,
              height: 1.2,
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Auditorías y cumplimiento en un solo lugar.',
            style: TextStyle(color: Color(0xFFDCE4FF), fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ---------- Login panel ----------

  Widget _loginPanel({bool compact = false}) {
    final selecting = _pendingLogin != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: compact ? 0 : 20),
        _pill('TU ESPACIO DE TRABAJO'),
        SizedBox(height: compact ? 12 : 20),
        Text(
          selecting ? 'Elige tu organización' : '¡Hola de nuevo!',
          style: TextStyle(
            color: textColor,
            fontSize: compact ? 26 : 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          selecting
              ? 'Selecciona el espacio al que deseas ingresar.'
              : 'Ingresa tus datos para continuar.',
          style: const TextStyle(color: muted, fontSize: 14, height: 1.4),
        ),
        SizedBox(height: compact ? 18 : 30),
        if (selecting) _tenantSelection() else _loginForm(compact: compact),
        if (_errorMessage != null) ...[const SizedBox(height: 16), _errorBox()],
        SizedBox(height: compact ? 16 : 30),
        const _SafeAccessFooter(),
      ],
    );
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFF0EDFF),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: purple,
        fontWeight: FontWeight.bold,
        fontSize: 10,
        letterSpacing: 1,
      ),
    ),
  );

  // ---------- Form ----------

  Widget _loginForm({bool compact = false}) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('Correo electrónico'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _emailController,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            decoration: _inputDecoration(
              'nombre@empresa.com',
              Icons.alternate_email_rounded,
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Ingresa un correo válido';
              }
              return null;
            },
          ),
          SizedBox(height: compact ? 12 : 20),
          _fieldLabel('Contraseña'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _passwordController,
            enabled: !_isSubmitting,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _signIn(),
            decoration:
                _inputDecoration(
                  'Ingresa tu contraseña',
                  Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: Semantics(
                    label: _obscurePassword
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    button: true,
                    child: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: muted,
                      ),
                    ),
                  ),
                ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Ingresa tu contraseña';
              }
              return null;
            },
          ),
          SizedBox(height: compact ? 18 : 28),
          _submitButton(),
        ],
      ),
    );
  }

  Widget _submitButton() {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [purple, Color(0xFF5A6DE0)]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: purple.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: _isSubmitting ? null : _signIn,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Iniciar sesión',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(
    label,
    style: const TextStyle(
      color: textColor,
      fontWeight: FontWeight.w600,
      fontSize: 13,
    ),
  );

  InputDecoration _inputDecoration(String hint, IconData icon) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFA0A8B8), fontSize: 13),
      prefixIcon: Icon(icon, color: purple, size: 19),
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
      border: border(Colors.transparent, 0),
      enabledBorder: border(const Color(0xFFE5E8F0)),
      focusedBorder: border(purple, 1.5),
      errorBorder: border(Colors.redAccent),
      focusedErrorBorder: border(Colors.redAccent, 1.5),
    );
  }

  // ---------- Tenant selection ----------

  Widget _tenantSelection() {
    final login = _pendingLogin;
    if (login == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final tenant in login.tenants)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: background,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _selectTenant(tenant),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE4E7F0)),
                  ),
                  child: Row(
                    children: [
                      _miniIcon(Icons.apartment_rounded, purple),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tenant.name,
                              style: const TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              tenant.role,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: purple,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        TextButton.icon(
          onPressed: () => setState(() {
            _pendingLogin = null;
            _errorMessage = null;
          }),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Volver al inicio de sesión'),
          style: TextButton.styleFrom(foregroundColor: purple),
        ),
      ],
    );
  }

  Widget _miniIcon(IconData icon, Color color) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: 20),
  );

  Widget _errorBox() => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFEEEE),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFFFCCCC)),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline, color: Colors.redAccent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _errorMessage!,
            style: const TextStyle(
              color: Color(0xFFB42318),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

// ---------- Brand panel (Widget independiente) ----------

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.compact});

  final bool compact;
  static const teal = Color(0xFF28B8B0);

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final showIllustration = screenHeight >= 800;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 36 : 48,
        vertical: compact ? 12 : 30,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF243B80), Color(0xFF344B9C), Color(0xFF624DC1)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -100,
            top: -80,
            child: _circle(280, Colors.white.withValues(alpha: 0.06)),
          ),
          Positioned(
            right: -45,
            bottom: -120,
            child: _circle(260, teal.withValues(alpha: 0.14)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: Image.asset(
                    'assets/img/krissoft_login.png',
                    fit: BoxFit.contain,
                    semanticLabel: 'KrisSoft Auditorías',
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.layers_rounded,
                      color: Colors.white,
                      size: 80,
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              Text(
                'Haz que cada\nproceso cuente.',
                style: TextStyle(
                  fontSize: compact ? 34 : 38,
                  height: compact ? 1.12 : 1.18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              Text(
                'Auditorías, calidad y cumplimiento '
                'empresarial en un solo lugar.',
                style: TextStyle(
                  fontSize: compact ? 14 : 15,
                  height: compact ? 1.35 : 1.6,
                  color: Color(0xFFDCE4FF),
                ),
              ),
              SizedBox(height: compact ? 12 : 20),
              _FeatureRow(
                Icons.fact_check_outlined,
                'Auditorías ISO',
                compact: compact,
              ),
              _FeatureRow(
                Icons.account_tree_outlined,
                'Gestión de procesos',
                compact: compact,
              ),
              _FeatureRow(
                Icons.auto_awesome_outlined,
                'Análisis inteligente',
                compact: compact,
              ),
              if (showIllustration) ...[
                const SizedBox(height: 32),
                const _IllustrationCard(),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// Helper global para el círculo decorativo
Widget _circle(double size, Color color) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
);

// ---------- Widgets extraídos ----------

class _FeatureRow extends StatelessWidget {
  const _FeatureRow(this.icon, this.label, {this.compact = false});

  final IconData icon;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 8 : 15),
      child: Row(
        children: [
          Container(
            width: compact ? 30 : 36,
            height: compact ? 30 : 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: Colors.white, size: compact ? 16 : 19),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF28B8B0).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF28B8B0),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestión inteligente',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Información organizada y decisiones claras.',
                  style: TextStyle(color: Color(0xFFDCE4FF), fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_outward_rounded, color: Colors.white),
        ],
      ),
    );
  }
}

class _SafeAccessFooter extends StatelessWidget {
  const _SafeAccessFooter();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.shield_outlined, size: 15, color: Color(0xFF718096)),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            'Acceso administrado de forma segura',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
          ),
        ),
      ],
    );
  }
}
