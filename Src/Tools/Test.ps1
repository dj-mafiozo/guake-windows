[CmdletBinding()]
param(
    [string]$DelphiRoot = 'C:\Program Files (x86)\Embarcadero\Studio\19.0',
    [string]$MainOutput
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$msbuild = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\MSBuild.exe'
$env:BDS = $DelphiRoot
$env:FrameworkDir = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319'
$env:FrameworkVersion = 'v4.0.30319'
$env:PATH = (Join-Path $DelphiRoot 'bin') + ';' + $env:PATH
if (!(Get-Command map2pdb.exe -ErrorAction SilentlyContinue)) { throw 'map2pdb.exe is required to build matching PDB symbols.' }
& python.exe (Join-Path $PSScriptRoot 'Check-Projects.py')
if ($LASTEXITCODE -ne 0) { throw 'Invalid Delphi project configuration.' }
$projectHashes = @{}
Get-ChildItem -Path (Join-Path $repo 'Src') -Filter '*.dproj' -Recurse | ForEach-Object { $projectHashes[$_.FullName] = (Get-FileHash -LiteralPath $_.FullName).Hash }
foreach ($project in @('Src\Launchers\git-zsh.dproj','Src\Launchers\sudo.dproj','Src\Tests\GuakeTests.dproj','Src\Tests\GuakeFormsPreview.dproj','Src\guake.dproj')) {
    $outputArguments = @()
    if ($MainOutput -and $project -in @('Src\guake.dproj','Src\Launchers\git-zsh.dproj','Src\Launchers\sudo.dproj')) {
        $MainOutput = [IO.Path]::GetFullPath($MainOutput)
        $outputArguments = @('/p:DCC_ExeOutput=' + $MainOutput)
    }
    & $msbuild (Join-Path $repo $project) @outputArguments /t:Build /p:Config=Debug /p:Platform=Win64 /v:minimal /nologo
    if ($LASTEXITCODE -ne 0) { throw "MSBuild failed: $LASTEXITCODE" }
}
$applicationOutput = if ($MainOutput) { $MainOutput } else { Join-Path $repo 'bin\Win64' }
$testTemp = Join-Path $repo '.build\test-temp'
New-Item -ItemType Directory -Force -Path $testTemp | Out-Null
$previousTestExe = $env:GUAKE_TEST_EXE
$env:GUAKE_TEST_EXE = Join-Path $applicationOutput 'guake.exe'
$previousTemp = $env:TEMP
$previousTmp = $env:TMP
try {
    $env:TEMP = $testTemp
    $env:TMP = $testTemp
    & (Join-Path $repo 'bin\tests\GuakeTests.exe') '--exclude:InteractiveUAC'
    if ($LASTEXITCODE -ne 0) { throw "DUnitX failed: $LASTEXITCODE" }
} finally {
    $env:GUAKE_TEST_EXE = $previousTestExe
    $env:TEMP = $previousTemp
    $env:TMP = $previousTmp
}

foreach ($path in $projectHashes.Keys) {
    if ((Get-FileHash -LiteralPath $path).Hash -ne $projectHashes[$path]) { throw "Building modified the project: $path" }
}
