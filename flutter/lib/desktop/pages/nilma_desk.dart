// nadesk: as telas da Nilma Contabilidade em cima do RustDesk (que fica só como o motor).
// Visual "faixa vermelha" (09/12/2026, escolhido pelo dono): a faixa vermelha com as diagonais da logo em cima,
// cartões brancos que sobem nela, fundo cinza claro.
// - o do cliente (bind.isIncomingOnly()): o ID e a senha para passar ao escritório;
// - o do escritório (bind.isOutgoingOnly()): o login do nads e, depois, a tela de conectar.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_hbb/common.dart' hide Dialog;
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/peer_tab_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';

class NilmaCores {
  static const vermelho = Color(0xFFC0272D);
  static const vermelhoBotao = Color(0xFFB4232A);
  static const vermelhoBotaoClaro = Color(0xFFD23238);
  static const vermelhoClaro = Color(0xFFFBEAEA);
  static const vinho = Color(0xFF7E1A1F);
  static const texto = Color(0xFF18181A);
  static const sec = Color(0x8F000000); // 56%
  static const ter = Color(0x61000000); // 38%
  static const linha = Color(0x12000000); // 7%
  static const fundo = Color(0xFFF3F2F1);
  static const verde = Color(0xFF1FA85A);
  static const verdeEscuro = Color(0xFF127B3E);
}

const _estiloNota = TextStyle(fontSize: 12.5, color: NilmaCores.sec, height: 1.4);

// ---------------------------------------------------------------------------------------------------------------
// peças

/// As três faixas em diagonal da logo (o corte do "N"), no canto direito da faixa vermelha.
class _Diagonais extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    void faixa(double distDaDireita, double largura, Color topo, Color base) {
      // a faixa inclinada a 45°: embaixo à esquerda, em cima à direita
      final x0 = size.width - distDaDireita - h / 2;
      final p = Path()
        ..moveTo(x0, h)
        ..lineTo(x0 + largura, h)
        ..lineTo(x0 + largura + h, 0)
        ..lineTo(x0 + h, 0)
        ..close();
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topo, base],
        ).createShader(Rect.fromLTWH(0, 0, size.width, h));
      canvas.drawPath(p, paint);
    }

    faixa(size.width * 0.13 + 78, 78, const Color(0x26FFFFFF),
        const Color(0x00FFFFFF));
    faixa(size.width * 0.04 + 30, 30, const Color(0x99D6DADE),
        const Color(0x0DD6DADE));
    faixa(size.width * -0.03 + 10, 10, const Color(0x2EFFFFFF),
        const Color(0x2EFFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A faixa vermelha (o fundo de cima das telas).
class NilmaFaixa extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const NilmaFaixa(
      {Key? key,
      required this.child,
      this.padding = const EdgeInsets.fromLTRB(22, 18, 22, 0)})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7E1A1F), Color(0xFFB5242A), Color(0xFFC82D33)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: CustomPaint(
          painter: _Diagonais(),
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.7, -1.0),
                radius: 1.1,
                colors: [Color(0x99DE3A40), Color(0x00DE3A40)],
              ),
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// O "N" da Nilma num círculo branco.
Widget nilmaIcone(double tamanho) => Container(
      width: tamanho,
      height: tamanho,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x59FFFFFF), spreadRadius: 2),
          BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Image.asset('assets/icon.png', width: tamanho, height: tamanho),
    );

/// "N  Nilma Contabilidade" em branco (o alto da faixa).
Widget nilmaMarca() => Row(mainAxisSize: MainAxisSize.min, children: [
      nilmaIcone(30),
      const SizedBox(width: 10),
      const Text('Nilma Contabilidade',
          style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2)),
    ]);

/// O cartão branco.
class NilmaCartaoBranco extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const NilmaCartaoBranco(
      {Key? key, required this.child, this.padding = EdgeInsets.zero})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x121E0A0A), blurRadius: 22, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }
}

/// O botão vermelho (com a luz em cima).
class NilmaBotao extends StatelessWidget {
  final String texto;
  final VoidCallback? aoClicar;
  final bool ocupado;
  final bool largo;
  final double altura;
  const NilmaBotao(this.texto,
      {Key? key,
      this.aoClicar,
      this.ocupado = false,
      this.largo = false,
      this.altura = 44})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(12);
    final botao = Container(
      height: altura,
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(color: Color(0x52C0272D), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NilmaCores.vermelhoBotaoClaro, NilmaCores.vermelhoBotao],
            ),
          ),
          child: InkWell(
            borderRadius: r,
            onTap: ocupado ? null : aoClicar,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Center(
                widthFactor: 1,
                child: ocupado
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(texto,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ),
    );
    return largo ? SizedBox(width: double.infinity, child: botao) : botao;
  }
}

/// O botãozinho branco quadrado com o ícone vermelho (copiar, nova senha).
class _BotaoIcone extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback aoClicar;
  const _BotaoIcone(
      {required this.icone, required this.dica, required this.aoClicar});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: dica,
      child: Material(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: aoClicar,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1)),
              ],
            ),
            child: Icon(icone, size: 15, color: NilmaCores.vermelho),
          ),
        ),
      ),
    );
  }
}

/// A moldura dos campos de texto: cinza claro, borda que fica vermelha quando em uso.
InputDecoration nilmaCampo({String? dica, IconData? icone}) {
  OutlineInputBorder borda(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: const Color(0xFFFAFAFA),
    hintText: dica,
    hintStyle: const TextStyle(color: NilmaCores.ter),
    prefixIcon:
        icone == null ? null : Icon(icone, size: 18, color: NilmaCores.ter),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: borda(const Color(0x24000000)),
    enabledBorder: borda(const Color(0x24000000)),
    focusedBorder: borda(NilmaCores.vermelho),
  );
}

/// A bolinha verde que pulsa.
class _Pulso extends StatefulWidget {
  final Color cor;
  const _Pulso({required this.cor});

  @override
  State<_Pulso> createState() => _PulsoState();
}

class _PulsoState extends State<_Pulso> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return Stack(alignment: Alignment.center, children: [
            Container(
              width: 10 + 12 * t,
              height: 10 + 12 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: widget.cor.withOpacity(0.45 * (1 - t)), width: 2),
              ),
            ),
            Container(
              width: 10,
              height: 10,
              decoration:
                  BoxDecoration(color: widget.cor, shape: BoxShape.circle),
            ),
          ]);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------
