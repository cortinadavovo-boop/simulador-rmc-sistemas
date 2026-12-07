/* Gera um .exe portátil por aplicativo (Windows). Roda dentro de uma cópia do app (build/app) no GitHub Actions.
   Uso: node build-exes.js <pasta_de_saida>   (padrão: ../out) */
const { execFileSync } = require('child_process'), fs = require('fs'), path = require('path');
const SAIDA = process.argv[2] || '../out';
const APPS = [
  { pasta: 'NFC-e RMC',            exe: 'NFC-e RMC',            pagina: '/',                  kind: 'server' },
  { pasta: 'Orcamentos',           exe: 'Orcamentos',           pagina: '/orcamentos.html',   kind: 'server' },
  { pasta: 'Cupom Fiscal',         exe: 'Cupom Fiscal',         pagina: '/cupom.html',        kind: 'server' },
  { pasta: 'Cadastro de Produtos', exe: 'Cadastro de Produtos', pagina: '/cadprodutos.html',  kind: 'server' },
  { pasta: 'Ordens de Servico',    exe: 'Ordens de Servico',    pagina: '/os.html',           kind: 'server' },
  { pasta: 'Contas a Receber',     exe: 'Contas a Receber',     pagina: '/contas.html',       kind: 'server' },
  { pasta: 'Leitor',               exe: 'Leitor',               pagina: '/leitor.html',       kind: 'server' },
  { pasta: 'Agente TEF',           exe: 'Agente TEF 4.1.8',     pagina: 'http://127.0.0.1:3002/', kind: 'agente' },
];
const entrada = (a) => `
process.env.RMC_DATA = process.env.RMC_DATA || require('path').join(process.env.LOCALAPPDATA || require('os').homedir(), 'NFC-e RMC', 'data');
const http = require('http'), { spawn } = require('child_process');
function abrir(url) {
  if (process.env.RMC_NO_OPEN) return;
  const p = spawn('cmd', ['/c', 'start', '', 'msedge', '--app=' + url], { detached: true, stdio: 'ignore', windowsHide: true });
  p.on('error', () => {}); p.unref();
}
${a.kind === 'agente'
  ? `require('./agente.js'); setTimeout(() => abrir(${JSON.stringify(a.pagina)}), 1500);`
  : `function servidorNoAr(cb) { http.get('http://127.0.0.1:3000/api/produtos', r => { r.resume(); cb(true); }).on('error', () => cb(false)); }
servidorNoAr(no => {
  if (no) abrir('http://localhost:3000${a.pagina}');
  else { require('./server.js'); setTimeout(() => abrir('http://localhost:3000${a.pagina}'), 1500); }
});`}
`;
function pkgBin() {
  const dir = path.dirname(require.resolve('@yao-pkg/pkg/package.json'));
  const bin = JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8')).bin;
  return path.join(dir, typeof bin === 'string' ? bin : bin.pkg);
}
async function gerar() {
  fs.rmSync(SAIDA, { recursive: true, force: true }); fs.mkdirSync(SAIDA, { recursive: true });
  for (const [i, a] of APPS.entries()) {
    const entry = `entry-${i}.js`; fs.writeFileSync(entry, entrada(a));
    const pasta = path.join(SAIDA, a.pasta); fs.mkdirSync(pasta, { recursive: true });
    const alvo = path.join(pasta, a.exe + '.exe');
    console.log('>> Gerando ' + a.exe + '.exe');
    execFileSync(process.execPath, [pkgBin(), entry, '--targets', 'node22-win-x64', '--output', alvo], { stdio: 'inherit' });
    fs.rmSync(entry);
    try { await require('rcedit')(alvo, { icon: path.join(process.cwd(), 'icone.ico') }); console.log('   ícone NFC-e aplicado'); }
    catch (e) { console.log('   aviso: não foi possível aplicar o ícone (' + e.message + ')'); }
    if (!fs.existsSync(alvo)) throw new Error('Falhou: ' + alvo + ' não foi criado');
    const tam = fs.statSync(alvo).size;
    if (tam < 20 * 1024 * 1024) throw new Error(a.exe + '.exe muito pequeno (' + tam + ' bytes): compilação incompleta');
    console.log('OK ' + a.exe + '.exe (' + Math.round(tam / 1048576) + ' MB)');
  }
  console.log('Concluído: ' + APPS.length + ' executáveis em ' + SAIDA);
}
if (require.main === module) gerar().catch(e => { console.error('ERRO: ' + e.message); process.exit(1); });
module.exports = { APPS, entrada };
