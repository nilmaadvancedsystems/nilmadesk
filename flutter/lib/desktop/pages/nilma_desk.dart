// NilmaDesk: as telas da Nilma Contabilidade em cima do RustDesk (que fica só como o motor). Visual sóbrio (09/12/2026):
// fundo branco, linhas finas, o vermelho da Nilma só no que importa.
// - o do cliente (bind.isIncomingOnly()): a logo, o ID e a senha para passar ao escritório;
// - o do escritório (bind.isOutgoingOnly()): o login do nads e, depois, o menu ao lado e a tela de conectar.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/peer_tab_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class NilmaCores {
  static const vermelho = Color(0xFFB3242A);
  static const vermelhoEscuro = Color(0xFF9C1F24);
  static const vermelhoClaro = Color(0xFFF6ECEC);
  static const texto = Color(0xFF1F1F1F);
  static const sec = Color(0xFF6B6B6B);
  static const ter = Color(0xFF9A9A9A);
  static const borda = Color(0xFFE3E3E1);
  static const borda2 = Color(0xFFD2D2CF);
  static const fundo = Color(0xFFF7F7F5);
  static const verde = Color(0xFF2E9E5B);
}

const _estiloSec = TextStyle(fontSize: 13, color: NilmaCores.sec);

/// O botão principal (vermelho, liso).
class NilmaBotao extends StatelessWidget {
  final String texto;
  final VoidCallback? aoClicar;
  final bool ocupado;
  final bool largo;
  const NilmaBotao(this.texto,
      {Key? key, this.aoClicar, this.ocupado = false, this.largo = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final b = ElevatedButton(
      onPressed: ocupado ? null : aoClicar,
      style: ElevatedButton.styleFrom(
        backgroundColor: NilmaCores.vermelho,
        foregroundColor: Colors.white,
        disabledBackgroundColor: NilmaCores.vermelho.withOpacity(0.6),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: NilmaCores.vermelhoEscuro)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: ocupado
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white))
          : Text(texto),
    );
    return largo ? SizedBox(width: double.infinity, child: b) : b;
  }
}

/// O botão de apoio (branco com borda cinza).
class NilmaBotao2 extends StatelessWidget {
  final String texto;
  final IconData? icone;
  final VoidCallback? aoClicar;
  const NilmaBotao2(this.texto, {Key? key, this.icone, this.aoClicar})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: aoClicar,
      style: OutlinedButton.styleFrom(
        foregroundColor: NilmaCores.texto,
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        side: const BorderSide(color: NilmaCores.borda2),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 12.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icone != null) ...[Icon(icone, size: 15), const SizedBox(width: 6)],
        Text(texto),
      ]),
    );
  }
}

/// A moldura dos campos de texto (borda fina, vermelha quando em uso).
InputDecoration nilmaCampo({String? dica, IconData? icone}) {
  OutlineInputBorder borda(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    hintText: dica,
    hintStyle: const TextStyle(color: NilmaCores.ter),
    prefixIcon:
        icone == null ? null : Icon(icone, size: 17, color: NilmaCores.ter),
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    border: borda(NilmaCores.borda2, 1),
    enabledBorder: borda(NilmaCores.borda2, 1),
    focusedBorder: borda(NilmaCores.vermelho, 1.5),
  );
}

Widget _ponto(Color cor) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(color: cor, shape: BoxShape.circle));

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
        cor = NilmaCores.verde;
        texto = 'Pronto para o atendimento';
      } else if (s == SvcStatus.connecting) {
        cor = Colors.amber;
        texto = 'Conectando ao escritório…';
      } else {
        cor = Colors.redAccent;
        texto = 'Sem conexão com o escritório';
      }
      return Row(mainAxisSize: MainAxisSize.min, children: [
        _ponto(cor),
        const SizedBox(width: 7),
        Text(texto,
            style: const TextStyle(fontSize: 13, color: NilmaCores.texto)),
        if (parado) ...[
          const SizedBox(width: 8),
          NilmaBotao2('Ligar', aoClicar: () => start_service(true)),
        ],
      ]);
    });
  }
}

/// Uma linha com um dado para o cliente passar ao escritório (o ID ou a senha) e os botões.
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
            fontSize: 22,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
            color: NilmaCores.texto)
        : const TextStyle(
            fontSize: 26,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
            color: NilmaCores.texto);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: NilmaCores.borda))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(rotulo,
                    style:
                        const TextStyle(fontSize: 12, color: NilmaCores.sec)),
                const SizedBox(height: 2),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: valor,
                  builder: (context, v, _) => SelectableText(
                      v.text.isEmpty ? '…' : v.text,
                      maxLines: 1,
                      style: estilo),
                ),
              ],
            ),
          ),
          for (final b in botoes) ...[b, const SizedBox(width: 6)],
          NilmaBotao2('Copiar', icone: Icons.copy_rounded, aoClicar: () {
            Clipboard.setData(ClipboardData(text: valor.text));
            showToast('Copiado');
          }),
        ],
      ),
    );
  }
}

