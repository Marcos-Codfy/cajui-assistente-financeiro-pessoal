# Prepara este computador para falar com a VM por SSH **dentro do HTTPS**, na
# porta 443 — a única que redes de escola, trabalho e hotel costumam deixar
# passar. A chave de SSH continua obrigatória; o túnel só muda o caminho.
#
# Faz, e pode rodar de novo sem estragar nada:
#   1. cria o segredo do caminho (Documentos\Cajui\chave\ssh-tunel.txt), que
#      nunca vai para o repositório nem aparece na tela;
#   2. baixa o wstunnel para Windows, com o hash conferido;
#   3. cria o apelido `cajui-443` no ~/.ssh/config.
#
# Falta ainda levar o segredo à VM, **uma vez**, de uma rede com a porta 22:
#   .\scripts\servidor-atualizar.ps1 -Run <id> -SshPorHttps
#
# Uso, da raiz do projeto:
#   .\scripts\ssh-443.ps1

$ErrorActionPreference = 'Stop'

$versao = '11.1.0'
# O hash é o que o próprio GitHub publica para o arquivo da versão.
$sha256 = 'b271d076fbba92fe3d8c9b7612bf17f4ac905d68614a6c40debd73107883d75e'

# 1. O segredo do caminho: 24 bytes sorteados pelo sistema, em hexadecimal.
$pastaChave = Join-Path $HOME 'Documents\Cajui\chave'
$arquivoSegredo = Join-Path $pastaChave 'ssh-tunel.txt'
if (-not (Test-Path $arquivoSegredo)) {
    New-Item -ItemType Directory -Force -Path $pastaChave | Out-Null
    $bytes = New-Object byte[] 24
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $hex = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
    [System.IO.File]::WriteAllText($arquivoSegredo, $hex, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "segredo criado em $arquivoSegredo (guarde junto das outras chaves)"
} else {
    Write-Host 'segredo já existe'
}

# 2. O túnel para Windows.
$pasta = Join-Path $env:LOCALAPPDATA 'Cajui'
$exe = Join-Path $pasta 'wstunnel.exe'
if (-not (Test-Path $exe)) {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) "wstunnel-$versao"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $pacote = Join-Path $tmp 'wstunnel.tar.gz'
    $url = "https://github.com/erebe/wstunnel/releases/download/v$versao/wstunnel_${versao}_windows_amd64.tar.gz"
    Write-Host 'baixando o wstunnel…'
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $pacote
    $achado = (Get-FileHash $pacote -Algorithm SHA256).Hash.ToLower()
    if ($achado -ne $sha256) { throw "o wstunnel baixado não confere com o hash esperado ($achado)" }
    tar -xzf $pacote -C $tmp
    if ($LASTEXITCODE -ne 0) { throw 'não deu para abrir o pacote do wstunnel' }
    New-Item -ItemType Directory -Force -Path $pasta | Out-Null
    Copy-Item (Join-Path $tmp 'wstunnel.exe') $exe
    Remove-Item $tmp -Recurse -Force
}
Write-Host "wstunnel em $exe"

# O ssh chama este .cmd como ProxyCommand. O segredo é lido do arquivo na hora,
# para não ficar copiado dentro do ~/.ssh/config. Sem `--tls-verify-certificate`
# o wstunnel aceitaria qualquer certificado; aqui ele vale só o do Let's Encrypt.
$cmd = Join-Path $pasta 'ssh-443.cmd'
$linhas = @(
    '@echo off',
    # O wstunnel lê NO_COLOR como verdadeiro/falso e recusa o "1" que vários
    # terminais definem; limpar a variável evita o erro.
    'set NO_COLOR=',
    # Só erro na tela: o ssh mostraria cada linha de INFO do túnel.
    'set RUST_LOG=error',
    "set /p CAJUI_TUNEL=<`"$arquivoSegredo`"",
    "`"$exe`" client --tls-verify-certificate -P %CAJUI_TUNEL% -L stdio://127.0.0.1:22 wss://cajui-finance.duckdns.org:443"
)
[System.IO.File]::WriteAllLines($cmd, $linhas, (New-Object System.Text.UTF8Encoding($false)))

# 3. O apelido no ssh.
$ssh = Join-Path $HOME '.ssh'
New-Item -ItemType Directory -Force -Path $ssh | Out-Null
$config = Join-Path $ssh 'config'
$jaTem = (Test-Path $config) -and (Select-String -Path $config -Pattern '^Host cajui-443' -Quiet)
if (-not $jaTem) {
    $bloco = @(
        '',
        '# Cajui: SSH por dentro do HTTPS (scripts\ssh-443.ps1)',
        'Host cajui-443',
        '    HostName cajui-finance.duckdns.org',
        '    HostKeyAlias cajui-finance.duckdns.org',
        "    ProxyCommand `"$cmd`""
    )
    $chaveVm = Join-Path $ssh 'cajui_vm'
    if (Test-Path $chaveVm) { $bloco += "    IdentityFile $chaveVm" }
    Add-Content -Path $config -Value $bloco -Encoding ascii
    Write-Host 'apelido cajui-443 criado no ~/.ssh/config'
} else {
    Write-Host 'apelido cajui-443 já existe no ~/.ssh/config'
}

Write-Host ''
Write-Host 'Pronto neste computador. Para a VM aceitar o túnel, de uma rede com a porta 22:'
Write-Host '  .\scripts\servidor-atualizar.ps1 -Run <id> -SshPorHttps'
Write-Host 'Teste, de qualquer rede:  ssh ubuntu@cajui-443 echo ok'
