# Keep native WPF libraries beside the executable so a Temp cleanup cannot break the tray app.
[CmdletBinding()]
param(
    [ValidatePattern('^v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z]+(?:[.-][0-9A-Za-z]+)*)?$')]
    [string]$Version = '0.0.0-dev'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$versionNumber = $Version -replace '^v', ''
$packageName = "MayaX-Battery-$versionNumber-win-x64"
$work = Join-Path $root ('artifacts/package-' + [guid]::NewGuid().ToString('N'))
$publish = Join-Path $work $packageName
$release = Join-Path $root 'artifacts/release'
$null = New-Item -ItemType Directory -Force -Path $publish, $release

dotnet publish (Join-Path $root 'src/MayaX-Battery.csproj') -c Release -r win-x64 --self-contained true -p:Version=$versionNumber -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=false -p:IncludeAllContentForSelfExtract=false -p:EnableCompressionInSingleFile=true -p:PublishTrimmed=false -p:DebugType=None -p:DebugSymbols=false -o $publish
if ($LASTEXITCODE -ne 0) { throw "Publish failed: $LASTEXITCODE" }
$expected = @(
    'MayaX-Battery.exe', 'D3DCompiler_47_cor3.dll', 'PenImc_cor3.dll',
    'PresentationNative_cor3.dll', 'vcruntime140_cor3.dll', 'wpfgfx_cor3.dll'
)
$actual = @(Get-ChildItem -LiteralPath $publish -Force)
if ($actual.Count -ne $expected.Count -or (Compare-Object $expected $actual.Name) -or
    ($actual | Where-Object { $_.PSIsContainer -or $_.Length -eq 0 })) {
    throw "Unexpected Windows package contents: $($actual.Name -join ', ')"
}
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination $publish

# A regular file blocks creation of the extraction directory in this test only.
$temp = (New-Item -ItemType Directory -Path (Join-Path $work 'temp')).FullName
[IO.File]::WriteAllText((Join-Path $temp '.net'), 'blocked')
foreach ($mode in @('--preview', '--ui-preview', '--menu-preview')) {
    $preview = Join-Path $work ($mode.TrimStart('-') + '.png')
    $start = [Diagnostics.ProcessStartInfo]::new((Join-Path $publish 'MayaX-Battery.exe'))
    $start.UseShellExecute = $false
    $start.WindowStyle = 'Hidden'
    $start.WorkingDirectory = $work
    $start.Arguments = "$mode `"$preview`" --language en"
    $start.EnvironmentVariables['TEMP'] = $temp
    $start.EnvironmentVariables['TMP'] = $temp
    $start.EnvironmentVariables.Remove('DOTNET_BUNDLE_EXTRACT_BASE_DIR')
    $process = [Diagnostics.Process]::Start($start)
    if (-not $process.WaitForExit(30000)) {
        $process.Kill()
        throw "Published executable timed out in $mode."
    }
    if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $preview)) {
        throw "Published executable failed in $mode."
    }
    if ((Get-Item -LiteralPath $preview).Length -eq 0) { throw "Empty image from $mode." }
}

$zip = Join-Path $release "$packageName.zip"
Compress-Archive -LiteralPath $publish -DestinationPath $zip -Force
$checksum = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText((Join-Path $release 'SHA256SUMS.txt'), "$checksum  $packageName.zip", [Text.UTF8Encoding]::new($false))
Write-Host "Published directory: $publish"
Write-Host "Package: $zip"
Write-Host "SHA256: $checksum"