// a situação da conexão

/// Lê a situação da conexão com o servidor do escritório (a mesma conta do OnlineStatusWidget do RustDesk).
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
    // nadesk (cliente), uma vez: sem o papel de parede durante o atendimento (imagem mais leve e mais limpa)
    if (bind.mainGetLocalOption(key: 'nilmadesk-padroes-cliente-1') != 'Y') {
      mainSetBoolOption(kOptionAllowRemoveWallpaper, true);
      bind.mainSetLocalOption(key: 'nilmadesk-padroes-cliente-1', value: 'Y');
    }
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
      final String forte;
      final String resto;
      final String canto;
      if (parado) {
        cor = Colors.orange;
        forte = 'Desligado';
        resto = ' o atendimento';
        canto = '';
      } else if (s == SvcStatus.ready) {
        cor = NilmaCores.verde;
        forte = 'Pronto';
        resto = ' para o atendimento';
        canto = 'conectado';
      } else if (s == SvcStatus.connecting) {
        cor = Colors.amber.shade700;
        forte = 'Conectando';
        resto = ' ao escritório…';
        canto = '';
      } else {
        cor = Colors.redAccent;
        forte = 'Sem conexão';
        resto = ' com o escritório';
        canto = '';
      }
      return Row(children: [
        _Pulso(cor: cor),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: forte,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cor == NilmaCores.verde
                          ? NilmaCores.verdeEscuro
                          : cor)),
              TextSpan(text: resto),
            ]),
            style: const TextStyle(fontSize: 13.5, color: NilmaCores.texto),
          ),
        ),
        if (parado)
          TextButton(
              onPressed: () => start_service(true), child: const Text('Ligar'))
        else if (canto.isNotEmpty)
          Text(canto,
              style: const TextStyle(fontSize: 12, color: NilmaCores.ter)),
      ]);
    });
  }
}

// ---------------------------------------------------------------------------------------------------------------
// o cliente

/// Um dado para o cliente passar ao escritório (o ID ou a senha): um quadro cinza claro com o número grande.
class _NilmaDado extends StatelessWidget {
  final String rotulo;
  final TextEditingController valor;
  final bool senha;
  final List<Widget> botoes;
  const _NilmaDado(
      {required this.rotulo,
      required this.valor,
      this.senha = false,
      this.botoes = const []});

  @override
  Widget build(BuildContext context) {
    final estilo = senha
        ? const TextStyle(
            fontFamily: 'Consolas',
            fontSize: 28,
            letterSpacing: 5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111111))
        : const TextStyle(
            fontSize: 34,
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111111));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F5F5),
        border: Border.all(color: const Color(0x0D000000)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(rotulo,
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: NilmaCores.ter)),
            ),
            for (final b in botoes) ...[b, const SizedBox(width: 6)],
            _BotaoIcone(
              icone: Icons.copy_rounded,
              dica: 'Copiar',
              aoClicar: () {
                Clipboard.setData(ClipboardData(text: valor.text));
                showToast('Copiado');
              },
            ),
          ]),
          const SizedBox(height: 2),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: valor,
            builder: (context, v, _) => SelectableText(
              v.text.isEmpty ? '…' : v.text,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: estilo,
            ),
          ),
        ],
      ),
    );
  }
}

/// O conteúdo da janela do cliente (vai dentro da coluna que dá o tamanho da janela).
List<Widget> nilmaTelaDoCliente(BuildContext context,
    {required Widget cartoesDeAjuda, VoidCallback? aoMudar}) {
  const alturaFaixa = 172.0; // o cartão sobe na faixa sem cobrir o texto
  const sobe = 50.0;
  return [
    Stack(children: [
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: alturaFaixa,
        child: NilmaFaixa(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MarcaConst(),
              SizedBox(height: 14),
              Text('Suporte remoto',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3)),
              SizedBox(height: 2),
              Text('Passe estes dados para a Nilma.',
                  style: TextStyle(color: Color(0xE0FFFFFF), fontSize: 13.5)),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, alturaFaixa - sobe, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildPresetPasswordWarning(),
            ChangeNotifierProvider.value(
              value: gFFI.serverModel,
              child: Consumer<ServerModel>(builder: (context, model, _) {
                final senhaDeUmaVez = model.approveMode != 'click' &&
                    model.verificationMethod != kUsePermanentPassword;
                return NilmaCartaoBranco(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NilmaDado(rotulo: 'SEU ID', valor: model.serverId),
                      const SizedBox(height: 10),
                      _NilmaDado(
                        rotulo: 'SENHA',
                        valor: model.serverPasswd,
                        senha: true,
                        botoes: [
                          if (senhaDeUmaVez)
                            _BotaoIcone(
                                icone: Icons.refresh_rounded,
                                dica: 'Gerar outra senha',
                                aoClicar: () =>
                                    bind.mainUpdateTemporaryPassword()),
                        ],
                      ),
                      const SizedBox(height: 8),
                      NilmaSenhaFixa(aoMudar: aoMudar),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            NilmaCartaoBranco(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: NilmaSituacao(aoMudar: aoMudar),
            ),
            cartoesDeAjuda,
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              child: Center(child: loadPowered(context)),
            ),
          ],
        ),
      ),
    ]),
  ];
}

class _MarcaConst extends StatelessWidget {
  const _MarcaConst();
  @override
  Widget build(BuildContext context) => nilmaMarca();
}

/// O aviso do RustDesk (instalar, versão antiga, erro): um cartão branco com o escudo, o texto e o botão.
Widget nilmaCartao(
    {String titulo = '',
    String texto = '',
    String botao = '',
    VoidCallback? aoClicar}) {
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: NilmaCartaoBranco(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: NilmaCores.vermelhoClaro,
              borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.verified_user_outlined,
              size: 21, color: NilmaCores.vermelho),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (titulo.isNotEmpty)
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: NilmaCores.texto)),
              if (texto.isNotEmpty) Text(texto, style: _estiloNota),
            ],
          ),
        ),
        if (botao.isNotEmpty) ...[
          const SizedBox(width: 10),
          NilmaBotao(botao, aoClicar: aoClicar, altura: 40),
        ],
      ]),
    ),
  );
}

