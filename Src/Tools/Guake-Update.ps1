[CmdletBinding()]
param(
    [ValidateSet('Check','Install')][string]$Mode = 'Check',
    [string]$StageDirectory,
    [string]$TargetDirectory,
    [string]$CurrentVersion,
    [int]$ParentId,
    [string]$RelaunchExecutable
)

# Sprawdzanie działa w osobnym zadaniu procesów; instalator uruchamiany jest przy kolejnym starcie GUI i uruchamia nową wersję.
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop

function Get-GuakeReleasePackage($Release, [string]$InstalledVersion) {
    if ($Release.draft -or $Release.prerelease) { return $null }
    if ($Release.tag_name -notmatch '^(?:guake-windows-)?v?([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)$') { throw 'Nieprawidłowy numer wydania.' }
    $version = $Matches[1]
    if ([version]$version -le [version]$InstalledVersion) { return $null }
    $name = "guake-$version-Win64.zip"
    $assets = @($Release.assets | Where-Object { $_.name -ceq $name -and $_.state -eq 'uploaded' })
    if ($assets.Count -ne 1) { throw 'Brak jednoznacznej paczki Win64.' }
    $asset = $assets[0]
    $expected = 'https://github.com/dj-mafiozo/guake-windows/releases/download/' + $Release.tag_name + '/' + $name
    if ($asset.browser_download_url -cne $expected) { throw 'Nieprawidłowe źródło paczki.' }
    if ($asset.digest -notmatch '^sha256:([a-fA-F0-9]{64})$') { throw 'Brak sumy SHA-256 paczki w GitHub API.' }
    if ($asset.size -le 0 -or $asset.size -gt 134217728) { throw 'Nieprawidłowy rozmiar paczki.' }
    return [pscustomobject]@{ Version=$version; Url=$expected; Hash=$Matches[1]; Size=[long]$asset.size }
}

function Test-GuakeUpdatePath([string]$Name) {
    # Jawna lista chroni INI, zapisane sesje i inne dane użytkownika przed nadpisaniem z archiwum.
    return $Name -cmatch '^(?:(?:guake|git-zsh|sudo)\.(?:exe|pdb)|Guake-Update\.ps1|release-notes\.md|locale/catalogs/[a-zA-Z0-9_@.-]+\.json|licenses/[a-zA-Z0-9_.-]+\.txt)$'
}

