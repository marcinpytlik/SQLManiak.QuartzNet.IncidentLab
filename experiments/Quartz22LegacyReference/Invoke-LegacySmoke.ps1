param([ValidateSet('start-stop','ram-job','ado-init','ado-register','ado-execute','ado-verify','ado-cleanup')][string]$Mode = 'start-stop')
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $framework = Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies/Microsoft/Framework/.NETFramework/v4.8.1/mscorlib.dll'
    if (-not (Test-Path $framework)) { throw 'Missing net481 reference assemblies' }
    if ($Mode -in @('ado-init','ado-register','ado-execute','ado-verify','ado-cleanup')) {
        if ((docker context show) -ne 'desktop-linux') { throw 'Unexpected Docker context' }
        $identity = docker inspect quartz22-compat-sql --format '{{index .Config.Labels "sqlmaniak.lab"}}|{{.State.Running}}|{{.Image}}'
        if ($LASTEXITCODE -ne 0 -or $identity -ne 'quartz22-compat|true|sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89') { throw 'Unexpected lab identity' }
        $port = docker port quartz22-compat-sql 1433/tcp
        if ($LASTEXITCODE -ne 0 -or $port -ne '127.0.0.1:15440') { throw 'Unexpected port mapping' }
    }
    dotnet build -c Debug
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $exe = Join-Path $PSScriptRoot 'bin/Debug/net481/Quartz22LegacyReference.exe'
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $exe
    $info.UseShellExecute = $false
    $info.ArgumentList.Add($Mode)
    if ($Mode -in @('ado-init','ado-register','ado-execute','ado-verify','ado-cleanup')) {
        $info.Environment['QUARTZ22_LEGACY_PASSWORD'] = Read-Host 'Haslo quartz22_legacy' -MaskInput
    }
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
} finally { Pop-Location }
