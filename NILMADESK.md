# nadesk

O nadesk é o RustDesk 1.5.3 (https://github.com/rustdesk/rustdesk, AGPL-3.0) com a marca da Nilma Contabilidade,
para o suporte remoto aos clientes do escritório. Mudanças feitas em 09/12/2026:

- nome do programa "nadesk", com o servidor e a chave pública do escritório dentro
  (no `libs/hbb_common`, que aponta para https://github.com/nilmaadvancedsystems/nilmadesk-hbb_common, ramo `nilmadesk`);
- ícones e logos da Nilma (`res/*.ico`, `res/*.png`, `flutter/windows/runner/resources/app_icon.ico`,
  `flutter/assets/icon.png`, `flutter/assets/logo_light.png`, `flutter/assets/logo_dark.png`);
- nome e descrição do executável (`Cargo.toml`, `flutter/windows/runner/Runner.rc`);
- cores da Nilma no lugar do azul e do rosa (`flutter/lib/common.dart`, `flutter/lib/desktop/pages/desktop_home_page.dart`) e
  sem o aviso de "configure seu próprio servidor" (`flutter/lib/desktop/pages/connection_page.dart`);
- dois programas do mesmo código: o nadesk do cliente (só recebe) e o nadesk Escritório (só conecta), pela
  variável NILMADESK_CONN_TYPE na compilação; as telas dos dois são as do `flutter/lib/desktop/pages/nilma_desk.dart`;
- visual da Nilma (a faixa vermelha com as diagonais da logo e cartões brancos) e, no Escritório, o login do nads no lugar da conta do RustDesk
  (Firebase Auth do nads pela API REST; entra só quem é da equipe e está ativo);
- atualização automática: o nadesk procura a última versão publicada nos lançamentos deste repositório e só aceita a
  assinada com a chave da Nilma (`src/updater/artifact.rs`, `src/update_metadata.rs`); quem publica usa `publicar/publicar.mjs`;
- servidor com a ligação direta por UDP (`servidor/`);
- compilação só para Windows 64 bits (`.github/workflows/nilmadesk.yml`); as outras compilações foram tiradas.

O código continua sob a AGPL-3.0, como o do RustDesk.