function Expand-GuakeUpdate([string]$Archive, [string]$Destination, [string]$Version, [string]$Hash) {
    if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ine $Hash) { throw 'Suma SHA-256 pobranej paczki jest niezgodna.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($Archive)
    $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $files = @()
    $total = 0L
    try {
        foreach ($entry in $zip.Entries) {
            $name = $entry.FullName.Replace('\','/')
            if ($name.EndsWith('/')) {
                if ($name -notin @('locale/','locale/catalogs/','licenses/')) { throw 'Niedozwolony katalog ZIP.' }
                continue
            }
            $total += $entry.Length
            if (!(Test-GuakeUpdatePath $name) -or !$names.Add($name) -or $total -gt 268435456 -or $names.Count -gt 512) { throw 'Niedozwolona zawartość ZIP.' }
            if ((($entry.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000) { throw 'Dowiązanie w archiwum aktualizacji.' }
            $path = Join-Path $Destination $name
            New-Item -ItemType Directory -Force -Path (Split-Path $path -Parent) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $path, $false)
            $files += [pscustomobject]@{ Name=$name; Hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
        }
    } finally { $zip.Dispose() }
    foreach ($exe in @('guake','git-zsh','sudo')) {
        if (!$names.Contains("$exe.exe") -or !$names.Contains("$exe.pdb")) { throw "Brak EXE/PDB: $exe" }
        $path = Join-Path $Destination "$exe.exe"
        if ((Get-Item -LiteralPath $path).VersionInfo.FileVersion -ne $Version) { throw 'Wersja EXE nie odpowiada wydaniu.' }
        $stream = [IO.File]::OpenRead($path)
        $reader = [IO.BinaryReader]::new($stream)
        try {
            if ($reader.ReadUInt16() -ne 0x5A4D) { throw 'Nieprawidłowy EXE.' }
            $stream.Position = 0x3C
            $offset = $reader.ReadUInt32()
            $stream.Position = $offset
            if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne 0x8664) { throw 'EXE nie jest plikiem Windows 64-bit.' }
        } finally { $reader.Dispose() }
    }
    return $files
}

function Install-GuakeUpdate([string]$Stage, [string]$Target) {
    $manifest = Get-Content -LiteralPath (Join-Path $Stage 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $targetPath = [IO.Path]::GetFullPath($Target).TrimEnd('\')
    if ($targetPath -ine [IO.Path]::GetFullPath($manifest.Target).TrimEnd('\')) { throw 'Niezgodny katalog docelowy.' }
    $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in $manifest.Files) {
        if (!(Test-GuakeUpdatePath $file.Name) -or !$names.Add($file.Name) -or $file.Hash -notmatch '^[a-fA-F0-9]{64}$') { throw 'Nieprawidłowy manifest.' }
        $source = Join-Path (Join-Path $Stage 'payload') $file.Name
        if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ine $file.Hash) { throw 'Plik aktualizacji zmieniono po pobraniu.' }
        $destination = Join-Path $targetPath $file.Name
        if (Test-Path -LiteralPath $destination) {
            $item = Get-Item -LiteralPath $destination -Force
            if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Nieprawidłowy plik docelowy.' }
        }
        # Żaden istniejący katalog docelowy nie może przekierowywać zapisu przez junction/symlink.
        $parent = Split-Path (Join-Path $targetPath $file.Name) -Parent
        while ($parent.Length -ge $targetPath.Length) {
            if ((Test-Path -LiteralPath $parent) -and ((Get-Item -LiteralPath $parent -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Dowiązanie w katalogu docelowym.' }
            $parent = Split-Path $parent -Parent
        }
    }
    foreach ($required in @('guake.exe','guake.pdb','git-zsh.exe','git-zsh.pdb','sudo.exe','sudo.pdb')) {
        if (!$names.Contains($required)) { throw 'Niekompletny manifest aktualizacji.' }
    }
    $lock = [IO.File]::Open((Join-Path $targetPath '.guake-update.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    $changed = [Collections.Generic.List[object]]::new()
    try {
        # Główne EXE podmieniamy na końcu, aby ponowne uruchomienie nie trafiło na nowe GUI ze starymi pomocnikami.
        $ordered = @($manifest.Files | Sort-Object @{ Expression={ if ($_.Name -ceq 'guake.exe') { 1 } else { 0 } } })
        foreach ($file in $ordered) {
            $destination = Join-Path $targetPath $file.Name
            $backup = Join-Path (Join-Path $Stage 'backup') $file.Name
            New-Item -ItemType Directory -Force -Path (Split-Path $destination -Parent) | Out-Null
            New-Item -ItemType Directory -Force -Path (Split-Path $backup -Parent) | Out-Null
            $existed = Test-Path -LiteralPath $destination
            if ($existed) { Copy-Item -LiteralPath $destination -Destination $backup -Force }
            $changed.Add([pscustomobject]@{ Destination=$destination; Backup=$backup; Existed=$existed })
            $temporary = $destination + '.update-' + [guid]::NewGuid().ToString()
            try {
                Copy-Item -LiteralPath (Join-Path (Join-Path $Stage 'payload') $file.Name) -Destination $temporary
                if ($existed) { [IO.File]::Replace($temporary,$destination,[NullString]::Value) }
                else { [IO.File]::Move($temporary,$destination) }
            } finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force } }
        }
        'installed' | Set-Content -LiteralPath (Join-Path $Stage 'installed.txt') -Encoding UTF8
    } catch {
        $original = $_
        for ($i=$changed.Count-1; $i -ge 0; $i--) {
            $item = $changed[$i]
            try {
                if ($item.Existed) { Copy-Item -LiteralPath $item.Backup -Destination $item.Destination -Force }
                elseif (Test-Path -LiteralPath $item.Destination) { Remove-Item -LiteralPath $item.Destination -Force }
            } catch { $_ | Out-String | Add-Content -LiteralPath (Join-Path $Stage 'update.log') -Encoding UTF8 }
        }
        throw $original
    } finally { $lock.Dispose() }
}

# Dot-sourcing służy wyłącznie izolowanym scenariuszom DUnitX; samo wczytanie funkcji nie uruchamia sieci ani instalacji.
if ($MyInvocation.InvocationName -eq '.') { return }
$validStage = $false
try {
    $root = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'Guake\Updates')) + '\'
    $stage = [IO.Path]::GetFullPath($StageDirectory)
    if (!$stage.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { throw 'Katalog aktualizacji poza pamięcią podręczną Guake.' }
    $validStage = $true
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    if ($Mode -eq 'Check') {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $headers = @{ 'User-Agent'='Guake-Windows-Updater'; 'Accept'='application/vnd.github+json' }
        $release = Invoke-RestMethod -Uri 'https://api.github.com/repos/dj-mafiozo/guake-windows/releases/latest' -Headers $headers -TimeoutSec 20
        $package = Get-GuakeReleasePackage $release $CurrentVersion
        if ($null -eq $package) {
            @{ Status='current' } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'result.json') -Encoding UTF8
            exit 0
        }
        $archive = Join-Path $stage 'package.zip'
        # Strumień ogranicza rozmiar odpowiedzi również wtedy, gdy serwer poda błędny Content-Length.
        $client = [Net.HttpWebRequest]::Create($package.Url)
        $client.UserAgent = 'Guake-Windows-Updater'
        $client.Timeout = 20000
        $client.ReadWriteTimeout = 20000
        $response = $client.GetResponse()
        $downloadStream = $response.GetResponseStream()
        $output = [IO.File]::Create($archive)
        try {
            $buffer = New-Object byte[] 65536
            $size = 0L
            while (($count = $downloadStream.Read($buffer,0,$buffer.Length)) -gt 0) {
                $size += $count
                if ($size -gt $package.Size) { throw 'Pobrano więcej danych niż wskazuje wydanie.' }
                $output.Write($buffer,0,$count)
            }
            if ($size -ne $package.Size) { throw 'Pobrana paczka jest niepełna.' }
        } finally { $output.Dispose(); $downloadStream.Dispose(); $response.Dispose() }
        $files = @(Expand-GuakeUpdate $archive (Join-Path $stage 'payload') $package.Version $package.Hash)
        @{ Version=$package.Version; Target=[IO.Path]::GetFullPath($TargetDirectory); Files=$files } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $stage 'manifest.json') -Encoding UTF8
        @{ Status='ready'; Version=$package.Version } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'result.json') -Encoding UTF8
    } else {
        if ($ParentId -le 0) { throw 'Brak PID zamykanego Guake.' }
        $parent = Get-Process -Id $ParentId -ErrorAction SilentlyContinue
        if ($null -ne $parent) { if (!$parent.WaitForExit(300000)) { throw 'Guake nie zakończyło działania.' } }
        try {
            Install-GuakeUpdate $stage $TargetDirectory
        } catch {
            'failed' | Set-Content -LiteralPath (Join-Path $stage 'failed.txt') -Encoding UTF8
            throw
        } finally {
            if ($RelaunchExecutable) {
                $expectedExe = [IO.Path]::GetFullPath((Join-Path $TargetDirectory 'guake.exe'))
                $requestedExe = [IO.Path]::GetFullPath($RelaunchExecutable)
                if (($requestedExe -ieq $expectedExe) -and (Test-Path -LiteralPath $requestedExe)) {
                    $relaunchArgs = @()
                    $relaunchFile = Join-Path $stage 'relaunch.json'
                    if (Test-Path -LiteralPath $relaunchFile) {
                        try {
                            $relaunchData = Get-Content -LiteralPath $relaunchFile -Raw -Encoding UTF8 | ConvertFrom-Json
                            if ($null -ne $relaunchData.Arguments) { $relaunchArgs = @($relaunchData.Arguments) }
                        } catch { }
                    }
                    if ($relaunchArgs.Count -gt 0) {
                        Start-Process -FilePath $requestedExe -ArgumentList $relaunchArgs -WorkingDirectory $TargetDirectory
                    } else {
                        Start-Process -FilePath $requestedExe -WorkingDirectory $TargetDirectory
                    }
                }
            }
        }
    }
} catch {
    if ($validStage -and (Test-Path -LiteralPath $stage)) {
        $_ | Out-String | Add-Content -LiteralPath (Join-Path $StageDirectory 'update.log') -Encoding UTF8
        if ($Mode -eq 'Check') { @{ Status='error'; Message=$_.Exception.Message } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $StageDirectory 'result.json') -Encoding UTF8 }
    }
    exit 1
}
