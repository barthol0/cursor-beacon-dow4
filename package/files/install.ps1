param([switch]$Uninstall, [string]$GamePath = "", [ValidateSet("", "standalone", "mcm")][string]$Edition = "")
# CursorBeacon installer for Windows - finds Dawn of War IV and copies the mod in.
# Made by barthol0 - https://bartholo.io - MIT License.
# Two editions; installing one removes the other:
#   standalone  version.dll + CursorBeacon\CursorBeacon.ini in the game folder
#   mcm         BepInEx\plugins\CursorBeacon\ + its auto-updater in BepInEx\patchers\CursorBeacon\
#               (needs the BepInEx IL2CPP pack + DoW4 MCM)
# Asks which one unless -Edition standalone|mcm is given.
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
    $libs = @(Get-SteamLibraries)
    # Fast: Steam's small appmanifest files name the game's folder, so only that folder is searched.
    foreach ($lib in $libs) {
        foreach ($acf in (Get-ChildItem -Path (Join-Path $lib "steamapps") -Filter "appmanifest_*.acf" -ErrorAction SilentlyContinue)) {
            $text = Get-Content $acf.FullName -Raw -ErrorAction SilentlyContinue
            if (-not $text -or $text -notmatch '"name"\s+"[^"]*Dawn of War (IV|4)') { continue }
            if ($text -notmatch '"installdir"\s+"([^"]+)"') { continue }
            $dir = Join-Path $lib "steamapps\common\$($Matches[1])"
            if (-not (Test-Path $dir)) { continue }
            $hit = Get-ChildItem -Path $dir -Filter $Exe -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($hit) { return $hit.DirectoryName }
        }
    }
    # Slow fallback: search every game folder.
    foreach ($lib in $libs) {
        $common = Join-Path $lib "steamapps\common"
        if (-not (Test-Path $common)) { continue }
        $hit = Get-ChildItem -Path $common -Filter $Exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.DirectoryName }
    }
    return $null
}

