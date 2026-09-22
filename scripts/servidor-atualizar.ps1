# Leva para a VM o servidor recém-compilado pela conferência do GitHub.
#
# Existe porque `deploy.sh` instala **o binário que você entregar a ele** — e
# um binário esquecido na pasta de casa sobe calado, sem nenhuma rota nova.
# Já aconteceu: a VM ficou horas servindo uma versão sem `/v1/devices`, e só
# um teste ponta a ponta revelou. Aqui o binário vem sempre do último
# `conferência` verde da `main`, então não há o que esquecer.
#
# Uso, da raiz do projeto:
#   .\scripts\servidor-atualizar.ps1
#   .\scripts\servidor-atualizar.ps1 -Run 35724713421    uma execução específica

param(
    [string]$Run,
    [string]$Maquina = 'ubuntu@cajui-finance.duckdns.org'
)

$ErrorActionPreference = 'Stop'

if (-not $Run) {
    Write-Host 'procurando a última conferência verde da main…'
    $Run = (gh run list --workflow ci.yml --branch main --status success -L 1 --json databaseId `
            --jq '.[0].databaseId')
    if (-not $Run) { throw 'nenhuma conferência verde na main' }
}
Write-Host "execução $Run"

$pasta = Join-Path ([System.IO.Path]::GetTempPath()) "cajui-servidor-$Run"
$binario = Join-Path $pasta 'cajui-server'
if (-not (Test-Path $binario)) {
    New-Item -ItemType Directory -Force -Path $pasta | Out-Null
    gh run download $Run -n cajui-server-linux-x64 -D $pasta
    if ($LASTEXITCODE -ne 0) { throw 'não deu para baixar o binário' }
}
$tamanho = [math]::Round((Get-Item $binario).Length / 1MB, 1)
Write-Host "binário de $tamanho MB"

Write-Host 'enviando para a VM…'
scp $binario "${Maquina}:/home/ubuntu/cajui-server"
if ($LASTEXITCODE -ne 0) { throw 'o envio falhou' }

Write-Host 'instalando…'
ssh $Maquina 'sudo /home/ubuntu/cajui-deploy/scripts/deploy.sh /home/ubuntu/cajui-server'
if ($LASTEXITCODE -ne 0) { throw 'o deploy falhou' }
