#Requires -Version 7.0
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Push-Location $root
$failed = 0
function Assert-Check([string]$Name, [bool]$Condition) {
    if ($Condition) { Write-Host "PASS | $Name" }
    else { Write-Host "FAIL | $Name"; $script:failed++ }
}
try {
    $tracked = @(git ls-files)
    if ($LASTEXITCODE -ne 0) { throw 'git ls-files failed' }
    $required = @('README.md','CHANGELOG.md','CONTRIBUTING.md','SECURITY.md','.gitignore','.editorconfig','.gitattributes','docs/phases/PHASE-01.1-REPOSITORY-FOUNDATION.md','scripts/validation/Test-RepositoryFoundation.ps1')
    foreach ($path in $required) {
        Assert-Check "tracked: $path" (($tracked -contains $path) -and (Test-Path -LiteralPath $path -PathType Leaf))
    }
    $dirs = @('docs/architecture','docs/incident','docs/adr','docs/scenarios','docs/diagnostics','docs/runbooks','src/IncidentLab.Worker','src/IncidentLab.LoadGenerator','src/IncidentLab.Diagnostics','src/IncidentLab.Dashboard','sql/install','sql/quartz','sql/monitoring','sql/extended-events','sql/scenarios','scripts/infrastructure','scripts/scenarios','scripts/network','scripts/diagnostics','tests/UnitTests','tests/IntegrationTests','tests/IncidentTests','artifacts/baselines','artifacts/evidence','artifacts/reports','artifacts/runs')
    foreach ($dir in $dirs) {
        Assert-Check "directory: $dir" (Test-Path -LiteralPath $dir -PathType Container)
    }
    foreach ($path in @('.env','src/Example/bin/test.dll','artifacts/runs/example/manifest.json','sample.xel','sample.bak','sample.pfx','src/Example/appsettings.Local.json')) {
        git check-ignore -q --no-index -- $path
        Assert-Check "ignored: $path" ($LASTEXITCODE -eq 0)
    }
    foreach ($path in @('.env.example','artifacts/README.md','artifacts/runs/.gitkeep','src/Example/Example.csproj')) {
        git check-ignore -q --no-index -- $path
        Assert-Check "not ignored: $path" ($LASTEXITCODE -eq 1)
    }
    $attribute = git check-attr eol -- scripts/validation/Test-RepositoryFoundation.ps1
    Assert-Check 'PowerShell LF' ($LASTEXITCODE -eq 0 -and $attribute -match 'eol: lf$')
    git diff --check main...HEAD
    Assert-Check 'git diff --check' ($LASTEXITCODE -eq 0)
    $state = @(git status --porcelain)
    Assert-Check 'working tree clean' ($LASTEXITCODE -eq 0 -and $state.Count -eq 0)
} finally { Pop-Location }
if ($failed -gt 0) { Write-Host "FAIL | $failed checks failed"; exit 1 }
Write-Host 'PASS | Repository foundation'; exit 0