# One key, no Enter needed; $default after $seconds. Falls back to a normal prompt when the
# input isn't a console (e.g. piped).
function Read-Key($prompt, $default, $seconds) {
    Write-Host -NoNewline $prompt
    try {
        $end = (Get-Date).AddSeconds($seconds)
        while ((Get-Date) -lt $end) {
            if ([Console]::KeyAvailable) {
                $k = [Console]::ReadKey($true)
                if ($k.Key -eq "Enter") { break }
                Write-Host $k.KeyChar
                return [string]$k.KeyChar
            }
            Start-Sleep -Milliseconds 50
        }
        Write-Host $default
        return $default
    } catch {
        $ans = Read-Host
        if ($ans) { return $ans.Trim() } else { return $default }
    }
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
Say "  by barthol0 - https://bartholo.io"

$game = Resolve-GameDir $GamePath
if (-not $game) { $game = Find-Game }
if (-not $game) { $game = Pick-Folder }
if (-not $game) { Say "  Dawn of War IV not found - nothing changed." "Red"; exit 1 }
Say "  Game folder: $game"

if (Get-Process -Name "DawnOfWar4" -ErrorAction SilentlyContinue) {
    Say "  Please close Dawn of War IV first, then run this again." "Yellow"; exit 1
}

$dll     = Join-Path $game "version.dll"
$mdir    = Join-Path $game "CursorBeacon"
$plugins  = Join-Path $game "BepInEx\plugins\CursorBeacon"
$patchers = Join-Path $game "BepInEx\patchers\CursorBeacon"     # the MCM edition's auto-updater
$mcmSrc   = Join-Path $Here "mcm"                                # holds BepInEx\plugins|patchers\CursorBeacon
$hasBepInEx = (Test-Path (Join-Path $game "winhttp.dll")) -and (Test-Path (Join-Path $game "BepInEx\core"))

function Remove-Standalone([switch]$KeepIni) {
    $had = (Test-Path $dll) -and (Is-OurDll $dll)
    if ($had) { Remove-Item $dll -Force }
    if ($KeepIni) { Remove-Item (Join-Path $mdir "CursorBeacon.log") -Force -ErrorAction SilentlyContinue }
    else { Remove-Item $mdir -Recurse -Force -ErrorAction SilentlyContinue }
    return $had
}

function Remove-Mcm {
    $had = $false
    foreach ($d in $plugins, $patchers) {
        if (Test-Path $d) { Remove-Item $d -Recurse -Force; $had = $true }
    }
    return $had
}

if ($Uninstall) {
    if (Remove-Standalone) { Say "  Removed the standalone edition." }
    if (Remove-Mcm) { Say "  Removed the MCM edition. (Its settings stay in BepInEx\config\com.barthol0.cursorbeacon.cfg.)" }
    Say "  Uninstalled." "Green"; exit 0
}

if (-not $Edition -and -not $hasBepInEx) {
    # MCM can't work without BepInEx, so there's nothing to ask.
    $Edition = "standalone"
    Say "  BepInEx isn't installed, so installing the standalone edition."
    Say "  (For in-game settings later: install BepInEx + DoW4 MCM, then run this again.)"
} elseif (-not $Edition) {
    Say ""
    Say "  BepInEx found. Which edition do you want?"
    Say "    1) Standalone - settings in CursorBeacon.ini, restart the game after a change."
    Say "    2) MCM        - settings in the game (MODS > CursorBeacon), applied live,"
    Say "                    updates itself. Needs DoW4 MCM."
    $ans = Read-Key "  Press 1 or 2 (MCM in 10 s): " "2" 10
    switch -Regex ($ans) {
        '^(1|s|standalone)$' { $Edition = "standalone" }
        '^(2|m|mcm)$'        { $Edition = "mcm" }
        default { Say "  Not 1 or 2. Nothing changed." "Red"; exit 1 }
    }
}
Say ""
Say "  Installing the $(if ($Edition -eq "mcm") { "MCM" } else { "standalone" }) edition" "Cyan"

function Copy-Failed($e) {
    Say "  Couldn't write to the game folder: $($e.Exception.Message)" "Red"
    Say "  Right-click 'Install - Windows.bat' and choose 'Run as administrator'." "Yellow"; exit 1
}

if ($Edition -eq "mcm") {
    if (-not $hasBepInEx) {
        Say "  BepInEx isn't installed in this game folder." "Yellow"
        Say "  The MCM edition is a BepInEx plugin. Install the Dawn of War IV BepInEx IL2CPP"
        Say "  pack (6.0.0-be.793) and DoW4 MCM first, start the game once, then run this again:"
        Say "    https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32"
        Say "  Or run this again and choose the standalone edition, which needs nothing."
        Say "  Nothing changed." "Red"; exit 1
    }
    try {
        foreach ($d in "plugins", "patchers") {
            $src = Join-Path $mcmSrc "BepInEx\$d\CursorBeacon"
            if (-not (Test-Path $src)) { continue }
            $dst = Join-Path $game "BepInEx\$d\CursorBeacon"
            New-Item -ItemType Directory -Force -Path $dst | Out-Null
            Copy-Item (Join-Path $src "*") $dst -Recurse -Force
        }
    } catch { Copy-Failed $_ }
    Say "  Plugin copied to BepInEx\plugins\CursorBeacon, auto-updater to BepInEx\patchers\CursorBeacon." "Green"
    if (Remove-Standalone -KeepIni) {
        Say "  Removed the standalone edition (your CursorBeacon.ini is kept, in case you switch back)."
    }
    Say ""
    Say "  Installed! Start the game, open MODS in the main menu and pick CursorBeacon." "Green"
    Say "  Settings: MODS > CursorBeacon in the game (needs DoW4 MCM),"
    Say "  or BepInEx\config\com.barthol0.cursorbeacon.cfg"
    exit 0
}

if ((Test-Path $dll) -and -not (Is-OurDll $dll)) {
    Say "  The game folder already has a version.dll from another mod." "Red"
    Say "  Remove that mod first, or the two will clash. Nothing changed." "Red"; exit 1
}

try { Copy-Item (Join-Path $Here "version.dll") $dll -Force } catch { Copy-Failed $_ }
New-Item -ItemType Directory -Force -Path $mdir | Out-Null
$ini = Join-Path $mdir "CursorBeacon.ini"
if (Test-Path $ini) { Say "  Kept your existing CursorBeacon.ini" }
else { Copy-Item (Join-Path $Pkg "CursorBeacon.ini") $ini }
if (Remove-Mcm) { Say "  Removed the MCM edition (BepInEx\plugins and patchers\CursorBeacon)." }

Say ""
Say "  Installed! Start the game as usual." "Green"
Say "  Settings: $ini"
Say "  Change Color= in that file to any colour (e.g. #00FF66), then restart the game."
exit 0
