import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';

import '../../../theme/app_theme.dart';
import '../stores/medicoes_store.dart';

class MedicaoFormPage extends StatefulWidget {
  const MedicaoFormPage({Key? key}) : super(key: key);

  @override
  State<MedicaoFormPage> createState() => _MedicaoFormPageState();
}

class _MedicaoFormPageState extends State<MedicaoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _store = Modular.get<MedicoesStore>();
  final _picker = ImagePicker();
  late final int _empresaId;
  late final int _funcionarioId;
  final _dateFmt = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final args = Modular.args.data as Map<String, dynamic>;
    _empresaId = args['empresaId'] as int;
    _funcionarioId = args['funcionarioId'] as int;

    _store.resetForm();
    _store.loadEmpresas();
    _store.loadEquipamentos();
    _store.initMedicao(_funcionarioId);
  }

  Future<TimeOfDay?> _pickTime(BuildContext ctx, TimeOfDay? initial) =>
      showTimePicker(context: ctx, initialTime: initial ?? TimeOfDay.now());

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _store.dataMedicao ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) _store.dataMedicao = d;
  }

  Future<void> _pickPhoto() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (file != null) {
      final bytes = await File(file.path).readAsBytes();
      _store.setFoto(base64Encode(bytes));
    }
  }

  Future<void> _chooseFromGallery() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (file != null) {
      final bytes = await File(file.path).readAsBytes();
      _store.setFoto(base64Encode(bytes));
    }
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_store.currentMedicao == null ? 'Nova Medição' : 'Editar Medição'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Observer(builder: (_) {
        if (_store.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppTheme.pageMaxWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // ===== Seção: Identificação =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Identificação'),
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Empresa'),
                            items: _store.empresas
                                .map((e) => DropdownMenuItem<int>(
                                      value: e['id'] as int,
                                      child: Text(e['nome'] as String),
                                    ))
                                .toList(),
                            value: _store.selectedEmpresaId,
                            onChanged: (v) {
                              if (v != null) _store.selectEmpresa(v);
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Equipamento'),
                            items: _store.equipList
                                .map((e) => DropdownMenuItem<int>(
                                      value: e['id'] as int,
                                      child: Text('${e['tipo']} • ${e['numero_serie']}'),
                                    ))
                                .toList(),
                            value: _store.equipamentoId,
                            onChanged: (v) => _store.equipamentoId = v,
                            validator: (v) => v == null ? 'Selecione o equipamento' : null,
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: _pickDate,
                            child: InputDecorator(
                              decoration: const InputDecoration(labelText: 'Data'),
                              child: Text(
                                _store.dataMedicao != null ? _dateFmt.format(_store.dataMedicao!) : 'Selecione (opcional)',
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Horários =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Horários'),
                          Row(children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final t = await _pickTime(context, _store.horaInicio);
                                  if (t != null) _store.setHoraInicio(t);
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Hora Início'),
                                  child: Text(_store.horaInicio?.format(context) ?? 'Selecione'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final t = await _pickTime(context, _store.horaFim);
                                  if (t != null) _store.setHoraFim(t);
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Hora Fim'),
                                  child: Text(_store.horaFim?.format(context) ?? 'Selecione'),
                                ),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _store.tempoMostragemCtrl,
                            decoration: const InputDecoration(labelText: 'Tempo Mostragem', suffixText: '(hh:mm:ss)'),
                            readOnly: true,
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Resultados / Calibração / Desvio =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Resultados & Calibração'),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.nenQ5Ctrl,
                                  decoration: const InputDecoration(labelText: 'NEN Q5', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.lavgQ5Ctrl,
                                  decoration: const InputDecoration(labelText: 'LAVG Q5', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.nenQ3Ctrl,
                                  decoration: const InputDecoration(labelText: 'NEN Q3', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.lavgQ3Ctrl,
                                  decoration: const InputDecoration(labelText: 'LAVG Q3', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.calibInicialCtrl,
                                  decoration: const InputDecoration(labelText: 'Calibração Inicial', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.calibFinalCtrl,
                                  decoration: const InputDecoration(labelText: 'Calibração Final', suffixText: 'dB(A)'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              // Horários de calibração (NOVOS)
                              SizedBox(
                                width: 220,
                                child: InkWell(
                                  onTap: () async {
                                    final t = await _pickTime(context, _store.horaCalibracaoInicio);
                                    if (t != null) _store.setHoraCalibracaoInicio(t);
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(labelText: 'Hora Calibração (Início)'),
                                    child: Text(_store.horaCalibracaoInicio?.format(context) ?? 'Selecione'),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: InkWell(
                                  onTap: () async {
                                    final t = await _pickTime(context, _store.horaCalibracaoFim);
                                    if (t != null) _store.setHoraCalibracaoFim(t);
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(labelText: 'Hora Calibração (Fim)'),
                                    child: Text(_store.horaCalibracaoFim?.format(context) ?? 'Selecione'),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: TextFormField(
                                  controller: _store.desvioCtrl,
                                  decoration: const InputDecoration(labelText: 'Desvio'),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Pausa =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Pausa'),
                          TextFormField(
                            controller: _store.tempoPausaCtrl,
                            decoration: const InputDecoration(labelText: 'Tempo Pausa', suffixText: '(hh:mm)'),
                            readOnly: true,
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final t = await _pickTime(context, _store.inicioPausa);
                                  if (t != null) _store.setInicioPausa(t);
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Início Pausa'),
                                  child: Text(_store.inicioPausa?.format(context) ?? 'Selecione'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final t = await _pickTime(context, _store.finalPausa);
                                  if (t != null) _store.setFinalPausa(t);
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Fim Pausa'),
                                  child: Text(_store.finalPausa?.format(context) ?? 'Selecione'),
                                ),
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Jornada & Observações =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Jornada & Observações'),
                          TextFormField(
                            controller: _store.jornadaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Jornada de Trabalho',
                              hintText: 'hh:mm[:ss]',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _store.obsCtrl,
                            decoration: const InputDecoration(labelText: 'Observações'),
                            maxLines: 3,
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Protetor Auditivo (NOVO) =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Protetor Auditivo'),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: 260,
                                child: TextFormField(
                                  controller: _store.protetorEquipCtrl,
                                  decoration: const InputDecoration(labelText: 'Equipamento (ex.: Plug, Concha)'),
                                ),
                              ),
                              SizedBox(
                                width: 200,
                                child: TextFormField(
                                  controller: _store.protetorCaCtrl,
                                  decoration: const InputDecoration(labelText: 'CA'),
                                ),
                              ),
                              SizedBox(
                                width: 260,
                                child: TextFormField(
                                  controller: _store.protetorFabricanteCtrl,
                                  decoration: const InputDecoration(labelText: 'Fabricante'),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: InkWell(
                                  onTap: () async {
                                    final d = await showDatePicker(
                                      context: context,
                                      initialDate: _store.protetorValidade ?? DateTime.now(),
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                    );
                                    if (d != null) setState(() => _store.protetorValidade = d);
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(labelText: 'Validade'),
                                    child: Text(
                                      _store.protetorValidade != null
                                          ? _dateFmt.format(_store.protetorValidade!)
                                          : 'Selecione',
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: DropdownButtonFormField<String>(
                                  value: _store.protetorSituacao,
                                  items: const [
                                    DropdownMenuItem(value: 'Adequado', child: Text('Adequado')),
                                    DropdownMenuItem(value: 'Inadequado', child: Text('Inadequado')),
                                    DropdownMenuItem(value: 'Não utiliza', child: Text('Não utiliza')),
                                  ],
                                  onChanged: (v) => setState(() => _store.protetorSituacao = v),
                                  decoration: const InputDecoration(labelText: 'Situação'),
                                ),
                              ),
                            ],
                          ),
                          
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Foto =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Foto do Funcionário'),
                          Container(
                            height: 160,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(AppTheme.radius),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _store.foto != null
                                ? Image.memory(base64Decode(_store.foto!), fit: BoxFit.cover)
                                : const Center(child: Text('Nenhuma foto')),
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.camera_alt),
                                label: const Text('Tirar Foto'),
                                onPressed: _pickPhoto,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.photo_library),
                                label: const Text('Galeria'),
                                onPressed: _chooseFromGallery,
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ===== Seção: Assinatura =====
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _sectionTitle('Assinatura'),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.edit),
                            label: const Text('Capturar Assinatura'),
                            onPressed: () async {
                              _store.assinaturaCtrl.clear();
                              await showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Assine abaixo'),
                                  content: SizedBox(
                                    width: MediaQuery.of(context).size.width * 0.8,
                                    height: 200,
                                    child: Signature(
                                      controller: _store.assinaturaCtrl,
                                      backgroundColor: Colors.grey[200]!,
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      child: const Text('Limpar'),
                                      onPressed: () => _store.assinaturaCtrl.clear(),
                                    ),
                                    ElevatedButton(
                                      child: const Text('OK'),
                                      onPressed: () async {
                                        await _store.salvarAssinatura();
                                        if (!mounted) return;
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Observer(builder: (_) {
                            final bytes = _store.assinaturaBytes;
                            if (bytes == null) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Assinatura capturada:'),
                                const SizedBox(height: 4),
                                Image.memory(bytes, height: 100),
                              ],
                            );
                          }),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ===== Ações =====
                    Row(children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (!_formKey.currentState!.validate()) return;
                            await _store.submit(_funcionarioId, 'ABERTO');
                            if (_store.error == null) {
                              await _store.selectEmpresa(_empresaId);
                              if (!mounted) return;
                              Modular.to.pop();
                            }
                          },
                          child: const Text('Atualizar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (!_formKey.currentState!.validate()) return;
                            await _store.submit(_funcionarioId, 'CONCLUIDO');
                            if (_store.error == null) {
                              await _store.selectEmpresa(_empresaId);
                              if (!mounted) return;
                              Modular.to.pop();
                            }
                          },
                          child: const Text('Finalizar'),
                        ),
                      ),
                    ]),

                    // Erros
                    if (_store.fieldErrors != null) ...[
                      const SizedBox(height: 12),
                      ..._store.fieldErrors!.map((fe) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${fe.field}: ${fe.message}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          )),
                    ],
                    if (_store.error != null) ...[
                      const SizedBox(height: 12),
                      Text(_store.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}