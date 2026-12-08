# Leva para a VM o pacote de uma voz extra da Juju (BL-144).
#
# O pacote é feito fora do repositório, a partir da gravação de uma pessoa
# que autorizou o uso só neste app: por isso não passa pelo GitHub. Ele vai
# direto para /opt/cajui/voices, de onde o servidor o entrega só a quem
# entrou com a chave de acesso.
#
# Uso, da raiz do projeto:
#   .\scripts\voz-enviar.ps1 -Arquivo C:\caminho\cla.tar.bz2
#   .\scripts\voz-enviar.ps1 -Arquivo C:\caminho\pacote.tar.bz2 -Nome cla

param(
    [Parameter(Mandatory)] [string]$Arquivo,
    [ValidatePattern('^[a-z]{2,20}$')] [string]$Nome = 'cla',
    [string]$Maquina
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\servidor-acesso.ps1"
if (-not (Test-Path $Arquivo)) { throw "não achei $Arquivo" }
if (-not $Maquina) { $Maquina = Get-CajuiMaquina }

$megas = [math]::Round((Get-Item $Arquivo).Length / 1MB)
Write-Host "levando a voz '$Nome' ($megas MB) para $Maquina"
scp $Arquivo "${Maquina}:/tmp/voz-$Nome.tar.bz2"
if ($LASTEXITCODE -ne 0) { throw 'a cópia falhou' }

# A pasta nasce com o servidor parado de ler: o serviço só procura a pasta
# ao subir, então reiniciá-lo faz a voz aparecer na hora.
ssh $Maquina "sudo install -d -m 755 /opt/cajui/voices && sudo install -m 644 /tmp/voz-$Nome.tar.bz2 /opt/cajui/voices/$Nome.tar.bz2 && rm /tmp/voz-$Nome.tar.bz2 && sudo systemctl restart cajui-server && sleep 2 && systemctl is-active cajui-server"
if ($LASTEXITCODE -ne 0) { throw 'a instalação na VM falhou' }
Write-Host "pronto: a voz '$Nome' desce em /v1/voices/$Nome"
