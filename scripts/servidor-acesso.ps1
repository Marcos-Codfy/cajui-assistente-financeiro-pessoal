# Escolhe como falar com a VM: direto, pela porta 22, ou — quando a rede a
# fecha (escola, trabalho, hotel) — pelo túnel de SSH dentro do HTTPS, na 443.
#
# Os scripts que usam `ssh`/`scp` carregam este arquivo com `. .\servidor-acesso.ps1`
# e pedem `Get-CajuiMaquina`. O túnel é preparado uma vez por `ssh-443.ps1`.

function Get-CajuiMaquina {
    param(
        [string]$Direto = 'ubuntu@cajui-finance.duckdns.org',
        # Apelido do ~/.ssh/config que `ssh-443.ps1` cria.
        [string]$Tunel = 'ubuntu@cajui-443'
    )

    $nome = $Direto.Split('@')[-1]
    $cliente = New-Object System.Net.Sockets.TcpClient
    try {
        $espera = $cliente.BeginConnect($nome, 22, $null, $null)
        if ($espera.AsyncWaitHandle.WaitOne(3000) -and $cliente.Connected) { return $Direto }
    } catch {
        # Nome que não resolve ou porta recusada contam como "fechada".
    } finally {
        $cliente.Close()
    }

    $config = Join-Path $HOME '.ssh\config'
    $pronto = (Test-Path $config) -and (Select-String -Path $config -Pattern '^Host cajui-443' -Quiet)
    if (-not $pronto) {
        throw 'a porta 22 está fechada nesta rede e o túnel ainda não foi preparado: rode .\scripts\ssh-443.ps1 uma vez, de uma rede que a deixe abrir'
    }
    Write-Host 'a porta 22 está fechada nesta rede: indo pelo túnel, na 443'
    return $Tunel
}