/// O conteúdo da janela do cliente (vai dentro da coluna que dá o tamanho da janela).
List<Widget> nilmaTelaDoCliente(BuildContext context,
    {required Widget cartoesDeAjuda, VoidCallback? aoMudar}) {
  return [
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/logo_light.png', height: 26),
          const SizedBox(height: 16),
          const Text('Suporte remoto',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: NilmaCores.texto)),
          const SizedBox(height: 3),
          const Text('Informe estes dados à Nilma para começar o atendimento.',
              style: _estiloSec),
          const SizedBox(height: 14),
        ],
      ),
    ),
    buildPresetPasswordWarning(),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(builder: (context, model, _) {
          final senhaDeUmaVez = model.approveMode != 'click' &&
              model.verificationMethod != kUsePermanentPassword;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NilmaDado(rotulo: 'ID', valor: model.serverId),
              _NilmaDado(
                rotulo: 'Senha',
                valor: model.serverPasswd,
                senha: true,
                botoes: [
                  if (senhaDeUmaVez)
                    NilmaBotao2('Nova',
                        icone: Icons.refresh_rounded,
                        aoClicar: () => bind.mainUpdateTemporaryPassword()),
                ],
              ),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: NilmaCores.borda))),
                alignment: Alignment.centerLeft,
                child: NilmaSituacao(aoMudar: aoMudar),
              ),
            ],
          );
        }),
      ),
    ),
    Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: cartoesDeAjuda),
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: Align(alignment: Alignment.centerLeft, child: loadPowered(context)),
    ),
  ];
}

/// O aviso do RustDesk (instalar, versão antiga, erro) no visual sóbrio: uma caixa cinza com o texto e o botão.
Widget nilmaCartao(
    {String titulo = '',
    String texto = '',
    String botao = '',
    VoidCallback? aoClicar}) {
  return Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: NilmaCores.fundo,
      border: Border.all(color: NilmaCores.borda),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (titulo.isNotEmpty)
              Text(titulo,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NilmaCores.texto)),
            if (texto.isNotEmpty)
              Text(texto,
                  style: const TextStyle(fontSize: 12.5, color: NilmaCores.sec)),
          ],
        ),
      ),
      if (botao.isNotEmpty) ...[
        const SizedBox(width: 10),
        NilmaBotao(botao, aoClicar: aoClicar),
      ],
    ]),
  );
}

// ---------------------------------------------------------------------------------------------------------------
// O login do nads (o mesmo do nads e do Entregas: Firebase Auth do projeto entregas-2e5e2, pela API REST).
// Entra só quem tem cadastro na equipe (usuarios/{uid}) ativo e com papel, como o nads faz.

class NilmaErro implements Exception {
  final String mensagem;
  NilmaErro(this.mensagem);
  @override
  String toString() => mensagem;
}

class NilmaUsuario {
  final String nome;
  NilmaUsuario(this.nome);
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
    final r = await http.get(
        Uri.parse(
            'https://firestore.googleapis.com/v1/projects/$_projeto/databases/(default)/documents/usuarios/$uid'),
        headers: {
          'Authorization': 'Bearer $idToken'
        }).timeout(const Duration(seconds: 20));
    if (r.statusCode == 404) throw NilmaErro('Esta conta não é da equipe.');
    if (r.statusCode != 200) {
      throw NilmaErro('Não consegui ler o seu cadastro (${r.statusCode}).');
    }
    final corpo = jsonDecode(r.body) as Map<String, dynamic>;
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
    return NilmaUsuario(nome);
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
      http.Response r;
      try {
        r = await http
            .post(
                Uri.parse(
                    'https://securetoken.googleapis.com/v1/token?key=$_apiKey'),
                headers: {
                  'Content-Type': 'application/x-www-form-urlencoded'
                },
                body:
                    'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refresh)}')
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        usuario.value = NilmaUsuario(nome);
        return;
      }
      if (r.statusCode != 200) {
        await _limpar();
        return;
      }
      final j = jsonDecode(r.body) as Map<String, dynamic>;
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
    http.Response r;
    try {
      r = await http
          .post(
              Uri.parse(
                  'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$_apiKey'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'email': emailDoLogin(login),
                'password': senha,
                'returnSecureToken': true
              }))
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw NilmaErro('Sem conexão com a internet. Tente de novo.');
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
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

/// A tela de entrar com o login do nads.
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
        fontSize: 12, fontWeight: FontWeight.w600, color: NilmaCores.texto);
    const estiloCampo = TextStyle(fontSize: 13.5, color: NilmaCores.texto);
    return Container(
      color: NilmaCores.fundo,
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/logo_light.png', height: 30),
            const SizedBox(height: 18),
            Container(
              width: 320,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: NilmaCores.borda),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Entrar',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: NilmaCores.texto)),
                  const SizedBox(height: 2),
                  const Text('Use o seu login do nads.', style: _estiloSec),
                  const SizedBox(height: 14),
                  const Text('Nome', style: rotulo),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _nome,
                    autofocus: true,
                    style: estiloCampo,
                    cursorColor: NilmaCores.vermelho,
                    decoration: nilmaCampo(icone: Icons.person_outline_rounded),
                    onSubmitted: (_) => _focoSenha.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Senha', style: rotulo),
                  const SizedBox(height: 5),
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
                            fontSize: 12.5, color: NilmaCores.vermelho)),
                  ],
                  const SizedBox(height: 18),
                  NilmaBotao('Entrar',
                      aoClicar: _entrar, ocupado: _ocupado, largo: true),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text('Só a equipe da Nilma tem acesso.',
                style: TextStyle(fontSize: 11, color: NilmaCores.ter)),
          ],
        ),
      ),
    );
  }
}

