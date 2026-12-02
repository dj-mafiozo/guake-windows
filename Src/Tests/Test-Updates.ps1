[CmdletBinding()]
param([ValidateSet('Metadata','Archive','Install','Rollback','Wait')][string]$Scenario, [string]$MainExecutable)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '..\Tools\Guake-Update.ps1')
function Assert-Update($Condition,[string]$Message) { if (!$Condition) { throw $Message } }
function Assert-Rejected([scriptblock]$Action) { $rejected=$false; try { & $Action | Out-Null } catch { $rejected=$true }; Assert-Update $rejected 'Oczekiwano odrzucenia danych.' }
function New-TestPayload([string]$Stage,[string]$Target) {
    $files=@()
    foreach($name in @('guake.exe','guake.pdb','git-zsh.exe','git-zsh.pdb','sudo.exe','sudo.pdb')) {
        $path=Join-Path (Join-Path $Stage 'payload') $name
        New-Item -ItemType Directory -Force -Path (Split-Path $path -Parent) | Out-Null
        [IO.File]::WriteAllText($path,'new '+$name)
        $files += @{Name=$name;Hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash}
    }
    @{Target=$Target;Version='1.0.99.999';Files=$files}|ConvertTo-Json -Depth 4|Set-Content (Join-Path $Stage 'manifest.json') -Encoding UTF8
}
$root=Join-Path $env:TEMP ('Guake-Update-Test-'+[guid]::NewGuid().ToString())
$stage=Join-Path $root 'stage'
$target=Join-Path $root 'target'
New-Item -ItemType Directory -Force -Path $stage,$target|Out-Null
$cache=$null
try {
    switch($Scenario) {
        Metadata {
            $tag='guake-windows-v1.0.10.11'
            $release=[pscustomobject]@{tag_name=$tag;draft=$false;prerelease=$false;assets=@([pscustomobject]@{name='guake-1.0.10.11-Win64.zip';state='uploaded';size=100;digest=('sha256:' + ('a'*64));browser_download_url="https://github.com/dj-mafiozo/guake-windows/releases/download/$tag/guake-1.0.10.11-Win64.zip"})}
            Assert-Update ((Get-GuakeReleasePackage $release '1.0.9.999').Version -eq '1.0.10.11') 'Porównanie numeryczne wersji.'
            Assert-Update ($null -eq (Get-GuakeReleasePackage $release '1.0.10.11')) 'Nie wolno ponownie instalować tej samej wersji.'
            Assert-Update ($null -eq (Get-GuakeReleasePackage $release '1.0.11.1')) 'Nie wolno obniżać wersji.'
            $release.prerelease=$true
            Assert-Update ($null -eq (Get-GuakeReleasePackage $release '1.0.1.1')) 'Prerelease nie jest aktualizacją stabilną.'
            $release.prerelease=$false
            $release.assets[0].digest=''
            Assert-Rejected { Get-GuakeReleasePackage $release '1.0.1.1' }
            $release.assets[0].digest='sha256:'+('a'*64)
            $release.assets[0].browser_download_url='https://example.com/a.zip'
            Assert-Rejected { Get-GuakeReleasePackage $release '1.0.1.1' }
        }
        Archive {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $source=Join-Path $root 'source'
            New-Item -ItemType Directory $source|Out-Null
            $bin=Split-Path $MainExecutable -Parent
            Copy-Item -LiteralPath $MainExecutable -Destination (Join-Path $source 'guake.exe')
            Copy-Item -LiteralPath ([IO.Path]::ChangeExtension($MainExecutable,'.pdb')) -Destination (Join-Path $source 'guake.pdb')
            foreach($name in @('git-zsh.exe','git-zsh.pdb','sudo.exe','sudo.pdb')) { Copy-Item -LiteralPath (Join-Path $bin $name) -Destination (Join-Path $source $name) }
            $zip=Join-Path $root 'valid.zip'
            [IO.Compression.ZipFile]::CreateFromDirectory($source,$zip)
            $hash=(Get-FileHash $zip -Algorithm SHA256).Hash
            $version=(Get-Item $MainExecutable).VersionInfo.FileVersion
            $files=@(Expand-GuakeUpdate $zip (Join-Path $stage 'valid') $version $hash)
            Assert-Update ($files.Count -eq 6) 'Pełny zestaw EXE/PDB.'
            Assert-Rejected { Expand-GuakeUpdate $zip (Join-Path $stage 'bad-hash') $version ('0'*64) }
            Assert-Rejected { Expand-GuakeUpdate $zip (Join-Path $stage 'bad-version') '1.0.999.999' $hash }
            $evil=Join-Path $root 'evil.zip'
            $archive=[IO.Compression.ZipFile]::Open($evil,'Create')
            try { $archive.CreateEntry('../guake.ini')|Out-Null } finally {$archive.Dispose()}
            Assert-Rejected { Expand-GuakeUpdate $evil (Join-Path $stage 'evil') $version (Get-FileHash $evil -Algorithm SHA256).Hash }
            Assert-Update (!(Test-Path (Join-Path $stage 'guake.ini'))) 'Zip Slip utworzył plik.'
            Assert-Update (!(Test-GuakeUpdatePath 'guake.ini')) 'INI nie należy do aktualizacji.'
            Assert-Update (!(Test-GuakeUpdatePath 'x/../../guake.exe')) 'Obejście katalogu.'
        }
        Install {
            New-TestPayload $stage $target
            [IO.File]::WriteAllText((Join-Path $target 'guake.exe'),'old')
            [IO.File]::WriteAllText((Join-Path $target 'guake.ini'),'settings')
            [IO.File]::WriteAllText((Join-Path $target '.session.json'),'session')
            Install-GuakeUpdate $stage $target
            Assert-Update ((Get-Content (Join-Path $target 'guake.exe')) -eq 'new guake.exe') 'Brak podmiany EXE.'
            Assert-Update ((Get-Content (Join-Path $stage 'backup/guake.exe')) -eq 'old') 'Brak kopii poprzedniej wersji.'
            Assert-Update ((Get-Content (Join-Path $target 'guake.ini')) -eq 'settings') 'Zmieniono INI.'
            Assert-Update ((Get-Content (Join-Path $target '.session.json')) -eq 'session') 'Zmieniono sesję.'
            [IO.File]::WriteAllText((Join-Path $stage 'payload/sudo.exe'),'tampered')
            Assert-Rejected { Install-GuakeUpdate $stage $target }
        }
        Rollback {
            New-TestPayload $stage $target
            [IO.File]::WriteAllText((Join-Path $target 'guake.exe'),'old exe')
            [IO.File]::WriteAllText((Join-Path $target 'guake.pdb'),'old pdb')
            $locked=[IO.File]::Open((Join-Path $target 'guake.exe'),'Open','Read','Read')
            try { Assert-Rejected { Install-GuakeUpdate $stage $target } } finally {$locked.Dispose()}
            Assert-Update ((Get-Content (Join-Path $target 'guake.exe')) -eq 'old exe') 'Nie odtworzono EXE po błędzie drugiego pliku.'
            Assert-Update ((Get-Content (Join-Path $target 'guake.pdb')) -eq 'old pdb') 'Zmieniono zablokowany PDB.'
            Assert-Update (!(Test-Path (Join-Path $target 'git-zsh.exe'))) 'Nie usunięto nowego pomocnika po błędzie podmiany głównego EXE.'
            Assert-Update (!(Test-Path (Join-Path $stage 'installed.txt'))) 'Oznaczono nieudaną instalację jako ukończoną.'
        }
        Wait {
            $cache=Join-Path $env:LOCALAPPDATA ('Guake\Updates\'+[guid]::NewGuid().ToString())
            New-Item -ItemType Directory -Force $cache|Out-Null
            New-TestPayload $cache $target
            [IO.File]::WriteAllText((Join-Path $target 'guake.exe'),'old')
            $parent=Start-Process powershell.exe -ArgumentList '-NoProfile -Command Start-Sleep -Seconds 2' -PassThru -WindowStyle Hidden
            $script=Join-Path $PSScriptRoot '..\Tools\Guake-Update.ps1'
            $arguments='-NoProfile -ExecutionPolicy Bypass -File "'+$script+'" -Mode Install -StageDirectory "'+$cache+'" -TargetDirectory "'+$target+'" -ParentId '+$parent.Id
            $installer=Start-Process powershell.exe -ArgumentList $arguments -PassThru -WindowStyle Hidden
            Start-Sleep -Milliseconds 500
            Assert-Update ((Get-Content (Join-Path $target 'guake.exe')) -eq 'old') 'Instalacja ruszyła przed zakończeniem procesu.'
            Assert-Update ($installer.WaitForExit(15000)) 'Instalator nie zakończył pracy.'
            $installer.Refresh()
            Assert-Update ($installer.ExitCode -eq 0) ('Instalator zakończył się błędem: '+(Get-Content (Join-Path $cache 'update.log') -Raw -ErrorAction SilentlyContinue))
            Assert-Update ((Get-Content (Join-Path $target 'guake.exe')) -eq 'new guake.exe') 'Nie zainstalowano po zakończeniu procesu.'
            Assert-Update (Test-Path -LiteralPath (Join-Path $cache 'installed.txt')) 'Brak znacznika installed.txt.'
        }
    }
    Write-Output "UPDATE_TEST_OK:$Scenario"
} finally {
    # Usuwamy wyłącznie jawnie utworzone katalogi testowe w zweryfikowanych korzeniach.
    if ([IO.Path]::GetFullPath($root).StartsWith([IO.Path]::GetFullPath($env:TEMP)+ '\',[StringComparison]::OrdinalIgnoreCase)) { Remove-Item -LiteralPath $root -Recurse -Force }
    if ($cache -and [IO.Path]::GetFullPath($cache).StartsWith([IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'Guake\Updates'))+'\',[StringComparison]::OrdinalIgnoreCase)) { Remove-Item -LiteralPath $cache -Recurse -Force }
}
