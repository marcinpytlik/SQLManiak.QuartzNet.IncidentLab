$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '../..')
try {
    $expected = @(
        'src/IncidentLab.Contracts/IncidentLab.Contracts.csproj'
        'src/IncidentLab.Worker/IncidentLab.Worker.csproj'
        'src/IncidentLab.LoadGenerator/IncidentLab.LoadGenerator.csproj'
        'src/IncidentLab.Diagnostics/IncidentLab.Diagnostics.csproj'
        'src/IncidentLab.Dashboard/IncidentLab.Dashboard.csproj'
        'tests/UnitTests/IncidentLab.UnitTests.csproj'
        'tests/IntegrationTests/IncidentLab.IntegrationTests.csproj'
        'tests/IncidentTests/IncidentLab.IncidentTests.csproj'
    )
    $legacy = @('src/IncidentLab.Contracts/IncidentLab.Contracts.csproj','src/IncidentLab.LegacyWorker/IncidentLab.LegacyWorker.csproj')
    function Test-Solution([string]$Path, [string[]]$Expected) {
        [xml]$solution = Get-Content -LiteralPath $Path -Raw
        $actual = @($solution.SelectNodes('//Project') | ForEach-Object { $_.Path })
        if ($actual.Count -ne $Expected.Count -or (Compare-Object $actual $Expected)) { throw "Solution membership mismatch: $Path" }
        foreach ($project in $actual) {
            if (-not (Test-Path -LiteralPath $project -PathType Leaf)) { throw "Missing $project" }
            [xml]$xml = Get-Content -LiteralPath $project -Raw
            $tfm = $xml.Project.PropertyGroup.TargetFramework
            $target = if ($project -like '*IncidentLab.Contracts/*') { 'netstandard2.0' } elseif ($project -like '*LegacyWorker/*') { 'net481' } else { 'net10.0' }
            if ($tfm -ne $target) { throw "Unexpected target $project" }
            $refs = @($xml.SelectNodes('//ProjectReference'))
            if ($target -eq 'netstandard2.0') {
                if ($refs.Count -ne 0 -or $xml.SelectNodes('//PackageReference').Count -ne 0) { throw 'Contracts dependency mismatch' }
            } else {
                if ($refs.Count -ne 1) { throw "Unexpected graph $project" }
                $resolved = [IO.Path]::GetFullPath((Join-Path (Split-Path $project) $refs[0].Include))
                $contract = [IO.Path]::GetFullPath('src/IncidentLab.Contracts/IncidentLab.Contracts.csproj')
                if ($resolved -ne $contract) { throw "Unexpected reference $project" }
            }
            if ($xml.SelectNodes('//PackageReference[@Version or @VersionOverride or Version or VersionOverride]').Count -ne 0) { throw "Non-central package version $project" }
            Write-Host "PASS | $project | $tfm"
        }
        dotnet sln $Path list
        if ($LASTEXITCODE -ne 0) { throw "SDK solution parse failed: $Path" }
    }
    Test-Solution 'SQLManiak.QuartzNet.IncidentLab.slnx' $expected
    Test-Solution 'SQLManiak.QuartzNet.IncidentLab.Legacy.slnx' $legacy
    [xml]$legacyPackages = Get-Content src/IncidentLab.LegacyWorker/Directory.Packages.props -Raw
    $pins = @($legacyPackages.SelectNodes('//PackageVersion'))
    if ($pins.Count -ne 1 -or $pins[0].Include -ne 'Quartz' -or $pins[0].Version -ne '[2.2.0]') { throw 'Legacy package pin mismatch' }
    pwsh -NoProfile -File ./scripts/validation/Test-SdkPackageBaseline.ps1
    if ($LASTEXITCODE -ne 0) { throw 'Baseline failed' }
    Write-Host 'PASS | Solution structure static validation'
    exit 0
} finally { Pop-Location }
