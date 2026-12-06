param([switch]$Uninstall, [string]$GamePath = "")
# CursorBeacon installer for Windows - finds Dawn of War IV and copies the mod in.
$ErrorActionPreference = "Stop"
$Exe = "DawnOfWar4.exe"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path      # ...\CursorBeacon\files
$Pkg  = Split-Path -Parent $Here                             # ...\CursorBeacon

function Say($msg, $color = "Gray") { Write-Host $msg -ForegroundColor $color }

function Get-SteamLibraries {
    $roots = @()
    foreach ($k in "HKCU:\Software\Valve\Steam", "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam", "HKLM:\SOFTWARE\Valve\Steam") {
        try {
            $p = Get-ItemProperty -Path $k -ErrorAction Stop
            if ($p.SteamPath)   { $roots += ($p.SteamPath -replace "/", "\") }
            if ($p.InstallPath) { $roots += $p.InstallPath }
        } catch {}
    }
    $roots += "${env:ProgramFiles(x86)}\Steam", "$env:ProgramFiles\Steam"
    $libs = @()
    foreach ($r in ($roots | Select-Object -Unique)) {
        if (-not $r -or -not (Test-Path $r)) { continue }
        $libs += $r
        $vdf = Join-Path $r "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libs += ($m.Groups[1].Value -replace "\\\\", "\")
            }
        }
    }
    # also look for common library folder names at the root of every drive
    foreach ($d in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
        foreach ($n in "SteamLibrary", "Steam", "Games\Steam", "Games\SteamLibrary") {
            $p = Join-Path $d.Root $n
            if (Test-Path $p) { $libs += $p }
        }
    }
    $libs | Where-Object { Test-Path $_ } | ForEach-Object { (Resolve-Path $_).Path.TrimEnd("\") } | Select-Object -Unique
}

function Find-Game {
    foreach ($lib in Get-SteamLibraries) {
        $common = Join-Path $lib "steamapps\common"
        if (-not (Test-Path $common)) { continue }
        $hit = Get-ChildItem -Path $common -Filter $Exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.DirectoryName }
    }
    return $null
}

function Resolve-GameDir($p) {
    if (-not $p) { return $null }
    $p = $p.Trim('"')
    if (-not (Test-Path $p)) { return $null }
    if ((Test-Path $p -PathType Leaf) -and $p.EndsWith($Exe)) { return Split-Path -Parent $p }
    if (Test-Path (Join-Path $p $Exe)) { return $p }
    $hit = Get-ChildItem -Path $p -Filter $Exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { return $hit.DirectoryName }
    return $null
}

function Pick-Folder {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Couldn't find Dawn of War IV automatically. Select its install folder (the one with $Exe)."
    if ($dlg.ShowDialog() -eq "OK") { return Resolve-GameDir $dlg.SelectedPath }
    return $null
}

function Is-OurDll($path) {
    $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path))
    return $text.Contains("CursorBeacon")
}

Say ""
Say "  CursorBeacon for Dawn of War IV" "Cyan"
Say "  -------------------------------" "Cyan"

$game = Resolve-GameDir $GamePath
if (-not $game) { $game = Find-Game }
if (-not $game) { $game = Pick-Folder }
if (-not $game) { Say "  Dawn of War IV not found - nothing changed." "Red"; exit 1 }
Say "  Game folder: $game"

if (Get-Process -Name "DawnOfWar4" -ErrorAction SilentlyContinue) {
    Say "  Please close Dawn of War IV first, then run this again." "Yellow"; exit 1
}

$dll  = Join-Path $game "version.dll"
$mdir = Join-Path $game "CursorBeacon"

if ($Uninstall) {
    if ((Test-Path $dll) -and (Is-OurDll $dll)) { Remove-Item $dll -Force }
    Remove-Item $mdir -Recurse -Force -ErrorAction SilentlyContinue
    Say "  Uninstalled." "Green"; exit 0
}

if ((Test-Path $dll) -and -not (Is-OurDll $dll)) {
    Say "  The game folder already has a version.dll from another mod." "Red"
    Say "  Remove that mod first, or the two will clash. Nothing changed." "Red"; exit 1
}

try { Copy-Item (Join-Path $Here "version.dll") $dll -Force }
catch {
    Say "  Couldn't write to the game folder: $($_.Exception.Message)" "Red"
    Say "  Right-click 'Install - Windows.bat' and choose 'Run as administrator'." "Yellow"; exit 1
}
New-Item -ItemType Directory -Force -Path $mdir | Out-Null
$ini = Join-Path $mdir "CursorBeacon.ini"
if (Test-Path $ini) { Say "  Kept your existing CursorBeacon.ini" }
else { Copy-Item (Join-Path $Pkg "CursorBeacon.ini") $ini }

Say ""
Say "  Installed! Start the game as usual." "Green"
Say "  Settings: $ini"
Say "  Change Color= in that file to any colour (e.g. #00FF66), then restart the game."
exit 0
