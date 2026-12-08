# Wyłącznie dedykowany lokalny lab, bez równoległych eksperymentów.
$ErrorActionPreference = 'Stop'
if ((docker context show) -ne 'desktop-linux') { throw 'Unexpected Docker context' }
$identity = docker inspect quartz22-compat-sql --format '{{index .Config.Labels "sqlmaniak.lab"}}|{{.State.Running}}|{{.Image}}'
if ($LASTEXITCODE -ne 0 -or $identity -ne 'quartz22-compat|true|sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89') { throw 'Unexpected lab identity' }
$port = docker port quartz22-compat-sql 1433/tcp
if ($LASTEXITCODE -ne 0 -or $port -ne '127.0.0.1:15440') { throw 'Unexpected port mapping' }
Push-Location $PSScriptRoot
$children = [System.Collections.Generic.List[System.Diagnostics.Process]]::new()
try {
    dotnet build -c Debug
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $exe = Join-Path $PSScriptRoot 'bin/Debug/net481/Quartz22LegacyReference.exe'
    $password = Read-Host 'Haslo quartz22_legacy' -MaskInput
    function Start-LabChild([string[]]$Arguments) {
        $info = [System.Diagnostics.ProcessStartInfo]::new()
        $info.FileName = $exe
        $info.UseShellExecute = $false
        foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
        $info.Environment['QUARTZ22_LEGACY_PASSWORD'] = $password
        $child = [System.Diagnostics.Process]::Start($info)
        $children.Add($child)
        return $child
    }
    $pre = Start-LabChild @('cluster-retained-preflight')
    if (-not $pre.WaitForExit(15000) -or $pre.ExitCode -ne 0) { throw 'Preflight failed' }
    $nodes = @()
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    foreach ($id in @('NODE01','NODE02','NODE03')) {
        $nodes += Start-LabChild @('cluster-recovery-node',$id)
    }
    $observer = Start-LabChild @('cluster-observe')
    if (-not $observer.WaitForExit(35000)) { throw 'Observer watchdog timeout' }
    if ($observer.ExitCode -ne 0) { throw 'Initial check-in observation failed' }
    # Poczekaj na kolejny pełny okres po pierwszej aktualizacji zachowanego state.
    $observer2 = Start-LabChild @('cluster-observe')
    if (-not $observer2.WaitForExit(35000) -or $observer2.ExitCode -ne 0) { throw 'Second check-in observation failed' }
    foreach ($node in $nodes) { if ($node.HasExited) { throw 'Node exited before injection' } }
    $victim = $nodes[2]
    Write-Host "FAULT: NODE03 PID=$($victim.Id) UTC=$([DateTime]::UtcNow.ToString('O'))"
    $victim.Kill($true)
    if (-not $victim.WaitForExit(5000)) { throw 'Victim did not exit' }
    Write-Host "NODE03 forced exit=$($victim.ExitCode)"
    $recovery = Start-LabChild @('cluster-observe-recovery')
    if (-not $recovery.WaitForExit(42000)) { throw 'Recovery observer watchdog timeout' }
    $failed = $recovery.ExitCode -ne 0
    $nodes = @($nodes[0],$nodes[1])
    foreach ($node in $nodes) {
        $remaining = [Math]::Max(0,100000-[int]$deadline.ElapsedMilliseconds)
        if (-not $node.WaitForExit($remaining)) { throw 'Node watchdog timeout' }
        Write-Host "Node PID=$($node.Id) ExitCode=$($node.ExitCode)"
        if ($node.ExitCode -ne 0) { $failed = $true }
    }
    if ($failed) { throw 'Cluster smoke failed; inspect SQL state before retry' }
    Write-Host 'PASS: NODE03 removed; surviving nodes natural exits'
    exit 0
} finally {
    foreach ($child in $children) {
        try {
            if (-not $child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        } finally { $child.Dispose() }
    }
    Remove-Variable password -ErrorAction SilentlyContinue
    Pop-Location
}
