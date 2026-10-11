# O código de seis dígitos do autenticador (ADR-027): a entrada curta da
# web, no lugar da chave da casa, que é longa.
#
# O segredo nasce aqui, no PC do dono, uma vez, fora do repositório:
#
#   Documentos\Cajui\chave\cajui-autenticador.txt
#
# e vai para dois lugares: o Google Authenticator do celular (digitado à
# mão, pela "chave de configuração") e a VM, cifrado
# (`servidor-atualizar.ps1 -Autenticador`). Nunca passa pelo chat nem pelo
# repositório.
#
# Uso, da raiz do projeto:
#   .\scripts\autenticador.ps1          cria o segredo, se ainda não existe, e
#                                       mostra como pôr no autenticador
#   .\scripts\autenticador.ps1 -Codigo  mostra o código de agora, calculado
#                                       aqui no PC: entra na web sem o celular
#   .\scripts\autenticador.ps1 -Mostrar mostra de novo como pôr o segredo
#                                       que já existe no autenticador
#   .\scripts\autenticador.ps1 -Novo    troca o segredo: o autenticador e a
#                                       VM precisam ser refeitos
#   .\scripts\autenticador.ps1 -Calado  cria sem mostrar nada, para quem
#                                       prepara o servidor por você
param([switch]$Codigo, [switch]$Mostrar, [switch]$Novo, [switch]$Calado)

$ErrorActionPreference = 'Stop'

$alfabeto = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'

# Base32 (RFC 4648), o formato que o autenticador aceita.
function ParaBase32([byte[]]$bytes) {
    $saida = New-Object System.Text.StringBuilder
    $buffer = 0
    $bits = 0
    foreach ($b in $bytes) {
        $buffer = (($buffer -shl 8) -bor $b) -band 0xffff
        $bits += 8
        while ($bits -ge 5) {
            $bits -= 5
            [void]$saida.Append($alfabeto[($buffer -shr $bits) -band 31])
        }
    }
    if ($bits -gt 0) { [void]$saida.Append($alfabeto[($buffer -shl (5 - $bits)) -band 31]) }
    $saida.ToString()
}

function DeBase32([string]$texto) {
    $limpo = ($texto.ToUpper() -replace '[\s=-]', '')
    $bytes = New-Object System.Collections.Generic.List[byte]
    $buffer = 0
    $bits = 0
    foreach ($c in $limpo.ToCharArray()) {
        $valor = $alfabeto.IndexOf($c)
        if ($valor -lt 0) { throw "o segredo não é base32: $arquivo" }
        $buffer = (($buffer -shl 5) -bor $valor) -band 0xffff
        $bits += 5
        if ($bits -ge 8) {
            $bits -= 8
            $bytes.Add([byte](($buffer -shr $bits) -band 0xff))
        }
    }
    , $bytes.ToArray()
}

# O código do passo de 30 segundos [passo] (RFC 4226 e 6238): HMAC-SHA1 e
# truncamento dinâmico, o mesmo cálculo do servidor e do Google Authenticator.
function CodigoNoPasso([byte[]]$segredo, [long]$passo) {
    $contador = [BitConverter]::GetBytes($passo)
    if ([BitConverter]::IsLittleEndian) { [Array]::Reverse($contador) }
    $hmac = New-Object System.Security.Cryptography.HMACSHA1 (, $segredo)
    $hash = $hmac.ComputeHash($contador)
    $o = $hash[19] -band 0x0f
    $valor = (([int]$hash[$o] -band 0x7f) -shl 24) -bor ([int]$hash[$o + 1] -shl 16) -bor `
        ([int]$hash[$o + 2] -shl 8) -bor [int]$hash[$o + 3]
    ($valor % 1000000).ToString('000000')
}

# Carregado com `. .\scripts\autenticador.ps1` (no teste), só as funções.
if ($MyInvocation.InvocationName -eq '.') { return }

$pasta = Join-Path $HOME 'Documents\Cajui\chave'
$arquivo = Join-Path $pasta 'cajui-autenticador.txt'

if ($Codigo) {
    if (-not (Test-Path $arquivo)) { throw 'ainda não há segredo: rode .\scripts\autenticador.ps1' }
    $segredo = DeBase32 ([IO.File]::ReadAllText($arquivo))
    $agora = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $passo = [long][Math]::Floor($agora / 30)
    $resta = 30 - ($agora % 30)
    Write-Host ''
    Write-Host "  código do Cajui: $(CodigoNoPasso $segredo $passo)   (vale por mais $resta s)"
    Write-Host ''
    return
}

# Como pôr o segredo no Google Authenticator: digitado à mão, em grupos de
# quatro, que é como o app mostra e confere.
function MostrarComoPor([string]$segredo) {
    $grupos = ($segredo -split '(.{4})' | Where-Object { $_ }) -join ' '
    Write-Host ''
    Write-Host 'No Google Authenticator do celular:'
    Write-Host '  1. toque em +  e escolha "Inserir chave de configuração"'
    Write-Host '  2. nome da conta: Cajui'
    Write-Host "  3. chave: $grupos"
    Write-Host '  4. tipo: baseada no tempo'
    Write-Host ''
    Write-Host 'Para conferir: o código do celular e o deste comando têm de ser iguais'
    Write-Host '  .\scripts\autenticador.ps1 -Codigo'
}

if ($Mostrar) {
    if (-not (Test-Path $arquivo)) { throw 'ainda não há segredo: rode .\scripts\autenticador.ps1' }
    MostrarComoPor ([IO.File]::ReadAllText($arquivo))
    return
}

if ((Test-Path $arquivo) -and -not $Novo) {
    Write-Host "o segredo já existe em $arquivo"
    Write-Host 'para pôr no celular:        .\scripts\autenticador.ps1 -Mostrar'
    Write-Host 'para ver o código de agora: .\scripts\autenticador.ps1 -Codigo'
    Write-Host 'para trocar o segredo:      .\scripts\autenticador.ps1 -Novo'
    return
}

New-Item -ItemType Directory -Force $pasta | Out-Null
# 20 bytes (160 bits), o tamanho que a RFC 4226 recomenda, do gerador
# criptográfico do sistema.
$bytes = New-Object byte[] 20
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$segredo = ParaBase32 $bytes
# Sem BOM e sem quebra de linha: qualquer um dos dois vira "código errado".
[IO.File]::WriteAllText($arquivo, $segredo, (New-Object System.Text.UTF8Encoding $false))

if ($Calado) {
    Write-Host "segredo criado em $arquivo, sem mostrar"
    return
}
Write-Host 'Segredo criado.'
MostrarComoPor $segredo
Write-Host ''
Write-Host 'E leve o segredo para o servidor, uma vez:'
Write-Host '  .\scripts\servidor-atualizar.ps1 -Autenticador'
