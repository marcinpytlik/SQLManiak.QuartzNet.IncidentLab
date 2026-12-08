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
$runDir = Join-Path ([IO.Path]::GetTempPath()) ('Quartz22ClusterJobs-' + [Guid]::NewGuid().ToString('N'))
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
    $registrar = Start-LabChild @('cluster-register-jobs')
    if (-not $registrar.WaitForExit(20000) -or $registrar.ExitCode -ne 0) { throw 'Registration failed; inspect before retry' }
    $null = Save-LabOutput $registrar
    $nodes = @()
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    foreach ($id in @('NODE01','NODE02','NODE03')) {
        $nodes += Start-LabChild @('cluster-job-node',$id)
    }
    $observer = Start-LabChild @('cluster-observe')
    if (-not $observer.WaitForExit(35000)) { throw 'Observer watchdog timeout' }
    $null = Save-LabOutput $observer
    $failed = $observer.ExitCode -ne 0
    $events = @()
    foreach ($node in $nodes) {
        $remaining = [Math]::Max(0,85000-[int]$deadline.ElapsedMilliseconds)
        if (-not $node.WaitForExit($remaining)) { throw 'Node watchdog timeout' }
        $output = Save-LabOutput $node
        $events += $output -split '\r?\n' | Where-Object { $_ -match '^CLUSTER_JOB_(BEGIN|END)\|' }
        Write-Host "Node PID=$($node.Id) ExitCode=$($node.ExitCode)"
        if ($node.ExitCode -ne 0) { $failed = $true }
    }
    if ($failed) { throw 'Cluster smoke failed; inspect SQL state before retry' }
    $begins = @($events | Where-Object { $_ -like 'CLUSTER_JOB_BEGIN|*' })
    $ends = @($events | Where-Object { $_ -like 'CLUSTER_JOB_END|*' })
    if ($begins.Count -ne 18 -or $ends.Count -ne 18) { throw 'Unexpected execution counts' }
    foreach ($i in 1..18) {
        $key = 'Job{0:D2}' -f $i
        $begin = @($begins | Where-Object { ($_ -split '\|')[2] -eq $key })
        $end = @($ends | Where-Object { ($_ -split '\|')[2] -eq $key })
        if ($begin.Count -ne 1 -or $end.Count -ne 1 -or ($begin[0] -replace '^CLUSTER_JOB_BEGIN','CLUSTER_JOB_END') -ne $end[0]) { throw "Execution mismatch: $key" }
    }
    $distribution = $ends | ForEach-Object { ($_ -split '\|')[1] } | Group-Object
    $distribution | Select-Object Name,Count | Format-Table -AutoSize | Out-Host
    if (@($distribution).Count -lt 2) { throw 'INCONCLUSIVE: no execution observed on multiple nodes' }
    Write-Host 'PASS: 18 distinct jobs, one observed begin/end per job, multiple nodes, natural exits'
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
