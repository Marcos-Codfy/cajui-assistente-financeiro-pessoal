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
#   .\scripts\servidor-atualizar.ps1 -SoCopiar            leva, mas não instala

param(
    [string]$Run,
    [string]$Maquina = 'ubuntu@cajui-finance.duckdns.org',
    # Só leva o binário e o kit, sem instalar. É o primeiro passo de uma
    # restauração: instalar criaria uma chave de dados nova, e a máquina
    # que vai receber o backup precisa nascer com a chave que o dono guardou.
    [switch]$SoCopiar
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

# O kit de deploy vai junto com o binário — e sai do **mesmo commit** que
# ele. Antes só o binário ia, e a VM rodava o `deploy.sh` do dia em que foi
# montada. Copiar da pasta de trabalho resolveria isso e criaria outro
# problema: o que roda como root na VM seria o que estivesse no disco, em
# qualquer branch, com edição pela metade.
Write-Host 'enviando o kit de deploy…'
$raiz = Resolve-Path (Join-Path $PSScriptRoot '..')
$commit = (gh run view $Run --json headSha --jq '.headSha')
if (-not $commit) { throw 'não achei o commit da execução' }
git -C $raiz fetch --quiet origin
$kit = Join-Path $pasta 'kit.tar'
git -C $raiz archive --format=tar -o $kit $commit scripts deploy
if ($LASTEXITCODE -ne 0) { throw 'não deu para montar o kit' }
scp -q $kit "${Maquina}:/home/ubuntu/cajui-kit.tar"
if ($LASTEXITCODE -ne 0) { throw 'o envio do kit falhou' }
$preparo = 'rm -rf /home/ubuntu/cajui-deploy && mkdir -p /home/ubuntu/cajui-deploy' +
    ' && tar -xf /home/ubuntu/cajui-kit.tar -C /home/ubuntu/cajui-deploy' +
    ' && chmod +x /home/ubuntu/cajui-deploy/scripts/*.sh' +
    ' && rm /home/ubuntu/cajui-kit.tar'
ssh $Maquina $preparo
if ($LASTEXITCODE -ne 0) { throw 'o preparo do kit falhou' }

if ($SoCopiar) {
    Write-Host 'binário e kit estão na VM; nada foi instalado.'
    return
}

Write-Host 'instalando…'
ssh $Maquina 'sudo /home/ubuntu/cajui-deploy/scripts/deploy.sh /home/ubuntu/cajui-server'
if ($LASTEXITCODE -ne 0) { throw 'o deploy falhou' }
