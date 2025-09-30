// lib/app/modules/medicoes/pages/funcionario_selection_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../../theme/app_theme.dart';
import '../stores/medicoes_store.dart';

class FuncionarioSelectionPage extends StatefulWidget {
  const FuncionarioSelectionPage({Key? key}) : super(key: key);

  @override
  State<FuncionarioSelectionPage> createState() => _FuncionarioSelectionPageState();
}

class _FuncionarioSelectionPageState extends State<FuncionarioSelectionPage> {
  final store = Modular.get<MedicoesStore>();

  // Busca com debounce (mesmo padrão das outras)
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final q = _searchCtrl.text.trim();
      if (q != _query) setState(() => _query = q);
      //store.setSearch?.call(q); // se existir no store, mantém consistência com outras páginas
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // -------------------- Helpers --------------------

  IconData _iconForStatus(String s) {
    switch (s) {
      case 'ABERTO':
        return Icons.timelapse;
      case 'CONCLUIDO':
        return Icons.check_circle;
      default:
        return Icons.radio_button_unchecked;
    }
  }

  Color _colorForStatus(ThemeData theme, String s) {
    switch (s) {
      case 'ABERTO':
        return Colors.amber;
      case 'CONCLUIDO':
        return Colors.green;
      default:
        return theme.colorScheme.outline;
    }
  }

  Widget _statusChip(BuildContext context, String status) {
    final color = _colorForStatus(Theme.of(context), status);
    final icon = _iconForStatus(status);
    final label = status == 'ABERTO'
        ? 'Em aberto'
        : status == 'CONCLUIDO'
            ? 'Concluído'
            : 'Nenhuma medição';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _applyFilter(List items) {
    final list = items.cast<Map<String, dynamic>>();
    if (_query.isEmpty) return list;
    final q = _query.toLowerCase();
    return list.where((f) {
      final nome = (f['nome'] as String? ?? '').toLowerCase();
      final matricula = (f['matricula'] as String? ?? '').toLowerCase();
      return nome.contains(q) || matricula.contains(q);
    }).toList();
  }

  // -------------------- UI --------------------

  @override
  Widget build(BuildContext context) {
    final empresaId = store.selectedEmpresaId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Selecione o Funcionário'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        actions: [
          if (empresaId != null)
            IconButton(
              tooltip: 'Atualizar',
              icon: const Icon(Icons.refresh),
              onPressed: () => store.selectEmpresa(empresaId),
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
                // ===== Busca =====
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            labelText: 'Buscar por nome ou matrícula',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Limpar',
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                     // store.setSearch?.call('');
                                    },
                                    icon: const Icon(Icons.clear),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (empresaId != null)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: const Text('Atualizar'),
                          onPressed: () => store.selectEmpresa(empresaId),
                        ),
                    ],
                  ),
                ),

                // ===== Lista / Grid =====
                Expanded(
                  child: Observer(
                    builder: (_) {
                      if (store.loading && store.funcionarios.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (store.error != null && store.funcionarios.isEmpty) {
                        return _StateCard.error(
                          message: store.error!,
                          onRetry: empresaId == null ? null : () => store.selectEmpresa(empresaId),
                        );
                      }

                      final data = _applyFilter(store.funcionarios);
                      final count = data.length;

                      if (count == 0) {
                        return _StateCard.empty(
                          message: _query.isEmpty
                              ? 'Nenhum funcionário encontrado.'
                              : 'Nenhum resultado para "$_query".',
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async {
                          if (empresaId != null) await store.selectEmpresa(empresaId);
                        },
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final w = c.maxWidth;
                            final orientation = MediaQuery.of(context).orientation;

                            int cross;
                            if (w < 620 && orientation == Orientation.portrait) {
                              cross = 1;
                            } else if (w < 900) {
                              cross = 2;
                            } else if (w < 1280) {
                              cross = 3;
                            } else {
                              cross = 4;
                            }

                            double aspect;
                            if (cross == 1) {
                              aspect = 16 / 9.2;
                            } else if (cross == 2) {
                              aspect = (orientation == Orientation.landscape) ? 16 / 8.6 : 16 / 8.8;
                            } else if (cross == 3) {
                              aspect = 16 / 9.0;
                            } else {
                              aspect = 16 / 9.6;
                            }

                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '$count ${count == 1 ? 'funcionário' : 'funcionários'}',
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
                                      final f = data[i];
                                      final nome = f['nome'] as String? ?? '—';
                                      final matricula = f['matricula'] as String? ?? '';
                                      final status = (f['medicao_status'] as String? ?? 'NENHUMA').toUpperCase();

                                      return Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor:
                                                    _colorForStatus(Theme.of(context), status).withOpacity(.15),
                                                child: Icon(
                                                  _iconForStatus(status),
                                                  color: _colorForStatus(Theme.of(context), status),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      nome,
                                                      style: Theme.of(context).textTheme.titleMedium,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Wrap(
                                                      spacing: 8,
                                                      runSpacing: 4,
                                                      children: [
                                                        if (matricula.isNotEmpty)
                                                          _pill(context, Icons.badge_outlined, 'Matrícula $matricula'),
                                                        _statusChip(context, status),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Selecionar',
                                                icon: const Icon(Icons.chevron_right),
                                                onPressed: () {
                                                  Modular.to.pushNamed(
                                                    '/medicoes/form',
                                                    arguments: {
                                                      'empresaId': store.selectedEmpresaId,
                                                      'funcionarioId': f['id'],
                                                    },
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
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

  Widget _pill(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 13),
          overflow: TextOverflow.ellipsis,
        ),
      ]),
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

  const _StateCard.empty({required String message})
      : this._(
          icon: Icons.person_search_outlined,
          title: 'Nenhum registro',
          message: message,
        );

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