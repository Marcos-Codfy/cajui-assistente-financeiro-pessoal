# Cria a chave de API (ADR-020, que ainda a chama de "chave da casa") uma vez, no PC do dono, fora do repositório:
#
#   Documentos\Cajui\chave\cajui-chave-da-casa.txt
#
# É o segredo que todos os aparelhos apresentam ao servidor: vai compilada
# no APK (`apk.ps1 -Release`), é digitada uma vez na consulta pela web, e
# chega à VM cifrada (`servidor-atualizar.ps1 -ChaveDaCasa`). Nunca passa
# pelo chat nem pelo repositório.
#
# Não sobrescreve: trocar a chave é decisão, e tem passos (os três acima).
#
# Uso, da raiz do projeto:
#   .\scripts\chave-de-api.ps1

$ErrorActionPreference = 'Stop'

$pasta = Join-Path $HOME 'Documents\Cajui\chave'
$arquivo = Join-Path $pasta 'cajui-chave-da-casa.txt'

if (Test-Path $arquivo) {
    Write-Host "a chave de API já existe em $arquivo; nada foi feito."
    return
}

New-Item -ItemType Directory -Force -Path $pasta | Out-Null

# 32 bytes do gerador criptográfico do sistema, em base64 seguro para URL:
# 43 caracteres, sem `=`, `+` nem `/`, que atrapalham na linha de comando.
$bytes = New-Object byte[] 32
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$chave = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')

# Sem BOM e sem quebra de linha: o PowerShell põe os dois por padrão, e
# qualquer um deles vira "chave errada" do outro lado.
[System.IO.File]::WriteAllText($arquivo, $chave, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "chave de API criada em $arquivo ($($chave.Length) caracteres)."
Write-Host "Guarde uma cópia no gerenciador de senhas: é ela que entra na web."