// ---------------------------------------------------------------------------------------------------------------
// o login do nads (o mesmo do nads e do Entregas: Firebase Auth do projeto entregas-2e5e2, pela API REST).
// Entra só quem tem cadastro na equipe (usuarios/{uid}) ativo e com papel, como o nads faz.

class NilmaErro implements Exception {
  final String mensagem;
  NilmaErro(this.mensagem);
  @override
  String toString() => mensagem;
}

class _Resposta {
  final int status;
  final String corpo;
  _Resposta(this.status, this.corpo);
}

/// Uma requisição à internet: primeiro pelo motor do RustDesk (Rust, a mesma que ele usa com proxy), e, se falhar,
/// pelo http do Flutter. Erro de rede vira NilmaErro com o motivo, para aparecer na tela.
Future<_Resposta> _requisicao(String url, String metodo,
    Map<String, String> cabecalhos, String corpo) async {
  String motivo = '';
  try {
    await bind.mainHttpRequest(
        url: url,
        method: metodo,
        body: corpo.isEmpty ? null : corpo,
        header: jsonEncode(cabecalhos));
    final ate = DateTime.now().add(const Duration(seconds: 40));
    String? res = ' ';
    while (res == ' ') {
      res = await bind.mainGetHttpStatus(url: url);
      if (res == ' ') {
        if (DateTime.now().isAfter(ate)) throw 'demorou demais';
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
    if (res == null) throw 'o motor não respondeu';
    Map<String, dynamic>? j;
    try {
      j = jsonDecode(res) as Map<String, dynamic>;
    } catch (_) {
      j = null; // o motor devolve o erro em texto puro
    }
    final st = j?['status_code'];
    if (st is int && st > 0) {
      return _Resposta(st, (j?['body'] ?? '').toString());
    }
    motivo = j == null ? res : (j['error'] ?? 'resposta sem código').toString();
  } catch (e) {
    motivo = e.toString();
  }
  try {
    final u = Uri.parse(url);
    final r = metodo == 'get'
        ? await http.get(u, headers: cabecalhos).timeout(const Duration(seconds: 20))
        : await http
            .post(u, headers: cabecalhos, body: corpo)
            .timeout(const Duration(seconds: 20));
    return _Resposta(r.statusCode, utf8.decode(r.bodyBytes));
  } catch (e) {
    // o detalhe técnico fica só no registro do programa (o endereço vem com a chave do projeto)
    debugPrint('nadesk: sem conexão: $motivo / $e');
    throw NilmaErro('Sem internet no momento. Confira a conexão e tente de novo.');
  }
}

class NilmaUsuario {
  final String nome;
  /// a foto de perfil do nads (usuarios.fotoPerfil): data: (svg, png, jpg, webp) ou https
  final String foto;
  NilmaUsuario(this.nome, [this.foto = '']);

  late final String? fotoSvg = () {
    try {
      if (!foto.startsWith('data:')) return null;
      final d = UriData.parse(foto);
      return d.mimeType.contains('svg') ? d.contentAsString() : null;
    } catch (_) {
      return null;
    }
  }();

  late final Uint8List? fotoBytes = () {
    try {
      if (!foto.startsWith('data:')) return null;
      final d = UriData.parse(foto);
      return d.mimeType.contains('svg') ? null : d.contentAsBytes();
    } catch (_) {
      return null;
    }
  }();

  String get primeiroNome {
    final p = nome.trim().split(RegExp(r'[\s.@]+')).where((x) => x.isNotEmpty);
    if (p.isEmpty) return '';
    final n = p.first;
    return n[0].toUpperCase() + n.substring(1).toLowerCase();
  }

  String get iniciais {
    final p = nome
        .trim()
        .split(RegExp(r'[\s.@]+'))
        .where((x) => x.isNotEmpty)
        .toList();
    if (p.isEmpty) return '?';
    final a = p.first[0];
    final b = p.length > 1 ? p[1][0] : '';
    return (a + b).toUpperCase();
  }
}

class NilmaSessao {
  static const _chave = 'nilmadesk-sessao';
  // a chave pública do app web do Firebase (a mesma do nads; não é segredo)
  static const _apiKey = 'AIzaSyD6xg7XhX8dKTKmaYup4hRX5k9XFHEkb98';
  static const _projeto = 'entregas-2e5e2';
  static final usuario = Rxn<NilmaUsuario>();
  static final carregando = true.obs;
  static bool _iniciada = false;

  /// O que foi digitado no Nome: com "@" é um e-mail; senão vira o e-mail do nome (como o nads: emailDoLogin).
  static String emailDoLogin(String digitado) {
    final t = digitado.trim();
    if (t.contains('@')) return t;
    const de = 'áàâãäåéèêëíìîïóòôõöúùûüçñýÿ';
    const para = 'aaaaaaeeeeiiiiooooouuuucnyy';
    final b = StringBuffer();
    for (final ch in t.toLowerCase().split('')) {
      final i = de.indexOf(ch);
      b.write(i >= 0 ? para[i] : ch);
    }
    final slug = b
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    return '$slug@nilma.local';
  }

  static Future<NilmaUsuario> _lerEquipe(String uid, String idToken) async {
    final r = await _requisicao(
        'https://firestore.googleapis.com/v1/projects/$_projeto/databases/(default)/documents/usuarios/$uid',
        'get',
        {'Authorization': 'Bearer $idToken'},
        '');
    if (r.status == 404) throw NilmaErro('Esta conta não é da equipe.');
    if (r.status != 200) {
      throw NilmaErro('Não consegui ler o seu cadastro (${r.status}).');
    }
    final corpo = jsonDecode(r.corpo) as Map<String, dynamic>;
    final f = (corpo['fields'] as Map<String, dynamic>?) ?? {};
    String texto(String k) =>
        ((f[k] as Map<String, dynamic>?)?['stringValue'] as String?) ?? '';
    final ativo =
        ((f['ativo'] as Map<String, dynamic>?)?['booleanValue'] as bool?) ??
            true;
    final lista = ((f['roles'] as Map<String, dynamic>?)?['arrayValue']
            as Map<String, dynamic>?)?['values'] as List<dynamic>? ??
        const [];
    if (!ativo) throw NilmaErro('Esta conta está desativada.');
    if (lista.isEmpty && texto('role').isEmpty) {
      throw NilmaErro('Esta conta não é da equipe.');
    }
    final nome = texto('nome').isNotEmpty ? texto('nome') : texto('email');
    return NilmaUsuario(nome, texto('fotoPerfil'));
  }

  static Future<void> _salvar(String refresh, String nome) =>
      bind.mainSetLocalOption(
          key: _chave, value: jsonEncode({'r': refresh, 'n': nome}));

  static Future<void> _limpar() =>
      bind.mainSetLocalOption(key: _chave, value: '');

  /// Ao abrir: confere a sessão guardada (troca o token e relê o cadastro). Sem internet, fica com a guardada.
  static Future<void> iniciar() async {
    if (_iniciada) return;
    _iniciada = true;
    try {
      final salvo = bind.mainGetLocalOption(key: _chave);
      if (salvo.isEmpty) return;
      final m = jsonDecode(salvo) as Map<String, dynamic>;
      final refresh = (m['r'] as String?) ?? '';
      final nome = (m['n'] as String?) ?? '';
      if (refresh.isEmpty) return;
      _Resposta r;
      try {
        r = await _requisicao(
            'https://securetoken.googleapis.com/v1/token?key=$_apiKey',
            'post',
            {'Content-Type': 'application/x-www-form-urlencoded'},
            'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refresh)}');
      } catch (_) {
        usuario.value = NilmaUsuario(nome);
        return;
      }
      if (r.status != 200) {
        await _limpar();
        return;
      }
      final j = jsonDecode(r.corpo) as Map<String, dynamic>;
      try {
        final u = await _lerEquipe(
            j['user_id'] as String, j['id_token'] as String);
        await _salvar(j['refresh_token'] as String, u.nome);
        usuario.value = u;
      } on NilmaErro {
        await _limpar();
      } catch (_) {
        usuario.value = NilmaUsuario(nome);
      }
    } catch (_) {
      // sessão guardada estragada: pede o login de novo
    } finally {
      carregando.value = false;
    }
  }

  static Future<void> entrar(String login, String senha) async {
    if (login.trim().isEmpty || senha.isEmpty) {
      throw NilmaErro('Preencha o nome e a senha.');
    }
    final r = await _requisicao(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$_apiKey',
        'post',
        {'Content-Type': 'application/json'},
        jsonEncode({
          'email': emailDoLogin(login),
          'password': senha,
          'returnSecureToken': true
        }));
    Map<String, dynamic> j;
    try {
      j = jsonDecode(r.corpo) as Map<String, dynamic>;
    } catch (_) {
      throw NilmaErro('Resposta estranha do servidor do nads (${r.status}).');
    }
    if (r.status != 200) {
      final cod =
          ((j['error'] as Map<String, dynamic>?)?['message'] as String?) ?? '';
      if (cod.startsWith('TOO_MANY_ATTEMPTS')) {
        throw NilmaErro(
            'Muitas tentativas seguidas. Espere um pouco e tente de novo.');
      }
      if (cod == 'USER_DISABLED') throw NilmaErro('Esta conta está desativada.');
      throw NilmaErro('Nome ou senha inválidos.');
    }
    final u =
        await _lerEquipe(j['localId'] as String, j['idToken'] as String);
    await _salvar(j['refreshToken'] as String, u.nome);
    usuario.value = u;
  }

  static Future<void> sair() async {
    await _limpar();
    usuario.value = null;
  }
}

/// A tela de entrar com o login do nads: a faixa vermelha à esquerda e o formulário à direita.
class NilmaLogin extends StatefulWidget {
  const NilmaLogin({Key? key}) : super(key: key);

  @override
  State<NilmaLogin> createState() => _NilmaLoginState();
}

class _NilmaLoginState extends State<NilmaLogin> {
  final _nome = TextEditingController();
  final _senha = TextEditingController();
  final _focoSenha = FocusNode();
  String _erro = '';
  bool _ocupado = false;

  @override
  void dispose() {
    _nome.dispose();
    _senha.dispose();
    _focoSenha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = '';
    });
    try {
      await NilmaSessao.entrar(_nome.text, _senha.text);
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const rotulo = TextStyle(
        fontSize: 12.5, fontWeight: FontWeight.w600, color: NilmaCores.texto);
    const estiloCampo = TextStyle(fontSize: 15, color: NilmaCores.texto);
    final lado = NilmaFaixa(
      padding: const EdgeInsets.fromLTRB(40, 34, 40, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          nilmaMarca(),
          const Spacer(),
          const Text('nadesk Escritório',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5)),
          const SizedBox(height: 8),
          const SizedBox(
            width: 320,
            child: Text(
                'Entre no computador do cliente e resolva na hora, sem sair do escritório.',
                style: TextStyle(
                    color: Color(0xE0FFFFFF), fontSize: 14, height: 1.5)),
          ),
          const Spacer(),
          const SizedBox(height: 30),
        ],
      ),
    );
    final formulario = Container(
      color: NilmaCores.fundo,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Entrar',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: NilmaCores.texto)),
              const SizedBox(height: 4),
              const Text('Use o mesmo nome e senha do nads.',
                  style: _estiloNota),
              const SizedBox(height: 16),
              const Text('Nome', style: rotulo),
              const SizedBox(height: 6),
              TextField(
                controller: _nome,
                autofocus: true,
                style: estiloCampo,
                cursorColor: NilmaCores.vermelho,
                decoration: nilmaCampo(icone: Icons.person_outline_rounded),
                onSubmitted: (_) => _focoSenha.requestFocus(),
              ),
              const SizedBox(height: 14),
              const Text('Senha', style: rotulo),
              const SizedBox(height: 6),
              TextField(
                controller: _senha,
                focusNode: _focoSenha,
                obscureText: true,
                style: estiloCampo,
                cursorColor: NilmaCores.vermelho,
                decoration: nilmaCampo(icone: Icons.lock_outline_rounded),
                onSubmitted: (_) => _entrar(),
              ),
              if (_erro.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_erro,
                    style: const TextStyle(
                        fontSize: 13, color: NilmaCores.vermelho)),
              ],
              const SizedBox(height: 22),
              NilmaBotao('Entrar',
                  aoClicar: _entrar, ocupado: _ocupado, largo: true),
              const SizedBox(height: 14),
              const Text('Só a equipe da Nilma tem acesso.',
                  textAlign: TextAlign.center, style: _estiloNota),
            ],
          ),
        ),
      ),
    );
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 640) return formulario;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Expanded(child: lado), Expanded(child: formulario)],
      );
    });
  }
}

