import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../../theme/app_theme.dart';
import '../../auth/stores/auth_store.dart';
import '../../../sync/sync_boot.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  void _logout(BuildContext context) {
    final store = Modular.get<AuthStore>();
    store.user = null;
    store.token = null;
    Modular.to.pushReplacementNamed('/login');
  }

  @override
  Widget build(BuildContext context) {
    SyncBoot.ensureStarted();
    final auth = Modular.get<AuthStore>();
    final rawName = _extractUserName(auth.user);
    final firstName = _firstName(rawName);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final orientation = MediaQuery.of(context).orientation;

            // ====== BREAKPOINTS ======
            // Pensados para desktop/tablet/phone e para landscape vs portrait
            final int cross = _crossAxisFor(w, orientation);
            final double aspect = _aspectFor(w, orientation);

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
                child: CustomScrollView(
                  slivers: [
                    // ===== HEADER =====
                    SliverToBoxAdapter(
                      child: _Header(
                        onLogout: () => _logout(context),
                        userName: rawName,
                        firstName: firstName,
                        logoAsset: 'assets/images/logo.png', // ajuste se preciso
                        compact: w < 640, // header mais enxuto em telas pequenas
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),

                    // ===== TÍTULO =====
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text('Ações rápidas',
                                style: Theme.of(context).textTheme.titleLarge),
                            const Spacer(),
                          ],
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),

                    // ===== GRID/LISTA =====
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cross,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: aspect,
                        ),
                        delegate: SliverChildListDelegate([
                          _FeatureCard(
                            icon: Icons.business,
                            label: 'Empresas',
                            subtitle: 'Cadastre e gerencie empresas',
                            onTap: () => Modular.to.pushNamed('/empresas'),
                            compact: cross == 1,
                          ),
                          _FeatureCard(
                            icon: Icons.build_rounded,
                            label: 'Equipamentos',
                            subtitle: 'Controle e importação',
                            onTap: () => Modular.to.pushNamed('/equipamentos'),
                            compact: cross == 1,
                          ),
                          _FeatureCard(
                            icon: Icons.graphic_eq, // Ruído
                            label: 'Medição de Ruído',
                            subtitle: 'Registros realizados',
                            onTap: () => Modular.to.pushNamed('/medicoes'),
                            compact: cross == 1,
                          ),
                          _FeatureCard(
                            icon: Icons.science, // Química
                            label: 'Medição Química',
                            subtitle: 'Registros realizados',
                            onTap: () => Modular.to.pushNamed('/medicoes'),
                            compact: cross == 1,
                          ),
                          _FeatureCard(
                            icon: Icons.whatshot, // Calor
                            label: 'Medição de Calor',
                            subtitle: 'Registros realizados',
                            onTap: () => Modular.to.pushNamed('/medicoes'),
                            compact: cross == 1,
                          ),
                          _FeatureCard(
                            icon: Icons.settings,
                            label: 'Admin',
                            subtitle: 'Configurações e acesso',
                            onTap: () => Modular.to.pushNamed('/admin'),
                            compact: cross == 1,
                          ),
                        ]),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ===== Helpers de layout =====
  static int _crossAxisFor(double w, Orientation o) {
    // Em portrait muito estreito vira lista (1 col).
    if (w < 520 && o == Orientation.portrait) return 1;
    if (w < 700) return 2;            // phones landscape / tablets pequenos
    if (w < 1100) return 2;           // tablets/desktop menor
    if (w < 1400) return 3;
    return 4;                         // desktop largo
  }

  static double _aspectFor(double w, Orientation o) {
    // Mantém altura agradável; mais "achatado" no landscape
    if (o == Orientation.landscape) {
      if (w < 700) return 16 / 7.5;
      if (w < 1100) return 16 / 7.0;
      return 16 / 7.0;
    }
    // portrait
    if (w < 520) return 16 / 8.8;   // lista/1col — mais alto
    if (w < 700) return 16 / 9.2;
    return 16 / 9.0;
  }

  // ===== Helpers de usuário =====
  static String _extractUserName(dynamic user) {
    if (user == null) return 'Usuário';
    try {
      final nome = (user.nome ?? user.name ?? '').toString().trim();
      if (nome.isNotEmpty) return nome;
      final email = (user.email ?? '').toString().trim();
      if (email.isNotEmpty) return email;
    } catch (_) {
      if (user is Map) {
        final nome = (user['nome'] ?? user['name'] ?? '').toString().trim();
        if (nome.isNotEmpty) return nome;
        final email = (user['email'] ?? '').toString().trim();
        if (email.isNotEmpty) return email;
      }
    }
    return 'Usuário';
  }

  static String _firstName(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty ? parts.first : full;
  }
}

/// ===== HEADER ================================================================
class _Header extends StatelessWidget {
  final VoidCallback onLogout;
  final String userName;
  final String firstName;
  final String logoAsset;
  final bool compact;

  const _Header({
    required this.onLogout,
    required this.userName,
    required this.firstName,
    required this.logoAsset,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isCompactWidth = MediaQuery.of(context).size.width < 520;
    final double logoBox = isCompactWidth ? 40 : 48;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primary.withOpacity(.92),
              AppTheme.secondary.withOpacity(.86),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withOpacity(.15),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
              child: Row(
                crossAxisAlignment:
                    compact ? CrossAxisAlignment.center : CrossAxisAlignment.end,
                children: [
                  _LogoBox(asset: logoAsset, size: logoBox),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                      children: [
                        Text(
                          'EngLabor — Painel',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          compact
                              ? 'Olá, $firstName 👋'
                              : 'Olá, $firstName 👋 • Gerencie empresas, funcionários, medições e equipamentos.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.white.withOpacity(.92)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _UserChip(name: userName),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withOpacity(.6)),
                    ),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sair'),
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoBox extends StatelessWidget {
  final String asset;
  final double size;
  const _LogoBox({required this.asset, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(.30)),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Icon(
          Icons.dashboard_rounded,
          color: Colors.white,
          size: size * 0.66,
        ),
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  final String name;
  const _UserChip({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : '?';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.white,
            child: Text(initial,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              name,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// ===== FEATURE CARD ==========================================================
class _FeatureCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool compact;

  const _FeatureCard({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.primary.withOpacity(.08);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          scale: _pressed ? 0.985 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              boxShadow: _hover
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(.06),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : const [],
            ),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: widget.compact ? 48 : 56,
                      height: widget.compact ? 48 : 56,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(widget.icon,
                          size: widget.compact ? 24 : 28,
                          color: AppTheme.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(.7)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}