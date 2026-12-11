// Publica uma versão do nadesk: pega os dois programas de uma compilação do GitHub, escreve e assina o aviso de versão
// de cada um e cria o lançamento v1.0.N. Os nadesk instalados procuram o último lançamento e só aceitam o assinado.
//
//   node publicar/publicar.mjs <número da compilação>              confere e monta tudo, sem publicar
//   node publicar/publicar.mjs <número da compilação> --publicar   publica (só com o ok do dono)
//
// A chave fica fora do repositório, em ~/.nadesk/chave-atualizacao.pem. Sem ela não há atualização automática.
import { execFileSync } from 'node:child_process'
import { createHash, createPublicKey, sign, verify } from 'node:crypto'
import { mkdtempSync, readFileSync, statSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const REPO = 'nilmaadvancedsystems/nilmadesk'
const CHAVE = join(homedir(), '.nadesk', 'chave-atualizacao.pem')
const CHAVE_ID = 'nadesk-2026'
const CONTEXTO = Buffer.from('nadesk update metadata v1\n')
const PROGRAMAS = [
  { pacote: 'nadesk-cliente', artefato: 'nadesk-cliente', arquivo: 'nadesk.exe' },
  { pacote: 'nadesk-escritorio', artefato: 'nadesk-escritorio', arquivo: 'nadesk-Escritorio.exe' },
]

const [compilacao, ...opcoes] = process.argv.slice(2)
const publicar = opcoes.includes('--publicar')
const gh = (...args) => execFileSync('gh', args, { encoding: 'utf8', maxBuffer: 1 << 26 })
const falha = (msg) => { console.error('PAREI: ' + msg); process.exit(1) }
if (!/^\d+$/.test(compilacao ?? '')) falha('diga o número da compilação do GitHub')

// a compilação tem de ser a do nadesk, do ramo certo, e ter terminado bem
const r = JSON.parse(gh('api', `repos/${REPO}/actions/runs/${compilacao}`))
if (r.path !== '.github/workflows/nilmadesk.yml') falha(`a compilação é de outro fluxo (${r.path})`)
if (r.head_branch !== 'nilmadesk' || r.head_repository?.full_name !== REPO) falha('a compilação não é do ramo nilmadesk')
if (r.conclusion !== 'success') falha(`a compilação não terminou bem (${r.status}/${r.conclusion})`)
const versao = `1.0.${r.run_number}`
const lancamento = `v${versao}`
console.log(`versão ${versao}, do código ${r.head_sha.slice(0, 9)}`)

// a chave daqui tem de ser a que o programa conhece
const particular = readFileSync(CHAVE)
const publica = createPublicKey(particular)
const bytes = publica.export({ type: 'spki', format: 'der' }).subarray(-32)
const raiz = dirname(dirname(fileURLToPath(import.meta.url)))
const fonte = readFileSync(join(raiz, 'src/update_metadata.rs'), 'utf8')
const noPrograma = fonte.match(/public_key: \[([^\]]+)\]/)[1].split(',').map((x) => x.trim()).filter(Boolean).map(Number)
if (Buffer.compare(Buffer.from(noPrograma), bytes) !== 0) falha('a chave deste PC não é a que está no programa')

const pasta = mkdtempSync(join(tmpdir(), 'nadesk-'))
const enviar = []
for (const p of PROGRAMAS) {
  for (let tentativa = 1; ; tentativa++) {
    try {
      gh('run', 'download', compilacao, '-R', REPO, '-n', p.artefato, '-D', join(pasta, `${p.artefato}-${tentativa}`))
      p.pasta = join(pasta, `${p.artefato}-${tentativa}`)
      break
    } catch (e) {
      if (tentativa >= 4) throw e
      console.log(`download de ${p.artefato} falhou (tentativa ${tentativa}), tentando de novo`)
    }
  }
  const caminho = join(p.pasta, p.arquivo)
  const tamanho = statSync(caminho).size
  const sha256 = createHash('sha256').update(readFileSync(caminho)).digest('hex')
  if (tamanho < 10_000_000) falha(`${p.arquivo} pequeno demais (${tamanho} bytes)`)
  const aviso = Buffer.from(JSON.stringify({
    schema_version: 1,
    app: 'nadesk',
    package_id: p.pacote,
    version: versao,
    release_id: lancamento,
    published_at: new Date().toISOString(),
    signature_key_id: CHAVE_ID,
    artifacts: [{
      platform: 'windows', arch: 'x86_64', format: 'exe',
      url: `https://github.com/${REPO}/releases/download/${lancamento}/${p.arquivo}`,
      file_name: p.arquivo, size: tamanho, sha256,
    }],
  }, null, 2) + '\n')
  const assinado = Buffer.concat([CONTEXTO, aviso])
  const assinatura = sign(null, assinado, particular)
  if (!verify(null, assinado, publica, assinatura)) falha('a assinatura não confere')
  const json = join(pasta, `${p.pacote}.json`)
  writeFileSync(json, aviso)
  writeFileSync(`${json}.sig`, JSON.stringify({
    schema_version: 1, algorithm: 'ed25519', key_id: CHAVE_ID, signature: assinatura.toString('base64'),
  }) + '\n')
  enviar.push(caminho, json, `${json}.sig`)
  console.log(`${p.arquivo}: ${tamanho} bytes, sha256 ${sha256}`)
}
console.log(`montado em ${pasta}`)

if (!publicar) {
  console.log('NADA foi publicado. Para publicar, com o ok do dono: --publicar')
  process.exit(0)
}
// nunca refaz uma versão que já está no ar (a nova tentativa abaixo apaga o lançamento que ficou pela metade)
let jaExiste = true
try { gh('release', 'view', lancamento, '-R', REPO, '--json', 'tagName') } catch { jaExiste = false }
if (jaExiste) falha(`o lançamento ${lancamento} já existe`)
for (let tentativa = 1; ; tentativa++) {
  try {
    gh('release', 'create', lancamento, ...enviar, '-R', REPO, '--target', r.head_sha, '--latest',
  '--title', `nadesk ${versao}`,
  '--notes', 'Suporte remoto da Nilma Contabilidade. nadesk.exe: para o computador que vai ser atendido. nadesk-Escritorio.exe: só para a equipe da Nilma.')
    break
  } catch (e) {
    // se a internet caiu no meio, o lançamento pode ter ficado pela metade: apaga e tenta de novo
    if (tentativa >= 3) throw e
    console.log(`publicação falhou (tentativa ${tentativa}), tentando de novo`)
    try { gh('release', 'delete', lancamento, '-R', REPO, '--yes', '--cleanup-tag') } catch {}
  }
}

// confere pelo mesmo caminho que os programas usam
for (const p of PROGRAMAS) {
  const url = `https://github.com/${REPO}/releases/latest/download/${p.pacote}.json`
  const aviso = Buffer.from(await (await fetch(url)).arrayBuffer())
  const { signature } = await (await fetch(`${url}.sig`)).json()
  const ok = verify(null, Buffer.concat([CONTEXTO, aviso]), publica, Buffer.from(signature, 'base64'))
  console.log(`${p.pacote}: no ar ${JSON.parse(aviso).version}, assinatura ${ok ? 'certa' : 'ERRADA'}`)
  if (!ok) process.exitCode = 1
}