// ---------------------------------------------------------------------------------------------------------------
// o escritório

/// O nadesk Escritório: o login do nads e, depois, a faixa com o cumprimento e a tela de conectar embaixo.
class NilmaEscritorio extends StatefulWidget {
  final Widget conectar;
  final Widget cartoes;
  final VoidCallback configuracoes;
  const NilmaEscritorio(
      {Key? key,
      required this.conectar,
      required this.cartoes,
      required this.configuracoes})
      : super(key: key);

  @override
  State<NilmaEscritorio> createState() => _NilmaEscritorioState();
}

class _NilmaEscritorioState extends State<NilmaEscritorio> {
  @override
  void initState() {
    super.initState();
    NilmaSessao.iniciar();
    _padroesDaImagem();
  }

  /// Uma vez por computador: a tela do cliente ajustada à janela e na melhor qualidade (o RustDesk vem com
  /// "escala original" e "balanceado", que deixavam a imagem pequena e com poucos quadros). Depois, vale o que
  /// a pessoa escolher nos Ajustes.
  Future<void> _padroesDaImagem() async {
    // 11/12: o vídeo aberto direto na placa (D3D), sem passar cada quadro pela memória: numa tela 2880x1800 a placa dava
    // só uns 38 quadros e o programa pedia 30. Marca própria, para não desfazer as outras escolhas de quem já usa.
    const marcaPlaca = 'nilmadesk-video-na-placa';
    if (bind.mainGetLocalOption(key: marcaPlaca) != 'Y') {
      await bind.mainSetLocalOption(key: kOptionD3DRender, value: 'Y');
      await bind.mainSetLocalOption(key: marcaPlaca, value: 'Y');
    }
    // 10/12: "Melhor" e "Balanceado" ficam presos a 30 quadros; o "Personalizado" (com o servidor próprio) vai a 60
    // quadros e passa da qualidade do "Melhor". A taxa adaptável do RustDesk (ligada) baixa sozinha se a internet apertar.
    // 10/12 (2): o texto borrava em "cor 4:2:0"; a cor verdadeira (4:4:4) só vale com VP9 ou AV1, então o padrão é o
    // VP9 com 4:4:4 (letras e planilhas nítidas)
    // 10/12 (3), "quero só melhoria na qualidade e fps": o VP9 com 4:4:4 é feito pelo processador do cliente e derruba os
    // quadros; o automático usa a placa de vídeo e, com a taxa em 250%, dá nitidez e fluidez juntas
    const marca = 'nilmadesk-padroes-imagem-4';
    if (bind.mainGetLocalOption(key: marca) == 'Y') return;
    await bind.mainSetUserDefaultOption(
        key: kOptionViewStyle, value: kRemoteViewStyleAdaptive);
    await bind.mainSetUserDefaultOption(
        key: kOptionImageQuality, value: kRemoteImageQualityCustom);
    await bind.mainSetUserDefaultOption(
        key: 'custom_image_quality', value: '250');
    await bind.mainSetUserDefaultOption(key: 'custom-fps', value: '60');
    await bind.mainSetUserDefaultOption(key: kOptionCodecPreference, value: 'auto');
    await bind.mainSetUserDefaultOption(key: kOptionI444, value: 'N');
    await bind.mainSetLocalOption(key: marca, value: 'Y');
  }

