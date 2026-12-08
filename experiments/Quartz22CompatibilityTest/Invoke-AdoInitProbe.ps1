# Wyłącznie lokalny lab. Uruchamia dokładnie jeden proces i ogranicza czas próby.
$ErrorActionPreference = 'Stop'
if ((docker context show) -ne 'desktop-linux') { throw 'Unexpected Docker context' }
$identity = docker inspect quartz22-compat-sql --format '{{index .Config.Labels "sqlmaniak.lab"}}|{{.State.Running}}|{{.Image}}'
if ($LASTEXITCODE -ne 0 -or $identity -ne 'quartz22-compat|true|sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89') { throw 'Unexpected lab identity' }
$port = docker port quartz22-compat-sql 1433/tcp
if ($LASTEXITCODE -ne 0 -or $port -ne '127.0.0.1:15440') { throw 'Unexpected port mapping' }
Push-Location $PSScriptRoot
try {
    dotnet build
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $env:QUARTZ22_PROBE_PASSWORD = Read-Host 'Haslo quartz22_probe' -MaskInput
    $dll = Join-Path $PSScriptRoot 'bin/Debug/net10.0/Quartz22CompatibilityTest.dll'
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = (Get-Command dotnet -CommandType Application).Source
    $info.UseShellExecute = $false
    $info.ArgumentList.Add($dll)
    $info.ArgumentList.Add('ado-init-probe')
    $process = [System.Diagnostics.Process]::Start($info)
    try {
        if (-not $process.WaitForExit(60000)) {
            $process.Kill($true)
            $process.WaitForExit()
            Write-Host 'ABORTED: watchdog timeout (60 s)'
            exit 124
        }
        $code = $process.ExitCode
        Write-Host "Exit code: $code"
        exit $code
    } finally { $process.Dispose() }
} finally {
    Remove-Item Env:QUARTZ22_PROBE_PASSWORD -ErrorAction SilentlyContinue
    Pop-Location
}
