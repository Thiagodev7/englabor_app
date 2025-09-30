// lib/app/modules/medicoes/pages/empresa_selection_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../../theme/app_theme.dart';
import '../stores/medicoes_store.dart';

class EmpresaSelectionPage extends StatefulWidget {
  const EmpresaSelectionPage({Key? key}) : super(key: key);

  @override
  State<EmpresaSelectionPage> createState() => _EmpresaSelectionPageState();
}

class _EmpresaSelectionPageState extends State<EmpresaSelectionPage> {
  final store = Modular.get<MedicoesStore>();

  // Busca com debounce, igual ao padrão das outras páginas
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    store.loadEmpresas();
    _searchCtrl.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final q = _searchCtrl.text.trim();
      if (q != _query) setState(() => _query = q);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // -------------------- Helpers --------------------

  static String _maskCNPJ(String? cnpj) {
    if (cnpj == null || cnpj.isEmpty) return '—';
    final d = cnpj.replaceAll(RegExp(r'\D'), '');
    if (d.length != 14) return cnpj;
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/${d.substring(8, 12)}-${d.substring(12)}';
  }

  List<Map<String, dynamic>> _filtered(List items) {
    if (_query.isEmpty) return items.cast<Map<String, dynamic>>();
    final q = _query.toLowerCase();
    return items.where((e) {
      final n = ('${e['nome'] ?? ''}').toLowerCase();
      final c = ('${e['cnpj'] ?? ''}').toLowerCase();
      return n.contains(q) || c.contains(q);
    }).cast<Map<String, dynamic>>().toList();
  }

  // -------------------- UI --------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Selecione a Empresa'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: store.loadEmpresas,
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
            child: Column(
              children: [
                // ===== Busca + ações =====
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            labelText: 'Buscar por nome ou CNPJ',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Limpar',
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.clear),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Atualizar',
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: const Text('Atualizar'),
                          onPressed: store.loadEmpresas,
                        ),
                      ),
                    ],
                  ),
                ),

                // ===== Lista / Grid =====
                Expanded(
                  child: Observer(
                    builder: (_) {
                      if (store.loading && store.empresas.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (store.error != null && store.empresas.isEmpty) {
                        return _StateCard.error(
                          message: store.error!,
                          onRetry: store.loadEmpresas,
                        );
                      }

                      final data = _filtered(store.empresas);
                      final count = data.length;

                      if (count == 0) {
                        return _StateCard.empty(
                          message: _query.isEmpty
                              ? 'Nenhuma empresa encontrada.'
                              : 'Nenhum resultado para "$_query".',
                          onReset: _query.isEmpty
                              ? null
                              : () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async => store.loadEmpresas(),
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final w = c.maxWidth;
                            final orientation = MediaQuery.of(context).orientation;

                            // Breakpoints alinhados às outras telas
                            final int cross;
                            if (w < 640 && orientation == Orientation.portrait) {
                              cross = 1;
                            } else if (w < 820) {
                              cross = 2;
                            } else if (w < 1200) {
                              cross = 2;
                            } else {
                              cross = 3;
                            }

                            final double aspect =
                                (cross == 1) ? 16 / 6.5 : (orientation == Orientation.landscape ? 16 / 6 : 16 / 5.4);

                            return Column(
                              children: [
                                // contador discreto
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '$count ${count == 1 ? 'empresa' : 'empresas'}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: Theme.of(context).colorScheme.onSurface.withOpacity(.7),
                                          ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: cross,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: aspect,
                                    ),
                                    itemCount: data.length,
                                    itemBuilder: (_, i) {
                                      final emp = data[i];
                                      final nome = emp['nome'] as String? ?? '—';
                                      final cnpj = _maskCNPJ(emp['cnpj'] as String?);
                                      return Card(
                                        child: ListTile(
                                          onTap: () async {
                                            await store.selectEmpresa(emp['id'] as int);
                                            Modular.to.pushNamed('./funcionarios');
                                          },
                                          leading: const CircleAvatar(child: Icon(Icons.business)),
                                          title: Text(
                                            nome,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          subtitle: Text(cnpj),
                                          trailing: const Icon(Icons.chevron_right),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---- States (empty / error) --------------------------------------------------

class _StateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _StateCard._({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  factory _StateCard.empty({required String message, VoidCallback? onReset}) {
    return _StateCard._(
      icon: Icons.inventory_2_outlined,
      title: 'Nada por aqui',
      message: message,
      action: onReset == null
          ? null
          : OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.clear),
              label: const Text('Limpar busca'),
            ),
    );
  }

  factory _StateCard.error({required String message, VoidCallback? onRetry}) {
    return _StateCard._(
      icon: Icons.error_outline,
      title: 'Ocorreu um erro',
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 12),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(.7),
                      ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}