  String _cumprimento() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Bom dia';
    if (h < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  Widget _conta(NilmaUsuario u) {
    return PopupMenuButton<String>(
      tooltip: 'Conta',
      offset: const Offset(0, 40),
      onSelected: (v) {
        if (v == 'sair') NilmaSessao.sair();
        if (v == 'ajustes') nilmaAbrirAjustes();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'ajustes', child: Text('Ajustes')),
        PopupMenuItem(value: 'sair', child: Text('Sair')),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(3, 3, 10, 3),
        decoration: BoxDecoration(
          color: const Color(0x24FFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x38FFFFFF)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          NilmaAvatar(usuario: u, tamanho: 28),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(u.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down_rounded,
              size: 16, color: Colors.white),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (NilmaSessao.carregando.value) {
        return Container(
          color: NilmaCores.fundo,
          alignment: Alignment.center,
          child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: NilmaCores.vermelho)),
        );
      }
      final u = NilmaSessao.usuario.value;
      if (u == null) return const NilmaLogin();
      if (nilmaAjustesAberto.value) return NilmaAjustes(usuario: u);
      const alturaFaixa = 180.0; // o cartão sobe na faixa sem cobrir o texto
      const sobe = 46.0;
      final nome = u.primeiroNome;
      return Container(
        color: NilmaCores.fundo,
        child: Stack(children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: alturaFaixa,
            child: NilmaFaixa(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [nilmaMarca(), const Spacer(), _conta(u)]),
                  const SizedBox(height: 14),
                  Text(nome.isEmpty ? _cumprimento() : '${_cumprimento()}, $nome',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4)),
                  const SizedBox(height: 2),
                  const Text('Em qual cliente você vai entrar hoje?',
                      style:
                          TextStyle(color: Color(0xE0FFFFFF), fontSize: 13.5)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, alturaFaixa - sobe, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: widget.conectar),
                widget.cartoes,
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(child: loadPowered(context)),
                ),
              ],
            ),
          ),
        ]),
      );
    });
  }
}

