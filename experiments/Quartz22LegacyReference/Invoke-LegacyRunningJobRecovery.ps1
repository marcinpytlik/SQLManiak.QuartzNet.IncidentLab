# Wyłącznie dedykowany lokalny lab, bez równoległych eksperymentów.
$ErrorActionPreference = 'Stop'
if ((docker context show) -ne 'desktop-linux') { throw 'Unexpected Docker context' }
$identity = docker inspect quartz22-compat-sql --format '{{index .Config.Labels "sqlmaniak.lab"}}|{{.State.Running}}|{{.Image}}'
if ($LASTEXITCODE -ne 0 -or $identity -ne 'quartz22-compat|true|sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89') { throw 'Unexpected lab identity' }
$port = docker port quartz22-compat-sql 1433/tcp
if ($LASTEXITCODE -ne 0 -or $port -ne '127.0.0.1:15440') { throw 'Unexpected port mapping' }
Push-Location $PSScriptRoot
$children = [System.Collections.Generic.List[System.Diagnostics.Process]]::new()
$logs = @{}
$saved = @{}
$runDir = Join-Path ([IO.Path]::GetTempPath()) ('Quartz22RunningRecovery-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $runDir | Out-Null
Write-Host "Evidence directory: $runDir"
try {
    dotnet build -c Debug
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    $exe = Join-Path $PSScriptRoot 'bin/Debug/net481/Quartz22LegacyReference.exe'
    $password = Read-Host 'Haslo quartz22_legacy' -MaskInput
    function Start-LabChild([string[]]$Arguments) {
        $info = [System.Diagnostics.ProcessStartInfo]::new()
        $info.FileName = $exe
        $info.UseShellExecute = $false
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
        $info.Environment['QUARTZ22_LEGACY_PASSWORD'] = $password
        $child = [System.Diagnostics.Process]::Start($info)
        $children.Add($child)
        $logs[$child.Id] = @{ Out = $child.StandardOutput.ReadToEndAsync(); Err = $child.StandardError.ReadToEndAsync() }
        return $child
    }
    function Save-LabOutput($child) {
        if ($saved.ContainsKey($child.Id)) { return $saved[$child.Id] }
        $entry = $logs[$child.Id]
        $out = $entry.Out.GetAwaiter().GetResult()
        $err = $entry.Err.GetAwaiter().GetResult()
        Set-Content -LiteralPath (Join-Path $runDir "$($child.Id).stdout.log") -Value $out -Encoding utf8
        Set-Content -LiteralPath (Join-Path $runDir "$($child.Id).stderr.log") -Value $err -Encoding utf8
        Write-Host $out
        if ($err) { Write-Host $err }
        $saved[$child.Id] = $out
        return $out
    }
    $pre = Start-LabChild @('cluster-retained-preflight')
    if (-not $pre.WaitForExit(15000) -or $pre.ExitCode -ne 0) { throw 'Preflight failed' }
    $null = Save-LabOutput $pre
    $victim = Start-LabChild @('cluster-running-recovery-node','NODE03')
    $probe = Start-LabChild @('cluster-observe-running-job')
    if (-not $probe.WaitForExit(28000) -or $probe.ExitCode -ne 0) { throw 'Original executing job not confirmed' }
    $null = Save-LabOutput $probe
    $nodes = @()
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    foreach ($id in @('NODE01','NODE02')) {
        $nodes += Start-LabChild @('cluster-running-recovery-node',$id)
    }
    $observer = Start-LabChild @('cluster-observe')
    if (-not $observer.WaitForExit(35000) -or $observer.ExitCode -ne 0) { throw 'Check-in observation failed' }
    $null = Save-LabOutput $observer
    $probe2 = Start-LabChild @('cluster-observe-running-job')
    if (-not $probe2.WaitForExit(28000) -or $probe2.ExitCode -ne 0) { throw 'Original job no longer executing' }
    $null = Save-LabOutput $probe2
    foreach ($node in $nodes) { if ($node.HasExited) { throw 'Survivor exited before injection' } }
    if ($victim.HasExited) { throw 'Victim exited before injection' }
    Write-Host "FAULT: NODE03 PID=$($victim.Id) UTC=$([DateTime]::UtcNow.ToString('O'))"
    $victim.Kill($true)
    if (-not $victim.WaitForExit(5000)) { throw 'Victim did not exit' }
    Write-Host "NODE03 forced exit=$($victim.ExitCode)"
    $original = Save-LabOutput $victim
    $recovery = Start-LabChild @('cluster-observe-recovery')
    if (-not $recovery.WaitForExit(42000) -or $recovery.ExitCode -ne 0) { throw 'State recovery not confirmed' }
    $null = Save-LabOutput $recovery
    $survivorOutput = @()
    foreach ($node in $nodes) {
        $remaining = [Math]::Max(0,125000-[int]$deadline.ElapsedMilliseconds)
        if (-not $node.WaitForExit($remaining) -or $node.ExitCode -ne 0) { throw 'Survivor failed or watchdog timeout' }
        $survivorOutput += Save-LabOutput $node
    }
    $originalBegin = @($original -split '\r?\n' | Where-Object { $_ -match '^RECOVERY_BEGIN\|NODE03\|ORIGINAL\|' })
    $originalEnd = @($original -split '\r?\n' | Where-Object { $_ -match '^RECOVERY_END\|' })
    $lines = @(($survivorOutput -join "`n") -split '\r?\n')
    $begin = @($lines | Where-Object { $_ -match '^RECOVERY_BEGIN\|NODE0[12]\|RECOVERED\|' })
    $end = @($lines | Where-Object { $_ -match '^RECOVERY_END\|NODE0[12]\|RECOVERED\|' })
    # Quartz 2.2 v2.2 JobExecutionContextImpl.RecoveringTriggerKey swaps name/group.
    # Preserve the observed historical behavior, not a normalized key.
    $trigger = @($lines | Where-Object { $_ -eq 'RECOVERY_ORIGINAL_TRIGGER|RecoveryLab|RecoveryTrigger' })
    $allEvents = @($lines | Where-Object { $_ -match '^RECOVERY_(BEGIN|END)\|' })
    if ($originalBegin.Count -ne 1 -or $originalEnd.Count -ne 0 -or $begin.Count -ne 1 -or $end.Count -ne 1 -or $trigger.Count -ne 1 -or $allEvents.Count -ne 2) { throw 'Recovery execution evidence mismatch' }
    $b = $begin[0] -split '\|'
    $e = $end[0] -split '\|'
    if ($b[1] -ne $e[1] -or $b[3] -ne $e[3] -or $b[3] -eq ($originalBegin[0] -split '\|')[3]) { throw 'Recovery fire identity mismatch' }
    Write-Host 'PASS: Original interrupted; one recovered execution on survivor; original trigger confirmed'
    exit 0
} finally {
    foreach ($child in $children) {
        try {
            if (-not $child.HasExited) { $child.Kill($true); $child.WaitForExit() }
            if ($logs.ContainsKey($child.Id)) { $null = Save-LabOutput $child }
        } finally { $child.Dispose() }
    }
    Remove-Variable password -ErrorAction SilentlyContinue
    Pop-Location
}
