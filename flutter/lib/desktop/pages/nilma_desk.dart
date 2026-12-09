// NilmaDesk: as telas da Nilma Contabilidade em cima do RustDesk (que fica só como o motor).
// - o do cliente (bind.isIncomingOnly()): uma janela pequena com o ID e a senha para passar ao escritório;
// - o do escritório (bind.isOutgoingOnly()): a faixa da Nilma em cima e a tela de entrar no computador do cliente.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class NilmaCores {
  static const vermelho = Color(0xFFC0272D);
  static const vermelhoEscuro = Color(0xFF8E1F24);
  static const cinza = Color(0xFF6D6E71);
}

/// A faixa vermelha com o "N", "Nilma Contabilidade" e o que é este programa.
class NilmaFaixa extends StatelessWidget {
  final String subtitulo;
  final Widget? direita;
  final bool compacta;
  const NilmaFaixa(
      {Key? key, required this.subtitulo, this.direita, this.compacta = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final icone = compacta ? 34.0 : 40.0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
          horizontal: compacta ? 16 : 20, vertical: compacta ? 12 : 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [NilmaCores.vermelhoEscuro, NilmaCores.vermelho],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: icone,
            height: icone,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))
              ],
            ),
            child: Image.asset('assets/icon.png', width: icone, height: icone),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Nilma Contabilidade',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.85), fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (direita != null) direita!,
        ],
      ),
    );
  }
}

/// A situação da conexão com o servidor do escritório (a mesma conta do OnlineStatusWidget do RustDesk).
class NilmaSituacao extends StatefulWidget {
  final VoidCallback? aoMudar;
  const NilmaSituacao({Key? key, this.aoMudar}) : super(key: key);

  @override
  State<NilmaSituacao> createState() => _NilmaSituacaoState();
}

class _NilmaSituacaoState extends State<NilmaSituacao> {
  final _parado = Get.find<RxBool>(tag: 'stop-service');
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = periodic_immediate(const Duration(seconds: 1), () async {
      final status = jsonDecode(await bind.mainGetConnectStatus())
          as Map<String, dynamic>;
      final n = status['status_num'] as int;
      stateGlobal.svcStatus.value = n == 0
          ? SvcStatus.connecting
          : (n == 1 ? SvcStatus.ready : SvcStatus.notReady);
      try {
        stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      widget.aoMudar?.call();
      final parado = _parado.value;
      final s = stateGlobal.svcStatus.value;
      final Color cor;
      final String texto;
      if (parado) {
        cor = Colors.orange;
        texto = 'O atendimento está desligado';
      } else if (s == SvcStatus.ready) {
        cor = const Color(0xFF2EAD5B);
        texto = 'Pronto para o atendimento';
      } else if (s == SvcStatus.connecting) {
        cor = Colors.amber;
        texto = 'Conectando ao escritório…';
      } else {
        cor = Colors.redAccent;
        texto = 'Sem conexão com o escritório';
      }
      return Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto,
                style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.color
                        ?.withOpacity(0.8))),
          ),
          if (parado)
            TextButton(
              onPressed: () => start_service(true),
              child: const Text('Ligar'),
            ),
        ],
      );
    });
  }
}

/// Um dado para o cliente passar ao escritório (o ID ou a senha), com o botão de copiar.
class _NilmaDado extends StatelessWidget {
  final String rotulo;
  final TextEditingController valor;
  final double tamanho;
  final List<Widget> botoes;
  const _NilmaDado(
      {required this.rotulo,
      required this.valor,
      required this.tamanho,
      this.botoes = const []});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: escuro ? const Color(0xFF2A2B2F) : const Color(0xFFF6F6F7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: escuro ? const Color(0xFF3A3B40) : const Color(0xFFE4E4E7)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(rotulo,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: NilmaCores.vermelho)),
                const SizedBox(height: 2),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: valor,
                  builder: (context, v, _) => SelectableText(
                    v.text.isEmpty ? '…' : v.text,
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: tamanho,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0),
                  ),
                ),
              ],
            ),
          ),
          ...botoes,
          IconButton(
            tooltip: 'Copiar',
            splashRadius: 18,
            icon: const Icon(Icons.copy_rounded, size: 19),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: valor.text));
              showToast('Copiado');
            },
          ),
        ],
      ),
    );
  }
}

/// O conteúdo da janela do cliente (vai dentro da coluna que dá o tamanho da janela).
List<Widget> nilmaTelaDoCliente(BuildContext context,
    {required Widget cartoesDeAjuda, VoidCallback? aoMudar}) {
  return [
    const NilmaFaixa(subtitulo: 'Suporte remoto', compacta: true),
    buildPresetPasswordWarning(),
    Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(builder: (context, model, _) {
          final senhaDeUmaVez = model.approveMode != 'click' &&
              model.verificationMethod != kUsePermanentPassword;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Para o atendimento, passe estes dados para a Nilma:',
                style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.color
                        ?.withOpacity(0.75)),
              ),
              const SizedBox(height: 12),
              _NilmaDado(rotulo: 'SEU ID', valor: model.serverId, tamanho: 24),
              const SizedBox(height: 10),
              _NilmaDado(
                rotulo: 'SENHA',
                valor: model.serverPasswd,
                tamanho: 20,
                botoes: [
                  if (senhaDeUmaVez)
                    IconButton(
                      tooltip: 'Gerar outra senha',
                      splashRadius: 18,
                      icon: const Icon(Icons.refresh_rounded, size: 21),
                      onPressed: () => bind.mainUpdateTemporaryPassword(),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              NilmaSituacao(aoMudar: aoMudar),
            ],
          );
        }),
      ),
    ),
    cartoesDeAjuda,
    Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Center(child: loadPowered(context)),
    ),
  ];
}
