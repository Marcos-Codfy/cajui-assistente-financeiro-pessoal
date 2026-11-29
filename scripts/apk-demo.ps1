# Compila o APK de demonstração: o app de uso com o servidor do Cajui
# dentro dele, a Juju de demonstração e um mês inventado já lançado.
#
# É o APK para quem avalia o projeto: instala e usa, sem conta, chave de IA
# nem servidor na nuvem. Sai com outro pacote (app.cajui.demo) e outro nome
# ("Cajui Demo"), então convive com o app de uso no mesmo celular.
#
# Uso, da raiz do projeto:  .\scripts\apk-demo.ps1

$ErrorActionPreference = 'Stop'

$raiz = Resolve-Path (Join-Path $PSScriptRoot '..')
$copia = Join-Path $HOME 'Desktop\Relatorio Cajui\apk'
$env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\Sdk'

Push-Location (Join-Path $raiz 'app')
try {
    Write-Host 'compilando o APK de demonstração…'
    $numero = [int]((Get-Date) - (Get-Date '2026-01-01')).TotalMinutes
    # Sem chave de acesso compilada: a demonstração usa a do servidor que
    # leva dentro. Só os celulares de 32 e 64 bits ARM, que são os reais.
    flutter build apk --release -t lib/main_demo.dart `
        --build-number=$numero `
        --target-platform=android-arm,android-arm64 `
        -P cajuiDemo=true
    if ($LASTEXITCODE -ne 0) { throw 'a compilação falhou' }
} finally {
    Pop-Location
}

$apk = Join-Path $raiz 'app\build\app\outputs\flutter-apk\app-release.apk'
$tamanho = [math]::Round((Get-Item $apk).Length / 1MB, 1)
New-Item -ItemType Directory -Force -Path $copia | Out-Null
$destino = Join-Path $copia "cajui-demo-$(Get-Date -Format 'yyyy-MM-dd-HHmm').apk"
Copy-Item $apk $destino -Force
Write-Host "APK de demonstração em $destino  ($tamanho MB)"