/// A tela de conectar do escritório (montada dentro da ConnectionPage, que tem o campo do ID):
/// o cartão de entrar e os atalhos lado a lado, e a lista dos atendimentos embaixo.
Widget nilmaLayoutConectar(
    {required Widget campo,
    required Widget lista,
    required VoidCallback aoEscolherArquivos,
    required VoidCallback configuracoes}) {
  final entrar = NilmaCartaoBranco(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Entrar no computador do cliente',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: NilmaCores.texto)),
        const SizedBox(height: 3),
        const Text('Peça o ID e a senha que aparecem no nadesk do cliente.',
            style: _estiloNota),
        const SizedBox(height: 14),
        campo,
      ],
    ),
  );
  final atalhos = ChangeNotifierProvider.value(
    value: gFFI.peerTabModel,
    child: Consumer<PeerTabModel>(builder: (context, m, _) {
      Widget item(Color a, Color b, IconData icone, String titulo, String sub,
              VoidCallback aoClicar) =>
          InkWell(
            onTap: aoClicar,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 16, 8),
              child: Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [a, b]),
                  ),
                  child: Icon(icone, size: 19, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: NilmaCores.texto)),
                      Text(sub,
                          style: const TextStyle(
                              fontSize: 12.5, color: NilmaCores.sec)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 18, color: NilmaCores.ter),
              ]),
            ),
          );
      return NilmaCartaoBranco(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 4),
              child: Text('Atalhos',
                  style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: NilmaCores.texto)),
            ),
            item(const Color(0xFFF0B550), const Color(0xFFDB9628),
                Icons.star_rounded, 'Favoritos', 'Os clientes marcados',
                () => m.setCurrentTab(1)),
            item(const Color(0xFF45C4D4), const Color(0xFF2499AA),
                Icons.lan_outlined, 'Na rede', 'Computadores do escritório',
                () => m.setCurrentTab(2)),
            item(const Color(0xFFAC94F5), const Color(0xFF8466E6),
                Icons.insert_drive_file_outlined, 'Arquivos',
                'Enviar e receber do cliente', aoEscolherArquivos),
            item(const Color(0xFF9EA7B5), const Color(0xFF7B8594),
                Icons.tune_rounded, 'Ajustes', 'Tela, som e segurança',
                configuracoes),
          ],
        ),
      );
    }),
  );
  final recentes = ChangeNotifierProvider.value(
    value: gFFI.peerTabModel,
    child: Consumer<PeerTabModel>(builder: (context, m, _) {
      final titulo = m.currentTab == 1
          ? 'Favoritos'
          : m.currentTab == 2
              ? 'Na rede'
              : 'Atendimentos recentes';
      return NilmaCartaoBranco(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 4),
              child: Row(children: [
                Expanded(
                  child: Text(titulo,
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: NilmaCores.texto)),
                ),
                if (m.currentTab != 0)
                  TextButton(
                    onPressed: () => m.setCurrentTab(0),
                    style: TextButton.styleFrom(
                        foregroundColor: NilmaCores.vermelho),
                    child: const Text('Ver recentes'),
                  ),
              ]),
            ),
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: lista)),
          ],
        ),
      );
    }),
  );
  return LayoutBuilder(builder: (context, c) {
    final larga = c.maxWidth >= 680;
    final cima = larga
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 12, child: entrar),
              const SizedBox(width: 12),
              Expanded(flex: 10, child: atalhos),
            ],
          )
        : entrar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cima,
        const SizedBox(height: 12),
        Expanded(child: recentes),
      ],
    );
  });
}

/// A escolha de como conectar no escritório: Tela, Arquivos ou Terminal (um seletor só).
class NilmaModo extends StatelessWidget {
  final RxInt modo;
  const NilmaModo({Key? key, required this.modo}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget opcao(int i, IconData icone, String texto) => Expanded(
          child: Obx(() {
            final on = modo.value == i;
            return InkWell(
              onTap: () => modo.value = i,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                height: 32,
                decoration: BoxDecoration(
                  color: on ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: on
                      ? const [
                          BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))
                        ]
                      : null,
                ),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icone,
                          size: 15,
                          color: on ? NilmaCores.vermelho : NilmaCores.sec),
                      const SizedBox(width: 6),
                      Text(texto,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: on ? NilmaCores.vermelho : NilmaCores.sec)),
                    ]),
              ),
            );
          }),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EFEE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        opcao(0, Icons.desktop_windows_outlined, 'Tela'),
        opcao(1, Icons.insert_drive_file_outlined, 'Arquivos'),
        opcao(2, Icons.terminal_rounded, 'Terminal'),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------
// a foto e os ajustes do escritório

/// A foto de perfil do nads num círculo branco (ou as iniciais, se não tiver foto).
class NilmaAvatar extends StatelessWidget {
  final NilmaUsuario usuario;
  final double tamanho;
  const NilmaAvatar({Key? key, required this.usuario, this.tamanho = 28})
      : super(key: key);

