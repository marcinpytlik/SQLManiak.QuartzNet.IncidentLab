param([ValidateSet('start-stop','ram-job')][string]$Mode = 'start-stop')
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $framework = Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies/Microsoft/Framework/.NETFramework/v4.8.1/mscorlib.dll'
    if (-not (Test-Path $framework)) { throw 'Missing net481 reference assemblies' }
    dotnet build -c Debug
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $exe = Join-Path $PSScriptRoot 'bin/Debug/net481/Quartz22LegacyReference.exe'
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $exe
    $info.UseShellExecute = $false
    $info.ArgumentList.Add($Mode)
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
