# Teste real de cada .exe (Windows). Para cada aplicativo:
#  1. confere que as portas 3000 e 3002 estão livres (senão falha: havia um processo antigo)
#  2. inicia o .exe com saída (stdout/stderr) gravada em arquivo de log
#  3. espera até 120 s pela página própria; falha na hora se o processo encerrar
#  4. confere o CONTEÚDO da página (marcador) e a API (/api/produtos) quando existir
#  5. encerra a árvore de processos (taskkill /T) e confirma que a porta foi liberada
param(
  [string]$Saida = 'build/out',
  [string]$Logs = 'logs-testes'
)
$ErrorActionPreference = 'Continue'
$Saida = (Resolve-Path $Saida).Path
New-Item -ItemType Directory -Force $Logs | Out-Null
$Logs = (Resolve-Path $Logs).Path
$env:RMC_NO_OPEN = '1'                       # não abre o Edge durante o teste
$dadosTeste = Join-Path $env:RUNNER_TEMP 'rmc-dados-teste'
Remove-Item -Recurse -Force $dadosTeste -ErrorAction SilentlyContinue
$env:RMC_DATA = $dadosTeste                  # banco de teste separado do banco real

$apps = @(
  @{ pasta='NFC-e RMC';            exe='NFC-e RMC';         url='http://127.0.0.1:3000/';                  marca='<title>NFC-e RMC</title>';                 api=$true;  porta=3000 },
  @{ pasta='Orcamentos';           exe='Orcamentos';        url='http://127.0.0.1:3000/orcamentos.html';   marca='APP_MODE="orc"';                           api=$true;  porta=3000 },
  @{ pasta='Cupom Fiscal';         exe='Cupom Fiscal';      url='http://127.0.0.1:3000/cupom.html';        marca='APP_MODE="cupom"';                         api=$true;  porta=3000 },
  @{ pasta='Cadastro de Produtos'; exe='Cadastro de Produtos'; url='http://127.0.0.1:3000/cadprodutos.html'; marca='Cadastro de Produtos';                  api=$true;  porta=3000 },
  @{ pasta='Ordens de Servico';    exe='Ordens de Servico'; url='http://127.0.0.1:3000/os.html';           marca='Ordens de Servi';                          api=$true;  porta=3000 },
  @{ pasta='Contas a Receber';     exe='Contas a Receber';  url='http://127.0.0.1:3000/contas.html';       marca='Contas à Receber';                         api=$true;  porta=3000 },
  @{ pasta='Leitor';               exe='Leitor';            url='http://127.0.0.1:3000/leitor.html';       marca='Leitor de Código de Barras';               api=$true;  porta=3000 },
  @{ pasta='Agente TEF';           exe='Agente TEF 4.1.8';  url='http://127.0.0.1:3002/';                  marca='RMC Agente de Comunicação TEF 4.1.8';      api=$false; porta=3002 }
)

function Porta-Ocupada([int]$p) {
  return [bool](Get-NetTCPConnection -State Listen -LocalPort $p -ErrorAction SilentlyContinue)
}
function Pagina-Ok($url, $marca) {
  try {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 4
    return ($r.StatusCode -eq 200 -and $r.Content.Contains($marca))
  } catch { return $false }
}
function Api-Ok {
  try {
    $r = Invoke-WebRequest -Uri 'http://127.0.0.1:3000/api/produtos' -UseBasicParsing -TimeoutSec 4
    return ($r.StatusCode -eq 200 -and $r.Content.TrimStart().StartsWith('['))
  } catch { return $false }
}
function Mostra-Log($arq) {
  if (Test-Path $arq) { Write-Host "----- $arq (últimas 40 linhas) -----"; Get-Content $arq -Tail 40 | ForEach-Object { Write-Host $_ } }
}

$resultados = @()
foreach ($a in $apps) {
  $nome = $a.exe
  $exe = Join-Path $Saida (Join-Path $a.pasta ($a.exe + '.exe'))
  $log = Join-Path $Logs ($nome -replace '[^A-Za-z0-9]', '_')
  $outArq = "$log.out.txt"; $errArq = "$log.err.txt"
  Write-Host "`n=== Testando: $nome ==="
  if (-not (Test-Path $exe)) { $resultados += "FALHOU  $nome  (arquivo não gerado: $exe)"; Write-Host "::error::$nome.exe não foi gerado"; continue }
  if (Porta-Ocupada $a.porta) { $resultados += "FALHOU  $nome  (porta $($a.porta) já estava ocupada antes do teste)"; Write-Host "::error::porta $($a.porta) ocupada antes do teste"; continue }

  $proc = Start-Process -FilePath $exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $outArq -RedirectStandardError $errArq
  $motivo = $null; $ok = $false
  $inicio = Get-Date
  while (-not $ok -and -not $motivo) {
    Start-Sleep -Seconds 1
    if ($proc.HasExited) { $motivo = "o processo encerrou sozinho com código $($proc.ExitCode)"; break }
    if (((Get-Date) - $inicio).TotalSeconds -gt 120) { $motivo = 'tempo esgotado (120 s) sem resposta da página'; break }
    if (Pagina-Ok $a.url $a.marca) { $ok = $true }
  }
  if ($ok -and $a.api -and -not (Api-Ok)) { $ok = $false; $motivo = 'a página respondeu, mas /api/produtos não respondeu com lista' }
  $tempo = [int]((Get-Date) - $inicio).TotalSeconds

  if ($ok) { $resultados += "PASSOU  $nome  (respondeu em ${tempo}s: $($a.url))"; Write-Host "OK    $nome respondeu em ${tempo}s" }
  else {
    $resultados += "FALHOU  $nome  ($motivo)"
    Write-Host "::error::$nome falhou: $motivo"
    Mostra-Log $outArq; Mostra-Log $errArq
  }

  # encerra o processo e tudo que ele abriu; confirma que a porta foi liberada
  if (-not $proc.HasExited) { & taskkill /PID $proc.Id /T /F 2>&1 | Out-Null }
  $espera = 0
  while ((Porta-Ocupada $a.porta) -and $espera -lt 15) { Start-Sleep -Seconds 1; $espera++ }
  if (Porta-Ocupada $a.porta) { $resultados += "ATENÇÃO  $nome  (a porta $($a.porta) continuou ocupada depois de encerrar)"; Write-Host "::error::porta $($a.porta) não foi liberada" }
}

# segurança: não deixa processo do RMC rodando
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(NFC-e RMC|Orcamentos|Cupom Fiscal|Cadastro de Produtos|Ordens de Servico|Contas a Receber|Leitor|Agente TEF 4\.1\.8)$' } | Stop-Process -Force -ErrorAction SilentlyContinue

$resumo = $resultados -join "`n"
Set-Content -Path (Join-Path $Logs 'resultados.txt') -Value $resumo -Encoding UTF8
Write-Host "`n===== RESULTADO DOS TESTES =====`n$resumo"
$falhas = ($resultados | Where-Object { $_ -notmatch '^PASSOU' }).Count
if ($falhas -gt 0 -or $resultados.Count -ne $apps.Count) { Write-Host "::error::$falhas teste(s) não passaram"; exit 1 }
Write-Host "Todos os $($apps.Count) executáveis passaram nos testes."