/// Um item do menu ao lado.
class _NilmaNav extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool ativo;
  final VoidCallback? aoClicar;
  const _NilmaNav(
      {required this.icone,
      required this.texto,
      this.ativo = false,
      this.aoClicar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: ativo ? Colors.white : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
              color: ativo ? NilmaCores.borda : Colors.transparent),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: aoClicar,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: ativo
                ? const BoxDecoration(
                    border: Border(
                        left: BorderSide(color: NilmaCores.vermelho, width: 2)))
                : null,
            child: Row(children: [
              Icon(icone,
                  size: 16,
                  color: ativo ? NilmaCores.vermelho : NilmaCores.sec),
              const SizedBox(width: 10),
              Text(texto,
                  style: TextStyle(
                      fontSize: 13,
                      color: NilmaCores.texto,
                      fontWeight: ativo ? FontWeight.w600 : FontWeight.w400)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// O NilmaDesk Escritório: o login do nads e, depois, o menu ao lado e a tela de conectar.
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
  }

  Widget _menu(NilmaUsuario u) {
    return Container(
      width: 196,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      decoration: const BoxDecoration(
        color: NilmaCores.fundo,
        border: Border(right: BorderSide(color: NilmaCores.borda)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 18),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Image.asset('assets/logo_light.png', height: 24)),
          ),
          // a lista embaixo da tela de conectar: recentes, favoritos e os da rede
          ChangeNotifierProvider.value(
            value: gFFI.peerTabModel,
            child: Consumer<PeerTabModel>(builder: (context, m, _) {
              Widget item(int aba, IconData icone, String texto) => _NilmaNav(
                  icone: icone,
                  texto: texto,
                  ativo: m.currentTab == aba,
                  aoClicar: () => m.setCurrentTab(aba));
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    item(0, Icons.schedule_rounded, 'Recentes'),
                    item(1, Icons.star_outline_rounded, 'Favoritos'),
                    item(2, Icons.lan_outlined, 'Na rede'),
                  ]);
            }),
          ),
          const Spacer(),
          _NilmaNav(
              icone: Icons.tune_rounded,
              texto: 'Ajustes',
              aoClicar: widget.configuracoes),
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: NilmaCores.borda))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5, color: NilmaCores.texto)),
                InkWell(
                  onTap: () => NilmaSessao.sair(),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Text('Sair',
                        style: TextStyle(
                            fontSize: 12.5, color: NilmaCores.vermelho)),
                  ),
                ),
              ],
            ),
          ),
        ],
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
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _menu(u),
          Expanded(
            child: Container(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Conectar',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: NilmaCores.texto)),
                        SizedBox(height: 3),
                        Text('Digite o ID que aparece no NilmaDesk do cliente.',
                            style: _estiloSec),
                      ],
                    ),
                  ),
                  Expanded(child: widget.conectar),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: widget.cartoes),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 10),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: loadPowered(context)),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// A escolha de como conectar no escritório: Tela, Arquivos ou Terminal.
class NilmaModo extends StatelessWidget {
  final RxInt modo;
  const NilmaModo({Key? key, required this.modo}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget opcao(int i, IconData icone, String texto) => Obx(() {
          final on = modo.value == i;
          return InkWell(
            onTap: () => modo.value = i,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: on ? NilmaCores.vermelhoClaro : Colors.white,
                border: i == 0
                    ? null
                    : const Border(
                        left: BorderSide(color: NilmaCores.borda2)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icone,
                    size: 15,
                    color: on ? NilmaCores.vermelho : NilmaCores.sec),
                const SizedBox(width: 6),
                Text(texto,
                    style: TextStyle(
                        fontSize: 12.5,
                        color: on ? NilmaCores.vermelho : NilmaCores.sec,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
              ]),
            ),
          );
        });
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: NilmaCores.borda2),
        borderRadius: BorderRadius.circular(6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        opcao(0, Icons.desktop_windows_outlined, 'Tela'),
        opcao(1, Icons.insert_drive_file_outlined, 'Arquivos'),
        opcao(2, Icons.terminal_rounded, 'Terminal'),
      ]),
    );
  }
}
