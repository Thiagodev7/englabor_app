// lib/app/modules/empresas/pages/empresas_page.dart
import 'dart:async';
import 'package:englabor_app/app/utils/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../theme/app_theme.dart';
import '../stores/empresas_store.dart';

class EmpresasPage extends StatefulWidget {
  const EmpresasPage({Key? key}) : super(key: key);

  @override
  State<EmpresasPage> createState() => _EmpresasPageState();
}

class _EmpresasPageState extends State<EmpresasPage> {
  final store = Modular.get<EmpresasStore>();

  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    store.loadAll();
    _searchCtrl.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() => _query = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---- Helpers --------------------------------------------------------------

  List<dynamic> _filtered() {
    if (_query.isEmpty) return store.companies;
    final q = _query.toLowerCase();
    return store.companies.where((c) {
      final n = (c.nome ?? '').toLowerCase();
      final cj = (c.cnpj ?? '').toLowerCase();
      return n.contains(q) || cj.contains(q);
    }).toList();
  }

  static String _maskCNPJ(String? cnpj) {
    if (cnpj == null) return '—';
    final d = cnpj.replaceAll(RegExp(r'\D'), '');
    if (d.length != 14) return cnpj;
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/${d.substring(8, 12)}-${d.substring(12)}';
  }

  // ---- Create / Delete ------------------------------------------------------

  void _openCreateForm() {
    final formKey = GlobalKey<FormState>();
    final nomeCtrl = TextEditingController();
    final cnpjCtrl = TextEditingController();
    final cnpjMask = MaskTextInputFormatter(
      mask: '##.###.###/####-##',
      filter: {"#": RegExp(r'\d')},
    );

    final content = Form(
      key: formKey,
      child: LayoutBuilder(
        builder: (context, c) {
          final isWide = c.maxWidth >= 520;
          final children = [
            SizedBox(
              width: isWide ? 320 : double.infinity,
              child: TextFormField(
                controller: nomeCtrl,
                decoration: const InputDecoration(labelText: 'Nome'),
                onChanged: (v) => store.newNome = v,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nome obrigatório' : null,
              ),
            ),
            SizedBox(width: isWide ? 12 : 0, height: isWide ? 0 : 8),
            SizedBox(
              width: isWide ? 180 : double.infinity,
              child: TextFormField(
                controller: cnpjCtrl,
                decoration: const InputDecoration(labelText: 'CNPJ'),
                keyboardType: TextInputType.number,
                inputFormatters: [cnpjMask],
                onChanged: (v) => store.newCnpj = v,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'CNPJ obrigatório';
                  if (!isValidCNPJ(v)) return 'CNPJ inválido';
                  return null;
                },
              ),
            ),
            if (store.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                store.errorMessage!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 14,
                ),
              ),
            ],
          ];

          return isWide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: children)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                );
        },
      ),
    );

    // Dialog em telas largas, BottomSheet em telas pequenas
    final isSmall = MediaQuery.of(context).size.width < 600;
    if (isSmall) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16, top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('Nova Empresa', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
              content,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        await store.addCompany();
                        if (!mounted) return;
                        if (store.errorMessage == null) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Empresa criada com sucesso')),
                          );
                        }
                      },
                      child: const Text('Salvar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Nova Empresa'),
          content: SizedBox(width: 520, child: content),
          actions: [
            TextButton(
              onPressed: () {
                store.errorMessage = null;
                Navigator.of(context).pop();
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.addCompany();
                if (!mounted) return;
                if (store.errorMessage == null) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Empresa criada com sucesso')),
                  );
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _confirmDelete(int id, String nome) async {
    final isSmall = MediaQuery.of(context).size.width < 600;

    Future<void> doDelete() async {
      await store.deleteCompany(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Empresa "$nome" excluída.')),
      );
    }

    if (isSmall) {
      final ok = await showModalBottomSheet<bool>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 36),
              const SizedBox(height: 8),
              Text('Excluir "$nome"?', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                'Isso também removerá todos os funcionários vinculados.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Excluir'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      if (ok == true) await doDelete();
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Confirmar exclusão'),
          content: Text(
            'Você tem certeza que deseja excluir a empresa "$nome"?\n\n'
            'Isso também removerá todos os funcionários vinculados a ela.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
          ],
        ),
      );
      if (ok == true) await doDelete();
    }
  }

  // ---- UI -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Empresas'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: store.loadAll,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Nova empresa',
            onPressed: _openCreateForm,
            icon: const Icon(Icons.add_business),
          ),
        ],
      ),
      floatingActionButton: LayoutBuilder(
        builder: (context, c) {
          final isWide = MediaQuery.of(context).size.width >= 900;
          return isWide
              ? FloatingActionButton.extended(
                  onPressed: _openCreateForm,
                  icon: const Icon(Icons.add),
                  label: const Text('Nova Empresa'),
                )
              : FloatingActionButton(
                  onPressed: _openCreateForm,
                  child: const Icon(Icons.add),
                );
        },
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
            child: Observer(
              builder: (_) {
                if (store.loading && store.companies.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (store.errorMessage != null && store.companies.isEmpty) {
                  return _StateCard.error(
                    message: store.errorMessage!,
                    onRetry: store.loadAll,
                  );
                }

                final data = _filtered();

                return Column(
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
                              onPressed: store.loadAll,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ===== Lista / Grid =====
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final w = c.maxWidth;
                          final orientation = MediaQuery.of(context).orientation;

                          final int cross;
                          if (w < 640 && orientation == Orientation.portrait) {
                            cross = 1; // lista no portrait estreito
                          } else if (w < 820) {
                            cross = 2;
                          } else if (w < 1200) {
                            cross = 2;
                          } else {
                            cross = 3;
                          }

                          final double aspect = (cross == 1)
                              ? 16 / 6.5 // cards mais altos na lista
                              : (orientation == Orientation.landscape ? 16 / 6 : 16 / 5.4);

                          if (data.isEmpty) {
                            return _StateCard.empty(
                              message: _query.isEmpty
                                  ? 'Nenhuma empresa encontrada.'
                                  : 'Nenhum resultado para "$_query".',
                              onReset: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            );
                          }

                          final grid = GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cross,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspect,
                            ),
                            itemCount: data.length,
                            itemBuilder: (_, i) {
                              final item = data[i];
                              return Card(
                                child: ListTile(
                                  onTap: () => Modular.to.pushNamed('/funcionarios/${item.id}'),
                                  leading: const CircleAvatar(child: Icon(Icons.business)),
                                  title: Text(
                                    item.nome ?? '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(_maskCNPJ(item.cnpj)),
                                  trailing: Wrap(
                                    spacing: 4,
                                    children: [
                                      IconButton(
                                        tooltip: 'Abrir funcionários',
                                        icon: const Icon(Icons.people_outline),
                                        onPressed: () => Modular.to.pushNamed('/funcionarios/${item.id}'),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir',
                                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                                        onPressed: () => _confirmDelete(item.id as int, item.nome ?? ''),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );

                          return RefreshIndicator(onRefresh: () async => store.loadAll(), child: grid);
                        },
                      ),
                    ),
                  ],
                );
              },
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