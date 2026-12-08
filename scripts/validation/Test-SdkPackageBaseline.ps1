$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '../..')
try {
    $sdk = dotnet --version
    if ($LASTEXITCODE -ne 0 -or $sdk -ne '10.0.115') { throw 'SDK mismatch' }
    Write-Host "PASS | SDK $sdk"
    $global = Get-Content global.json -Raw | ConvertFrom-Json
    if ($global.sdk.version -ne $sdk -or $global.sdk.rollForward -ne 'disable' -or $global.sdk.allowPrerelease) { throw 'global.json mismatch' }
    [xml]$props = Get-Content Directory.Packages.props -Raw
    $expected = @{
        Quartz='[4.0.1]'; 'Microsoft.Data.SqlClient'='[7.1.2]'; 'Microsoft.Extensions.Hosting'='[10.0.15]'
        'xunit.v3'='[4.0.0]'; 'xunit.runner.visualstudio'='[4.0.1]'; 'Microsoft.NET.Test.Sdk'='[18.10.0]'
    }
    $items = @($props.Project.ItemGroup.PackageVersion)
    if ($items.Count -ne $expected.Count -or $props.Project.PropertyGroup.ManagePackageVersionsCentrally -ne 'true') { throw 'CPM mismatch' }
    foreach ($item in $items) {
        if (-not $expected.ContainsKey($item.Include) -or $expected[$item.Include] -ne $item.Version) { throw 'Package pin mismatch' }
        Write-Host "PASS | $($item.Include) $($item.Version)"
        $expected.Remove($item.Include)
    }
    [xml]$build = Get-Content Directory.Build.props -Raw
    if ($build.Project.PropertyGroup.Deterministic -ne 'true' -or $build.Project.PropertyGroup.RestorePackagesWithLockFile -ne 'true') { throw 'Build props mismatch' }
    [xml]$legacy = Get-Content experiments/Directory.Packages.props -Raw
    if ($legacy.Project.PropertyGroup.ManagePackageVersionsCentrally -ne 'false') { throw 'Experiment CPM mismatch' }
    [xml]$legacyBuild = Get-Content experiments/Directory.Build.props -Raw
    if ($legacyBuild.DocumentElement.Name -ne 'Project' -or $legacyBuild.DocumentElement.HasChildNodes) { throw 'Experiment build isolation mismatch' }
    Write-Host 'PASS | Experiment props isolation'
    pwsh -NoProfile -File ./scripts/validation/Test-RepositoryFoundation.ps1
    if ($LASTEXITCODE -ne 0) { throw 'Repository validation failed' }
    Write-Host 'PASS | SDK/package baseline static validation'
    exit 0
} finally { Pop-Location }