  Widget _iniciais() => Center(
        child: Text(usuario.iniciais,
            style: TextStyle(
                color: NilmaCores.vermelho,
                fontSize: tamanho * 0.41,
                fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    Widget dentro;
    final svg = usuario.fotoSvg;
    final bytes = usuario.fotoBytes;
    if (svg != null) {
      dentro = SvgPicture.string(svg,
          width: tamanho, height: tamanho, fit: BoxFit.cover);
    } else if (bytes != null) {
      dentro = Image.memory(bytes,
          width: tamanho,
          height: tamanho,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _iniciais());
    } else if (usuario.foto.startsWith('http')) {
      dentro = Image.network(usuario.foto,
          width: tamanho,
          height: tamanho,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _iniciais());
    } else {
      dentro = _iniciais();
    }
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: ClipOval(child: dentro),
    );
  }
}

/// Os Ajustes do escritório (no lugar das configurações do RustDesk).
final nilmaAjustesAberto = false.obs;
void nilmaAbrirAjustes() => nilmaAjustesAberto.value = true;

class NilmaAjustes extends StatelessWidget {
  final NilmaUsuario usuario;
  const NilmaAjustes({Key? key, required this.usuario}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // as configurações do RustDesk (todas as opções), no visual da Nilma, debaixo da faixa vermelha
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 92,
          child: NilmaFaixa(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => nilmaAjustesAberto.value = false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                    decoration: BoxDecoration(
                      color: const Color(0x24FFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x38FFFFFF)),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.arrow_back_rounded,
                          size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Text('Voltar',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                const SizedBox(width: 14),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text('Ajustes',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4)),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    NilmaAvatar(usuario: usuario, tamanho: 28),
                    const SizedBox(width: 8),
                    Text(usuario.nome,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: DesktopSettingPage(initialTabkey: SettingsTabKey.general),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------
// o aviso no computador do cliente (a janela de aceitar do RustDesk, o "connection manager")

class NilmaConexao extends StatefulWidget {
  final Client client;
  const NilmaConexao({Key? key, required this.client}) : super(key: key);

  @override
  State<NilmaConexao> createState() => _NilmaConexaoState();
}

class _NilmaConexaoState extends State<NilmaConexao> {
  Timer? _relogio;
  int _segundos = 0;

  @override
  void initState() {
    super.initState();
    _relogio = Timer.periodic(const Duration(seconds: 1), (_) {
      final c = widget.client;
      if (c.authorized && !c.disconnected && mounted) {
        setState(() => _segundos++);
      }
    });
  }

  @override
  void dispose() {
    _relogio?.cancel();
    super.dispose();
  }

  String get _tempo {
    final m = _segundos ~/ 60;
    final s = _segundos % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _iniciais(String nome) {
    final p = nome
        .trim()
        .split(RegExp(r'[\s.@_-]+'))
        .where((x) => x.isNotEmpty)
        .toList();
    if (p.isEmpty) return '?';
    return (p.first[0] + (p.length > 1 ? p[1][0] : '')).toUpperCase();
  }

  Widget _permissao(bool ligada, IconData icone, String texto, String nome,
      ValueChanged<bool> guardar) {
    final podeMudar = bind.mainGetBuildinOption(
            key: kOptionEnablePermChangeInAcceptWindow) !=
        'N';
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: !podeMudar
            ? null
            : () {
                final novo = !ligada;
                bind.cmSwitchPermission(
                    connId: widget.client.id, name: nome, enabled: novo);
                setState(() => guardar(novo));
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ligada ? NilmaCores.vermelhoClaro : const Color(0xFFF1EFEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icone,
                  size: 19,
                  color: ligada ? NilmaCores.vermelho : NilmaCores.ter),
            ),
            const SizedBox(height: 5),
            Text(texto,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: NilmaCores.sec)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    final tipo = c.type_();
    final rotuloTipo = tipo == ClientType.file
        ? 'Arquivos'
        : tipo == ClientType.terminal
            ? 'Terminal'
            : tipo == ClientType.camera
                ? 'Câmera'
                : 'Tela';
    final pedindo = !c.authorized;
    final terminou = c.authorized && c.disconnected;
    final titulo = pedindo
        ? 'A Nilma quer acessar\neste computador'
        : terminou
            ? 'O atendimento\nterminou'
            : 'A Nilma está no\nseu computador';
    final mostraPermissoes = !terminou &&
        (tipo == ClientType.remote || tipo == ClientType.camera);
    const alturaFaixa = 152.0; // o cartão sobe na faixa sem cobrir o texto
    const sobe = 38.0;
    const linha = Divider(height: 1, color: NilmaCores.linha);

    final cartao = NilmaCartaoBranco(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                    color: NilmaCores.vermelho, shape: BoxShape.circle),
                child: Text(_iniciais(c.name),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name.isEmpty ? 'Escritório' : c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: NilmaCores.texto)),
                    Text('Escritório · ID ${c.peerId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5, color: NilmaCores.sec)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                    color: NilmaCores.vermelhoClaro,
                    borderRadius: BorderRadius.circular(999)),
                child: Text(rotuloTipo,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: NilmaCores.vermelho)),
              ),
            ]),
          ),
          if (!pedindo) ...[
            linha,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: terminou ? NilmaCores.ter : NilmaCores.verde,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(terminou ? 'Desconectada' : 'Conectada agora',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: terminou
                              ? NilmaCores.sec
                              : NilmaCores.verdeEscuro)),
                ),
                Text(_tempo,
                    style: const TextStyle(
                        fontSize: 12, color: NilmaCores.ter)),
              ]),
            ),
          ],
          if (mostraPermissoes) ...[
            linha,
            if (pedindo)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text('O QUE A NILMA PODE FAZER',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: NilmaCores.ter)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Row(children: [
                _permissao(c.keyboard, Icons.mouse_outlined, 'Mouse e\nteclado',
                    'keyboard', (v) => c.keyboard = v),
                _permissao(c.clipboard, Icons.content_paste_rounded,
                    'Copiar e\ncolar', 'clipboard', (v) => c.clipboard = v),
                _permissao(c.audio, Icons.volume_up_outlined, 'Som', 'audio',
                    (v) => c.audio = v),
                _permissao(c.file, Icons.insert_drive_file_outlined, 'Arquivos',
                    'file', (v) => c.file = v),
              ]),
            ),
          ],
        ],
      ),
    );

    Widget botaoContorno(String texto, VoidCallback aoClicar,
            {bool vermelho = false}) =>
        OutlinedButton(
          onPressed: aoClicar,
          style: OutlinedButton.styleFrom(
            foregroundColor: vermelho ? NilmaCores.vermelho : NilmaCores.texto,
            backgroundColor: Colors.white,
            minimumSize: const Size(0, 44),
            side: BorderSide(
                color: vermelho
                    ? const Color(0x59C0272D)
                    : const Color(0x24000000),
                width: 1.5),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: Text(texto),
        );

    final Widget botoes;
    if (pedindo) {
      botoes = Row(children: [
        Expanded(
            child: botaoContorno('Recusar',
                () => bind.cmCloseConnection(connId: c.id))),
        const SizedBox(width: 10),
        Expanded(
          child: NilmaBotao('Aceitar', largo: true, aoClicar: () {
            Provider.of<ServerModel>(context, listen: false)
                .sendLoginResponse(c, true);
          }),
        ),
      ]);
    } else if (terminou) {
      botoes = SizedBox(
        width: double.infinity,
        child: botaoContorno('Fechar', () async {
          await bind.cmRemoveDisconnectedConnection(connId: c.id);
          if (await bind.cmGetClientsLength() == 0) {
            windowManager.close();
          }
        }),
      );
    } else {
      botoes = SizedBox(
        width: double.infinity,
        child: botaoContorno(
            'Encerrar acesso', () => bind.cmCloseConnection(connId: c.id),
            vermelho: true),
      );
    }

    return Container(
      color: NilmaCores.fundo,
      child: Stack(children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: alturaFaixa,
          child: NilmaFaixa(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                nilmaMarca(),
                const SizedBox(height: 10),
                Text(titulo,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, alturaFaixa - sobe, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cartao,
              const Spacer(),
              botoes,
            ],
          ),
        ),
      ]),
    );
  }
}

