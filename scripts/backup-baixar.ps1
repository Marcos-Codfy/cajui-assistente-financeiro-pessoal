# Traz para este computador os backups que a VM guarda.
#
# Backup que mora na mesma máquina dos dados não protege do que mais
# acontece: perder a máquina. Aqui a cópia sai de lá **sem criar nada na
# Oracle**: é o computador que vai buscar, com a chave de SSH que já existe.
# Nenhuma conta nova, nenhuma chave nova, nenhum custo.
#
# O que vem é o registro **cifrado** (ADR-005). Sem a chave dos dados ele é
# ruído — a chave fica guardada à parte, no gerenciador de senhas do dono.
#
# Uso, da raiz do projeto:
#   .\scripts\backup-baixar.ps1
#   .\scripts\backup-baixar.ps1 -Guardar 180     guarda seis meses aqui

param(
    [string]$Maquina,
    [string]$Destino = (Join-Path $HOME 'Documents\Cajui\backup'),
    [int]$Guardar = 90
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'servidor-acesso.ps1')
if (-not $Maquina) { $Maquina = Get-CajuiMaquina }

New-Item -ItemType Directory -Force -Path $Destino | Out-Null

Write-Host 'buscando os backups da VM…'
# `-p` mantém a data de cada arquivo: é por ela que se apaga o que é velho.
scp -p -q "${Maquina}:/var/backups/cajui/cajui-*.tar.gz" $Destino
if ($LASTEXITCODE -ne 0) { throw 'não deu para buscar os backups' }

$limite = (Get-Date).AddDays(-$Guardar)
Get-ChildItem $Destino -Filter 'cajui-*.tar.gz' |
    Where-Object { $_.LastWriteTime -lt $limite } |
    Remove-Item -Confirm:$false

$copias = @(Get-ChildItem $Destino -Filter 'cajui-*.tar.gz' | Sort-Object Name)
if ($copias.Count -eq 0) { throw 'nenhum backup chegou' }
$novo = $copias[-1]
Write-Host "$($copias.Count) backups em $Destino"
Write-Host "o mais novo: $($novo.Name), de $([math]::Round($novo.Length / 1KB, 1)) KB"
