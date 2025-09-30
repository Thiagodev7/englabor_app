// lib/app/modules/auth/pages/login_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:mobx/mobx.dart' show reaction, ReactionDisposer;
import '../../../theme/app_theme.dart';
import '../stores/auth_store.dart';

/// Imagens
const kLoginSideImage = 'assets/images/higiene.jpeg';
const kBrandLogo      = 'assets/images/logo.png';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _passFocus = FocusNode();
  bool _obscure = true;

  late final AnimationController _anim;
  late final Animation<double> _fadeImage;
  late final Animation<Offset> _slideImage;
  late final Animation<double> _fadeCard;
  late final Animation<Offset> _slideCard;

  late final ReactionDisposer _idReaction;

  AuthStore get store => Modular.get<AuthStore>();

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
    _fadeImage = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    _slideImage = Tween<Offset>(begin: const Offset(-0.08, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _fadeCard = CurvedAnimation(parent: _anim, curve: const Interval(0.15, 1, curve: Curves.easeOut));
    _slideCard = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: const Interval(0.15, 1, curve: Curves.easeOutCubic)));

    // preenche se já houver prefs
    _idCtrl.text = store.identifier;
    _passCtrl.text = store.password;

    // mantém controller sincronizado quando o store.identifier mudar (ex.: após _loadPrefs)
    _idReaction = reaction<String>(
      (_) => store.identifier,
      (value) {
        if (_idCtrl.text != value) {
          _idCtrl.text = value;
          _idCtrl.selection = TextSelection.collapsed(offset: value.length);
        }
      },
    );

    _anim.forward();
  }

  @override
  void dispose() {
    _idReaction();
    _anim.dispose();
    _idCtrl.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await store.login(_idCtrl.text.trim(), _passCtrl.text);
    if (ok) Modular.to.pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _DecorBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isWide = constraints.maxWidth >= 900;
                final double horizontalPad = isWide ? 32 : 16;
                final double verticalPad = isWide ? 32 : 16;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(horizontalPad, verticalPad, horizontalPad, verticalPad),
                      child: isWide
                          ? _WideLayout(
                              fadeImage: _fadeImage,
                              slideImage: _slideImage,
                              fadeCard: _fadeCard,
                              slideCard: _slideCard,
                              buildLeftPanel: _buildLeftImageSquare,
                              buildRightCard: () => _LoginCard(
                                formKey: _formKey,
                                idCtrl: _idCtrl,
                                passCtrl: _passCtrl,
                                passFocus: _passFocus,
                                obscure: _obscure,
                                onToggleObscure: () => setState(() => _obscure = !_obscure),
                                onSubmit: _submit,
                                store: store,
                              ),
                            )
                          : _PortraitLayout(
                              fadeImage: _fadeImage,
                              slideImage: _slideImage,
                              fadeCard: _fadeCard,
                              slideCard: _slideCard,
                              banner: _buildTopBanner,
                              card: () => _LoginCard(
                                formKey: _formKey,
                                idCtrl: _idCtrl,
                                passCtrl: _passCtrl,
                                passFocus: _passFocus,
                                obscure: _obscure,
                                onToggleObscure: () => setState(() => _obscure = !_obscure),
                                onSubmit: _submit,
                                store: store,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 12, right: 12, bottom: 8,
            child: Opacity(
              opacity: .65,
              child: Center(
                child: Text(
                  '© ${DateTime.now().year} EngLabor • Acesso restrito',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftImageSquare(BuildContext context, BoxConstraints c) {
    final theme = Theme.of(context);
    final double maxSide = c.biggest.shortestSide.clamp(320.0, 560.0);

    return SlideTransition(
      position: _slideImage,
      child: FadeTransition(
        opacity: _fadeImage,
        child: Center(
          child: Card(
            elevation: 10,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius * 1.2),
              side: BorderSide(color: theme.colorScheme.onSurface.withOpacity(.06)),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              color: theme.colorScheme.surface,
              child: SizedBox.square(
                dimension: maxSide - 32,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(.05),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            alignment: Alignment.center,
                            child: Image.asset(
                              kLoginSideImage,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Padding(
                                padding: const EdgeInsets.all(32),
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 72,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: theme.colorScheme.onSurface.withOpacity(.1),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return SlideTransition(
      position: _slideImage,
      child: FadeTransition(
        opacity: _fadeImage,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  color: color.surface.withOpacity(.9),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Image.asset(
                      kLoginSideImage,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.image_not_supported_outlined,
                        size: 56,
                        color: color.primary,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white.withOpacity(.6), width: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================== LAYOUTS (mesmos do seu arquivo anterior) ==================

class _WideLayout extends StatelessWidget {
  const _WideLayout({
    required this.fadeImage,
    required this.slideImage,
    required this.fadeCard,
    required this.slideCard,
    required this.buildLeftPanel,
    required this.buildRightCard,
  });

  final Animation<double> fadeImage;
  final Animation<Offset> slideImage;
  final Animation<double> fadeCard;
  final Animation<Offset> slideCard;
  final Widget Function(BuildContext, BoxConstraints) buildLeftPanel;
  final Widget Function() buildRightCard;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: LayoutBuilder(builder: buildLeftPanel)),
        const SizedBox(width: 28),
        Expanded(
          child: Center(
            child: SlideTransition(
              position: slideCard,
              child: FadeTransition(opacity: fadeCard, child: buildRightCard()),
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({
    required this.fadeImage,
    required this.slideImage,
    required this.fadeCard,
    required this.slideCard,
    required this.banner,
    required this.card,
  });

  final Animation<double> fadeImage;
  final Animation<Offset> slideImage;
  final Animation<double> fadeCard;
  final Animation<Offset> slideCard;
  final Widget Function(BuildContext) banner;
  final Widget Function() card;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            banner(context),
            const SizedBox(height: 20),
            SlideTransition(position: slideCard, child: FadeTransition(opacity: fadeCard, child: card())),
          ],
        ),
      ),
    );
  }
}

// ================== CARD DE LOGIN (com toggle) ==================

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.idCtrl,
    required this.passCtrl,
    required this.passFocus,
    required this.obscure,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.store,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController idCtrl;
  final TextEditingController passCtrl;
  final FocusNode passFocus;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final AuthStore store;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final color = Theme.of(context).colorScheme;

    return Observer(
      builder: (_) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radius * 1.2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color.surface.withOpacity(.75),
                border: Border.all(color: Colors.white.withOpacity(.22)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.08),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              // ---- SCROLL interno do card (evita overflow com teclado) ----
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  22, 22, 22,
                  // adiciona espaço quando o teclado aparece
                  22 + mq.viewInsets.bottom,
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            kBrandLogo,
                            height: 44,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: idCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Usuário ou e-mail',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        onChanged: (v) => store.identifier = v,
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Informe seu usuário ou e-mail' : null,
                        onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(passFocus),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: passCtrl,
                        focusNode: passFocus,
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: obscure ? 'Mostrar senha' : 'Ocultar senha',
                            icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: onToggleObscure,
                          ),
                        ),
                        obscureText: obscure,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onChanged: (v) => store.password = v,
                        onFieldSubmitted: (_) => onSubmit(),
                        validator: (v) => (v == null || v.isEmpty) ? 'Informe sua senha' : null,
                      ),

                      // Toggle "Lembrar de mim" (compacto)
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: store.rememberMe,
                        onChanged: (v) => store.setRememberMe(v ?? false),
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text('Lembrar de mim'),
                      ),

                      const SizedBox(height: 8),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          icon: store.loading
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.login),
                          label: Text(store.loading ? 'Entrando...' : 'Entrar'),
                          onPressed: store.loading ? null : onSubmit,
                        ),
                      ),

                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        child: (store.errorMessage != null && store.errorMessage!.isNotEmpty)
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(store.errorMessage!, style: TextStyle(color: color.error)),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 8),

                      // Links — usando Wrap, quebra em 2 linhas se faltar espaço
                     
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// ================== DECOR DE FUNDO (inalterado) ==================

class _DecorBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return CustomPaint(
      painter: _BgPainter(color),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.primary.withOpacity(.06),
              color.surfaceVariant.withOpacity(.04),
              color.surface.withOpacity(.9),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
    );
  }
}

class _BgPainter extends CustomPainter {
  _BgPainter(this.scheme);
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24);
    paint.color = scheme.primary.withOpacity(.10);
    canvas.drawCircle(Offset(size.width * .15, size.height * .2), 120, paint);
    paint.color = scheme.secondary.withOpacity(.08);
    canvas.drawCircle(Offset(size.width * .85, size.height * .15), 90, paint);
    paint.color = scheme.tertiary.withOpacity(.07);
    canvas.drawCircle(Offset(size.width * .75, size.height * .8), 140, paint);
  }

  @override
  bool shouldRepaint(covariant _BgPainter oldDelegate) => oldDelegate.scheme != scheme;
}