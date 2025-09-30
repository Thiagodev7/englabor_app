// lib/app/modules/equipamentos/pages/equipamentos_page.dart
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import '../../../theme/app_theme.dart';
import '../stores/equipamentos_store.dart';

class EquipamentosPage extends StatefulWidget {
  const EquipamentosPage({Key? key}) : super(key: key);

  @override
  State<EquipamentosPage> createState() => _EquipamentosPageState();
}

class _EquipamentosPageState extends State<EquipamentosPage> {
  final store = Modular.get<EquipamentosStore>();

  // Form
  final _formKey = GlobalKey<FormState>();

  // Busca com debounce
  final _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _debounce;
  Duration get _debounceDuration => const Duration(milliseconds: 300);

  // Filtros / ordenação
  _StatusFilter _status = _StatusFilter.all;
  _SortBy _sortBy = _SortBy.dueDateAsc;

  @override
  void initState() {
    super.initState();
    store.loadAll();

    _searchCtrl.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(_debounceDuration, () {
        final q = _searchCtrl.text.trim();
        if (_query != q) {
          setState(() => _query = q);
        }
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ========= Importação =========
  Future<void> _onImportPressed() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (res == null) return;

    Uint8List? bytes = res.files.single.bytes;
    final name = res.files.single.name;

    if (bytes == null && res.files.single.path != null) {
      bytes = await File(res.files.single.path!).readAsBytes();
    }
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível ler o arquivo.')),
      );
      return;
    }

    await store.importFile(bytes, name);

    if (!mounted) return;
    final snack = 'Importados: ${store.importedCount} • '
        'Atualizados: ${store.updatedCount} • '
        'Erros: ${store.importErrors.length}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(snack),
      action: store.importErrors.isNotEmpty
          ? SnackBarAction(label: 'Ver erros', onPressed: _showImportErrors)
          : null,
    ));
  }

  void _showImportErrors() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        final errs = store.importErrors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Erros de importação (${errs.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SizedBox(
                  height: 360,
                  child: ListView.separated(
                    itemCount: errs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) => Text(errs[i].toString()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ========= Formulário =========
  Future<void> _showForm([Map<String, dynamic>? eq]) async {
    store.setEditing(eq);

    final isSmall = MediaQuery.of(context).size.width < 600;
    final form = _FormFields(
      formKey: _formKey,
      store: store,
    );

    Future<void> onSave() async {
      if (!_formKey.currentState!.validate()) return;
      await store.save();
      if (!mounted) return;
      if (store.formError == null) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(eq == null ? 'Equipamento criado' : 'Equipamento atualizado')),
        );
      }
    }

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
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    eq == null ? 'Novo Equipamento' : 'Editar Equipamento',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              form,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: onSave,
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
          title: Text(eq == null ? 'Novo Equipamento' : 'Editar Equipamento'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: form,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
            FilledButton(onPressed: onSave, child: const Text('Salvar')),
          ],
        ),
      );
    }
  }

  // ========= Helpers =========
  DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) {
      try {
        return DateTime.tryParse(v);
      } catch (_) {}
    }
    return null;
  }

  _Validity _validityFrom(Map<String, dynamic> eq) {
    final now = DateTime.now();
    final venc = _parseDate(eq['data_vencimento']);
    if (venc == null) return _Validity.label('-', Colors.grey.withOpacity(.2));
    final diff = venc.difference(now).inDays;
    if (diff < 0) {
      return _Validity.label('Vencido', Colors.red.withOpacity(.12), icon: Icons.error);
    }
    if (diff <= 60) {
      return _Validity.label('Vence em $diff d', Colors.amber.withOpacity(.18), icon: Icons.schedule);
    }
    return _Validity.label('OK', Colors.green.withOpacity(.15), icon: Icons.check_circle_outline);
  }

  _StatusFilter _statusOf(Map<String, dynamic> eq) {
    final venc = _parseDate(eq['data_vencimento']);
    if (venc == null) return _StatusFilter.unknown;
    final diff = venc.difference(DateTime.now()).inDays;
    if (diff < 0) return _StatusFilter.expired;
    if (diff <= 60) return _StatusFilter.dueSoon;
    return _StatusFilter.ok;
  }

  List<Map<String, dynamic>> _filteredSorted() {
    final items = store.items.cast<Map<String, dynamic>>();
    // Busca
    Iterable<Map<String, dynamic>> res = items;
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      res = res.where((e) {
        final tipo = '${e['tipo'] ?? ''}'.toLowerCase();
        final marca = '${e['marca'] ?? ''}'.toLowerCase();
        final modelo = '${e['modelo'] ?? ''}'.toLowerCase();
        final numSerie = '${e['numero_serie'] ?? ''}'.toLowerCase();
        return tipo.contains(q) || marca.contains(q) || modelo.contains(q) || numSerie.contains(q);
      });
    }
    // Status
    res = res.where((e) {
      if (_status == _StatusFilter.all) return true;
      return _statusOf(e) == _status;
    });

    final list = res.toList();

    // Ordenação
    if (_sortBy == _SortBy.typeAZ) {
      list.sort((a, b) => ('${a['tipo'] ?? ''}').toLowerCase().compareTo(('${b['tipo'] ?? ''}').toLowerCase()));
    } else {
      int cmp(Map a, Map b) {
        final da = _parseDate(a['data_vencimento']);
        final db = _parseDate(b['data_vencimento']);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      }
      list.sort(cmp);
    }

    return list;
  }

  Future<void> _confirmDelete(int id, String titulo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar exclusão'),
        content: Text('Deseja excluir o equipamento "$titulo"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) {
      await store.deleteItem(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Equipamento "$titulo" excluído.')));
    }
  }

  // ========= UI =========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipamentos'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
            onPressed: store.loadAll,
          ),
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Importar Excel',
            onPressed: _onImportPressed,
          ),
        ],
      ),
      floatingActionButton: LayoutBuilder(
        builder: (context, c) {
          final isWide = MediaQuery.of(context).size.width >= 900;
          return isWide
              ? FloatingActionButton.extended(
                  onPressed: () => _showForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo Equipamento'),
                )
              : FloatingActionButton(
                  onPressed: () => _showForm(),
                  child: const Icon(Icons.add),
                );
        },
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
            child: Observer(builder: (_) {
              if (store.loading && store.items.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (store.error != null && store.items.isEmpty) {
                return _StateCard.error(
                  message: store.error!,
                  onRetry: store.loadAll,
                );
              }

              final data = _filteredSorted();
              if (data.isEmpty) {
                return _StateCard.empty(
                  message: _query.isEmpty
                      ? 'Nenhum equipamento.'
                      : 'Nenhum resultado para "$_query".',
                  onReset: () {
                    _searchCtrl.clear();
                    setState(() {
                      _query = '';
                      _status = _StatusFilter.all;
                    });
                  },
                );
              }

              return Column(
                children: [
                  // ===== Filtros / busca / ordenação =====
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      children: [
                        LayoutBuilder(builder: (context, cc) {
                          final isNarrow = cc.maxWidth < 560;
                          return Wrap(
                            alignment: WrapAlignment.start,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: isNarrow ? cc.maxWidth : 280,
                                  maxWidth: isNarrow ? cc.maxWidth : 520,
                                ),
                                child: TextField(
                                  controller: _searchCtrl,
                                  decoration: InputDecoration(
                                    labelText: 'Buscar por tipo, marca, modelo ou Nº série',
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
                              PopupMenuButton<_SortBy>(
                                tooltip: 'Ordenar',
                                onSelected: (s) => setState(() => _sortBy = s),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: _SortBy.dueDateAsc,
                                    child: ListTile(
                                      leading: Icon(Icons.schedule),
                                      title: Text('Vencimento (mais próximo)'),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: _SortBy.typeAZ,
                                    child: ListTile(
                                      leading: Icon(Icons.sort_by_alpha),
                                      title: Text('Tipo (A → Z)'),
                                    ),
                                  ),
                                ],
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.sort),
                                  label: Text(_sortBy == _SortBy.dueDateAsc ? 'Vencimento' : 'Tipo A→Z'),
                                  onPressed: null,
                                ),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.refresh),
                                label: const Text('Atualizar'),
                                onPressed: store.loadAll,
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _statusChip('Todos', _StatusFilter.all),
                              _statusChip('OK', _StatusFilter.ok, icon: Icons.check_circle_outline),
                              _statusChip('Até 60d', _StatusFilter.dueSoon, icon: Icons.schedule),
                              _statusChip('Vencido', _StatusFilter.expired, icon: Icons.error_outline),
                              _statusChip('—', _StatusFilter.unknown, icon: Icons.help_outline),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ===== Grid =====
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => store.loadAll(),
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

                          // largura da célula (aprox.)
                          final double tileW =
                              (w - 32 - (cross - 1) * 12) / cross;

                          final bool compact = tileW < 420;

                          // trailing controls width (≈): 2 ícones ou menu ⋮
                          final double trailingW = compact ? 40 : 96;

                          // espaço que sobra para os "pills"
                          final double maxPill =
                              math.max(120, tileW - 54 /*thumb*/ - 12 /*gap*/ - trailingW - 32 /*margens*/);

                          // Células um pouco mais altas
                          double aspect;
                          if (cross == 1) {
                            aspect = 16 / 9.8;
                          } else if (cross == 2) {
                            aspect = (orientation == Orientation.landscape) ? 16 / 9.8 : 16 / 9.3;
                          } else if (cross == 3) {
                            aspect = 16 / 9.5;
                          } else {
                            aspect = 16 / 10.4;
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cross,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspect,
                            ),
                            itemCount: data.length,
                            itemBuilder: (_, i) {
                              final eq = data[i];
                              final tipo = '${eq['tipo'] ?? '—'}';
                              final marca = '${eq['marca'] ?? '—'}';
                              final modelo = '${eq['modelo'] ?? '—'}';
                              final numSerie = '${eq['numero_serie'] ?? '—'}';
                              final venc = _parseDate(eq['data_vencimento']);
                              final validade = _validityFrom(eq);

                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.primary.withOpacity(.08),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: const Icon(Icons.build_outlined),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              tipo,
                                              style: Theme.of(context).textTheme.titleMedium,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                _pill(context, Icons.badge_outlined, 'Série $numSerie', maxWidth: maxPill),
                                                if (!compact)
                                                  _pill(context, Icons.precision_manufacturing_outlined, '$marca • $modelo', maxWidth: maxPill),
                                                if (venc != null)
                                                  _pill(context, Icons.event, 'Vence: ${venc.toLocal().toString().split(' ').first}', maxWidth: maxPill),
                                                _chip(context, validade),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (compact)
                                        PopupMenuButton<String>(
                                          tooltip: 'Ações',
                                          onSelected: (v) {
                                            if (v == 'edit') _showForm(eq);
                                            if (v == 'del') _confirmDelete(eq['id'] as int, tipo);
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: ListTile(
                                                leading: Icon(Icons.edit_outlined),
                                                title: Text('Editar'),
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'del',
                                              child: ListTile(
                                                leading: Icon(Icons.delete_outline, color: Colors.red),
                                                title: Text('Excluir'),
                                              ),
                                            ),
                                          ],
                                          child: const Icon(Icons.more_vert),
                                        )
                                      else ...[
                                        IconButton(
                                          tooltip: 'Editar',
                                          icon: const Icon(Icons.edit_outlined),
                                          onPressed: () => _showForm(eq),
                                        ),
                                        IconButton(
                                          tooltip: 'Excluir',
                                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                                          onPressed: () => _confirmDelete(eq['id'] as int, tipo),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  // ====== UI helpers ======
  Widget _statusChip(String label, _StatusFilter value, {IconData? icon}) {
    final selected = _status == value;
    return ChoiceChip(
      label: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14),
          const SizedBox(width: 4),
        ],
        Text(label),
      ]),
      selected: selected,
      onSelected: (_) => setState(() => _status = value),
    );
  }

  Widget _pill(BuildContext context, IconData icon, String text, {double? maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? 260),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(.08),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(BuildContext context, _Validity v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: v.color, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (v.icon != null) ...[
          Icon(v.icon, size: 14),
          const SizedBox(width: 4),
        ],
        Text(v.label),
      ]),
    );
  }
}

// ===== Form fields ============================================================

class _FormFields extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final EquipamentosStore store;
  const _FormFields({required this.formKey, required this.store});

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: SingleChildScrollView(
        child: Column(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 260,
                  child: TextFormField(
                    initialValue: store.tipo,
                    decoration: const InputDecoration(labelText: 'Tipo'),
                    onChanged: (v) => store.tipo = v,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    initialValue: store.marca,
                    decoration: const InputDecoration(labelText: 'Marca'),
                    onChanged: (v) => store.marca = v,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    initialValue: store.modelo,
                    decoration: const InputDecoration(labelText: 'Modelo'),
                    onChanged: (v) => store.modelo = v,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    initialValue: store.numeroSerie,
                    decoration: const InputDecoration(labelText: 'Nº Série'),
                    onChanged: (v) => store.numeroSerie = v,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: _DateField(
                    label: 'Data Última Calibração',
                    date: store.dataUltimaCalibracao,
                    onPick: (d) => store.dataUltimaCalibracao = d,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    initialValue: store.numeroCertificado,
                    decoration: const InputDecoration(labelText: 'Nº Certificado'),
                    onChanged: (v) => store.numeroCertificado = v,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: _DateField(
                    label: 'Data Vencimento',
                    date: store.dataVencimento,
                    onPick: (d) => store.dataVencimento = d,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Observer(builder: (_) {
              if (store.formError == null) return const SizedBox.shrink();
              return Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  store.formError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// Campo de data “tapável”
class _DateField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final ValueChanged<DateTime?> onPick;
  const _DateField({required this.label, required this.date, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        onPick(d);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(
          date != null ? date!.toLocal().toString().split(' ').first : 'Selecione',
        ),
      ),
    );
  }
}

class _Validity {
  final String label;
  final Color color;
  final IconData? icon;
  _Validity(this.label, this.color, [this.icon]);
  factory _Validity.label(String l, Color c, {IconData? icon}) => _Validity(l, c, icon);
}

// ===== Enums p/ filtros/ordenação ============================================

enum _StatusFilter { all, ok, dueSoon, expired, unknown }
enum _SortBy { dueDateAsc, typeAZ }

// ===== State cards ============================================================

class _StateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _StateCard._({required this.icon, required this.title, required this.message, this.action});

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