/// Os termos de uso do nadesk, numa janela dentro do programa (sem abrir o navegador).
void nilmaMostrarTermos(BuildContext context) {
  const paragrafos = [
    'O nadesk é o programa de suporte remoto da Nilma Contabilidade.',
    '• Ninguém entra no seu computador sem que você aceite o pedido na tela ou informe a senha. Se você criar uma senha fixa, a Nilma pode entrar com ela mesmo sem você na frente do computador; você pode remover a senha fixa quando quiser. O acesso pode ser encerrado a qualquer momento.',
    '• A conexão passa pelo servidor da Nilma Contabilidade e é criptografada de ponta a ponta.',
    '• O nadesk não guarda o que aparece na sua tela. Gravações só acontecem quando o escritório liga essa opção, e ficam no computador do escritório.',
    '• Use o nadesk somente para os atendimentos da Nilma Contabilidade.',
    'O nadesk é um programa de código aberto, distribuído sob a licença GNU AGPL-3.0, sem garantia de qualquer tipo. O código-fonte está disponível em github.com/nilmaadvancedsystems/nilmadesk.',
  ];
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Termos de uso do nadesk',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: NilmaCores.texto)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in paragrafos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SelectableText(p,
                      style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: NilmaCores.texto)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        NilmaBotao('Entendi',
            altura: 40, aoClicar: () => Navigator.of(context).pop()),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------------------------------------------
// a senha fixa do cliente (o dono, 10/12: "quero que tenha como salvar senha"): com ela, o escritório pode guardar a
// senha e entrar sem o cliente na frente do computador. Só o cliente cria, e ele tira quando quiser.

class NilmaSenhaFixa extends StatefulWidget {
  final VoidCallback? aoMudar;
  const NilmaSenhaFixa({Key? key, this.aoMudar}) : super(key: key);

  @override
  State<NilmaSenhaFixa> createState() => _NilmaSenhaFixaState();
}

class _NilmaSenhaFixaState extends State<NilmaSenhaFixa> {
  bool _tem = false;
  bool _lido = false;

  @override
  void initState() {
    super.initState();
    _ler();
  }

  Future<void> _ler() async {
    final v = await bind.mainGetCommon(key: 'local-permanent-password-set');
    if (!mounted) return;
    setState(() {
      _tem = v == 'true';
      _lido = true;
    });
    widget.aoMudar?.call();
  }

  Future<void> _abrir() async {
    final mudou = await showDialog<bool>(
      context: context,
      builder: (_) => _JanelaDaSenhaFixa(jaTem: _tem),
    );
    if (mudou == true) _ler();
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(_tem ? Icons.lock_rounded : Icons.lock_open_rounded,
          size: 15, color: _tem ? NilmaCores.verde : NilmaCores.ter),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
            !_lido
                ? 'Senha fixa'
                : _tem
                    ? 'Senha fixa ligada'
                    : 'Sem senha fixa',
            style: const TextStyle(fontSize: 12.5, color: NilmaCores.sec)),
      ),
      InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _abrir,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(_tem ? 'Trocar ou tirar' : 'Criar senha fixa',
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: NilmaCores.vermelho)),
        ),
      ),
    ]);
  }
}

class _JanelaDaSenhaFixa extends StatefulWidget {
  final bool jaTem;
  const _JanelaDaSenhaFixa({required this.jaTem});

  @override
  State<_JanelaDaSenhaFixa> createState() => _JanelaDaSenhaFixaState();
}

class _JanelaDaSenhaFixaState extends State<_JanelaDaSenhaFixa> {
  final _senha = TextEditingController();
  final _repetida = TextEditingController();
  String _erro = '';
  bool _ocupado = false;

  @override
  void dispose() {
    _senha.dispose();
    _repetida.dispose();
    super.dispose();
  }

  Future<void> _gravar(String senha) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = '';
    });
    final ok = await bind.mainSetPermanentPasswordWithResult(password: senha);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _ocupado = false;
        _erro = 'Não consegui gravar a senha. Tente de novo.';
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _salvar() {
    final s = _senha.text.trim();
    if (s.length < 8 ||
        !RegExp(r'[0-9]').hasMatch(s) ||
        !RegExp(r'[A-Za-z]').hasMatch(s)) {
      setState(() => _erro = 'Use pelo menos 8 caracteres, com letras e números.');
      return;
    }
    if (s != _repetida.text.trim()) {
      setState(() => _erro = 'As duas senhas não são iguais.');
      return;
    }
    _gravar(s);
  }

  @override
  Widget build(BuildContext context) {
    const rotulo = TextStyle(
        fontSize: 12.5, fontWeight: FontWeight.w600, color: NilmaCores.texto);
    const estiloCampo = TextStyle(fontSize: 14.5, color: NilmaCores.texto);
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.jaTem ? 'Trocar a senha fixa' : 'Criar senha fixa',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: NilmaCores.texto)),
              const SizedBox(height: 6),
              const Text(
                  'Com a senha fixa, a Nilma pode entrar neste computador quando precisar, mesmo sem você na frente dele. Só crie se combinou isso com a Nilma.',
                  style: _estiloNota),
              const SizedBox(height: 14),
              const Text('Nova senha', style: rotulo),
              const SizedBox(height: 5),
              TextField(
                controller: _senha,
                obscureText: true,
                autofocus: true,
                style: estiloCampo,
                cursorColor: NilmaCores.vermelho,
                decoration: nilmaCampo(icone: Icons.lock_outline_rounded),
              ),
              const SizedBox(height: 10),
              const Text('Repita a senha', style: rotulo),
              const SizedBox(height: 5),
              TextField(
                controller: _repetida,
                obscureText: true,
                style: estiloCampo,
                cursorColor: NilmaCores.vermelho,
                decoration: nilmaCampo(icone: Icons.lock_outline_rounded),
                onSubmitted: (_) => _salvar(),
              ),
              if (_erro.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_erro,
                    style: const TextStyle(
                        fontSize: 12.5, color: NilmaCores.vermelho)),
              ],
              const SizedBox(height: 16),
              NilmaBotao('Salvar',
                  aoClicar: _salvar, ocupado: _ocupado, largo: true, altura: 42),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (widget.jaTem)
                  TextButton(
                    onPressed: _ocupado ? null : () => _gravar(''),
                    style: TextButton.styleFrom(
                        foregroundColor: NilmaCores.vermelho),
                    child: const Text('Tirar a senha fixa'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(foregroundColor: NilmaCores.sec),
                  child: const Text('Cancelar'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

