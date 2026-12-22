# =============================================================================
#  Fallout 4 co-op on one PC: F4Multiplayer + Sandboxie + ProtoInput Focus hook
#  Tested with: Fallout 4 1.11.240, F4SE 0.7.9, Address Library 1.11.240,
#               F4Multiplayer 0.32.1, Sandboxie-Plus 1.19.x, Windows 10.
#
#  HOW IT WORKS
#    Player 1 (host)   : normal process, its own Documents/AppData (Player1Root).
#                        After the mod logs "Game data ready" the Focus hook from
#                        ProtoInput is injected into the host process only
#                        (RemoteLoadLibraryInjectRuntime + SetupState + InstallHook).
#    Player 2 (joiner) : started inside Sandboxie (/box:<SandboxName>), its own
#                        Documents/AppData (Player2Root) and the game path in the sandbox.
#    F4Multiplayer.ini : rewritten for each player just before its launch:
#                        host    -> sTransport=enet, bHost=true
#                        joiner  -> bHost=false, sServerAddress=127.0.0.1:7779
#
#  BEFORE FIRST RUN
#    - Install F4SE 0.7.9 + Address Library + F4Multiplayer 0.32.1 (see README.md).
#    - Run the game once through f4se_loader.exe so F4Multiplayer.ini exists.
#    - Install Sandboxie-Plus and make sure the sandbox exists (DefaultBox is fine).
#    - Put this script next to ProtoInputLoader64.dll / ProtoInputHooks64.dll
#      (they come with Nucleus Co-op) or set ProtoDir below.
#    - Edit $Cfg to your paths and screen layout.
# =============================================================================

$ErrorActionPreference = 'Stop'

# ------------------------------- SETTINGS ------------------------------------
$Cfg = @{
    GamePath      = 'C:\Games\Fallout 4'   # folder with Fallout4.exe and f4se_loader.exe
    Player1Root   = 'C:\Users\You\NucleusCoop\Player1'                  # host's USERPROFILE (Documents/AppData live here)
    Player2Root   = 'C:\Users\You\NucleusCoop\Player2'                  # joiner's USERPROFILE
    SandboxName   = 'DefaultBox'                                          # Sandboxie sandbox for the joiner
    ProtoDir      = 'C:\NucleusCo-op'                                    # folder with ProtoInputLoader64.dll (from Nucleus Co-op)
    SbieStart     = 'C:\Program Files\Sandboxie-Plus\Start.exe'
    HostName      = 'Host'                                                # sPlayerName for the host
    JoinName      = 'Player2'                                             # sPlayerName for the joiner
    # window of the host (pixels, top-left corner). Primary monitor in the tested setup:
    HostW = 1536; HostH = 864; HostX = 0;     HostY = 0
    # window of the joiner. Second monitor to the left of the primary:
    JoinW = 1280; JoinH = 720; JoinX = -1536; JoinY = 0
}
# ------------------------------------------------------------------------------

$userProfile0 = $env:USERPROFILE
$userName = Split-Path $userProfile0 -Leaf

$game = $Cfg.GamePath
$loader = Join-Path $game 'f4se_loader.exe'
$ini = Join-Path $game 'Data\F4SE\Plugins\F4Multiplayer.ini'
$p1 = $Cfg.Player1Root.TrimEnd('\')
$p2 = $Cfg.Player2Root.TrimEnd('\')
$folders = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$log1 = Join-Path $p1 'Documents\My Games\Fallout4\F4SE\F4Multiplayer.log'

# Sandboxie stores the joiner's redirected files under C:\Sandbox\<user>\<box>\user\current\<path relative to %USERPROFILE%>
$rel2 = $p2
if ($rel2.StartsWith($userProfile0, [System.StringComparison]::OrdinalIgnoreCase)) { $rel2 = $rel2.Substring($userProfile0.Length).TrimStart('\') }
$sbxCurrent = Join-Path "C:\Sandbox\$userName\$($Cfg.SandboxName)" 'user\current'
$log2 = Join-Path $sbxCurrent ($rel2 + '\Documents\My Games\Fallout4\F4SE\F4Multiplayer.log')

# --- ProtoInput injection API (the same calls Nucleus' ProtoInputLauncher makes) ---
$protoCode = @'
using System;
using System.Runtime.InteropServices;
public static class ProtoAuto
{
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    public static extern bool SetDllDirectory(string path);

    [DllImport("ProtoInputLoader64.dll", CharSet = CharSet.Unicode, CallingConvention = CallingConvention.Cdecl)]
    public static extern uint RemoteLoadLibraryInjectRuntime(uint pid, string dllFolderPath);

    [DllImport("ProtoInputLoader64.dll", CharSet = CharSet.Unicode, CallingConvention = CallingConvention.Cdecl)]
    public static extern void SetupState(uint instanceHandle, int instanceIndex);

    [DllImport("ProtoInputLoader64.dll", CharSet = CharSet.Unicode, CallingConvention = CallingConvention.Cdecl)]
    public static extern void InstallHook(uint instanceHandle, uint hookID);

    public static uint InjectFocus(uint pid, string folder)
    {
        SetDllDirectory(folder);
        uint h = RemoteLoadLibraryInjectRuntime(pid, folder);
        if (h == 0) return 0;
        SetupState(h, 1);
        InstallHook(h, 10); // ProtoHookIDs.FocusHooksHookID
        return h;
    }
}
'@

function Fail([string]$msg) {
    Write-Host ''
    Write-Host "ERROR: $msg" -ForegroundColor Red
    Start-Sleep -Seconds 30
    exit 1
}

function Set-F4mpIni([string]$key, [string]$value) {
    $text = [System.IO.File]::ReadAllText($ini)
    $re = '(?m)^\s*' + [regex]::Escape($key) + '\s*=.*$'
    if ([regex]::IsMatch($text, $re)) {
        $text = [regex]::Replace($text, $re, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) "$key = $value" })
    } else {
        $text = $text.TrimEnd() + "`r`n$key = $value`r`n"
    }
    [System.IO.File]::WriteAllText($ini, $text)
}

function Set-PlayerEnv([string]$root) {
    $env:USERPROFILE  = $root
    $env:HOMEPATH     = $root.Substring(2)   # "\Users\Name\NucleusCoop\PlayerX"
    $env:APPDATA      = Join-Path $root 'AppData\Roaming'
    $env:LOCALAPPDATA = Join-Path $root 'AppData\Local'
}

function Set-Personal([string]$documents) {
    Set-ItemProperty -Path $folders -Name Personal -Value $documents -Type ExpandString
}

# Sets (or adds) key=value inside [section] of a text INI file.
function Set-IniKey([string]$path, [string]$section, [string]$key, [string]$value) {
    if (-not (Test-Path -LiteralPath $path)) { return }
    $lines = [System.Collections.Generic.List[string]]([System.IO.File]::ReadAllLines($path))
    $inSection = $false
    $found = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i].Trim()
        if ($l -match '^\[(.+)\]$') { $inSection = ($Matches[1] -eq $section); continue }
        if ($inSection -and $l -match ('^' + [regex]::Escape($key) + '\s*=')) { $lines[$i] = "$key=$value"; $found = $true; break }
    }
    if (-not $found) {
        $idx = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq "[$section]") { $idx = $i; break } }
        if ($idx -ge 0) { $lines.Insert($idx + 1, "$key=$value") }
        else { $lines.Add("[$section]"); $lines.Add("$key=$value") }
    }
    [System.IO.File]::WriteAllLines($path, $lines)
}

# Creates the player's Documents\My Games\Fallout4 from the real Documents (first run only)
# and writes the window size / position for it.
function Initialize-Profile([string]$root, [int]$w, [int]$h, [int]$x, [int]$y) {
    $doc = Join-Path $root 'Documents\My Games\Fallout4'
    if (-not (Test-Path -LiteralPath $doc)) {
        $src = Join-Path $userProfile0 'Documents\My Games\Fallout4'
        if (-not (Test-Path -LiteralPath $src)) { Fail "No Fallout 4 documents found at $src - run the game once through f4se_loader.exe first." }
        New-Item -ItemType Directory -Force -Path (Split-Path $doc) | Out-Null
        Copy-Item -LiteralPath $src -Destination $doc -Recurse -Force
        Write-Host "Created profile documents: $doc"
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'AppData\Roaming'), (Join-Path $root 'AppData\Local'), (Join-Path $doc 'Saves') | Out-Null

    $pf = Join-Path $doc 'Fallout4Prefs.ini'
    if (Test-Path -LiteralPath $pf) {
        $t = [System.IO.File]::ReadAllText($pf)
        $t = $t -replace '(?m)^iSize W=.*$', "iSize W=$w" -replace '(?m)^iSize H=.*$', "iSize H=$h"
        [System.IO.File]::WriteAllText($pf, $t)
    }
    $cf = Join-Path $doc 'Fallout4Custom.ini'
    if (Test-Path -LiteralPath $cf) {
        $t = [System.IO.File]::ReadAllText($cf)
        if ($t -match '(?m)^iLocation X=') { $t = $t -replace '(?m)^iLocation X=.*$', "iLocation X=$x" }
        else { $t = $t.TrimEnd() + "`r`niLocation X=$x`r`n" }
        if ($t -match '(?m)^iLocation Y=') { $t = $t -replace '(?m)^iLocation Y=.*$', "iLocation Y=$y" }
        else { $t = $t.TrimEnd() + "`r`niLocation Y=$y`r`n" }
        [System.IO.File]::WriteAllText($cf, $t)
    } else {
        [System.IO.File]::WriteAllText($cf, "[Display]`r`niLocation X=$x`r`niLocation Y=$y`r`n")
    }
    Set-IniKey (Join-Path $doc 'Fallout4.ini') 'General' 'bAlwaysActive' '1'
}

function Wait-GameDataReady([string]$logPath, [datetime]$since, [int]$timeoutSec) {
    $deadline = (Get-Date).AddSeconds($timeoutSec)
    $seen = $false
    while ((Get-Date) -lt $deadline) {
        $alive = @(Get-Process -Name Fallout4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited })
        if ($alive.Count -gt 0) { $seen = $true }
        elseif ($seen) { return $false }
        if ((Test-Path -LiteralPath $logPath) -and
            ((Get-Item -LiteralPath $logPath).LastWriteTime -gt $since) -and
            (Select-String -LiteralPath $logPath -SimpleMatch 'Game data ready' -Quiet)) { return $true }
        Start-Sleep -Seconds 2
    }
    return $false
}

# --- checks -----------------------------------------------------------------
if (@(Get-Process -Name Fallout4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }).Count -gt 0) {
    Fail 'Fallout 4 is already running. Close both instances first.'
}
if (-not (Test-Path -LiteralPath $loader))  { Fail "f4se_loader.exe not found: $loader" }
if (-not (Test-Path -LiteralPath $ini))     { Fail "F4Multiplayer.ini not found: $ini (run the game once through f4se_loader.exe)" }
if (-not (Test-Path -LiteralPath $Cfg.SbieStart)) { Fail "Sandboxie Start.exe not found: $($Cfg.SbieStart)" }
if (-not (Get-Service -Name SbieSvc -ErrorAction SilentlyContinue)) { Fail 'Sandboxie service (SbieSvc) is not installed.' }
Start-Service -Name SbieSvc -ErrorAction SilentlyContinue

Initialize-Profile $p1 $Cfg.HostW $Cfg.HostH $Cfg.HostX $Cfg.HostY
Initialize-Profile $p2 $Cfg.JoinW $Cfg.JoinH $Cfg.JoinX $Cfg.JoinY

try { Add-Type -TypeDefinition $protoCode -ErrorAction Stop } catch { Write-Host "ProtoInput wrapper not loaded: $($_.Exception.Message)" -ForegroundColor Yellow }

Write-Host 'Fallout 4 co-op: launching host...'

# --- host (Player 1) ---------------------------------------------------------
Set-F4mpIni 'sTransport'     'enet'
Set-F4mpIni 'bHost'          'true'
Set-F4mpIni 'sServerAddress' ''
Set-F4mpIni 'sPlayerName'    $Cfg.HostName
Set-F4mpIni 'iPort'          '7779'
Set-F4mpIni 'iMaxPlayers'    '2'
Set-F4mpIni 'sPassword'      ''

Set-Personal (Join-Path $p1 'Documents')
Set-PlayerEnv $p1

$tHost = Get-Date
Start-Process -FilePath $loader -WorkingDirectory $game
if (-not (Wait-GameDataReady $log1 $tHost 180)) { Fail 'Host did not reach Game data ready (see F4Multiplayer.log).' }
$hostPid = (@(Get-Process -Name Fallout4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }) | Sort-Object StartTime | Select-Object -First 1).Id
Write-Host "Host is ready (pid $hostPid)."

# --- Focus hook into the host only (the joiner inside Sandboxie crashes if injected) ---
try {
    $pi = [ProtoAuto]::InjectFocus([uint32]$hostPid, ($Cfg.ProtoDir.TrimEnd('\') + '\'))
    if ($pi -ne 0) { Write-Host "ProtoInput Focus hook injected into host pid $hostPid (handle $pi)." }
    else { Write-Host 'WARNING: ProtoInput injection returned 0 - is ProtoInputLoader64.dll in ProtoDir?' -ForegroundColor Yellow }
} catch { Write-Host "WARNING: ProtoInput injection failed: $($_.Exception.Message)" -ForegroundColor Yellow }

Write-Host 'Launching joiner in Sandboxie...'

# --- joiner (Player 2, inside Sandboxie) -------------------------------------
Set-F4mpIni 'bHost'          'false'
Set-F4mpIni 'sServerAddress' '127.0.0.1:7779'
Set-F4mpIni 'sPlayerName'    $Cfg.JoinName

Set-Personal (Join-Path $p2 'Documents')
Set-PlayerEnv $p2

$tJoin = Get-Date
Start-Process -FilePath $Cfg.SbieStart -ArgumentList ('/box:' + $Cfg.SandboxName), ('"' + $loader + '"') -WorkingDirectory $game
if (-not (Wait-GameDataReady $log2 $tJoin 180)) { Fail "Joiner did not reach Game data ready (see $log2)." }
$joiners = @(Get-Process -Name Fallout4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }) | Sort-Object StartTime
$joinPid = ($joiners | Select-Object -Last 1).Id

Write-Host ''
Write-Host 'Both instances are ready.' -ForegroundColor Green
Write-Host "  Host   pid $hostPid  - $($Cfg.HostW)x$($Cfg.HostH) at $($Cfg.HostX),$($Cfg.HostY), Focus hook injected, hosting UDP 7779"
Write-Host "  Joiner pid $joinPid  - $($Cfg.JoinW)x$($Cfg.JoinH) at $($Cfg.JoinX),$($Cfg.JoinY), joins 127.0.0.1:7779"
Write-Host 'Load a save in both windows; host: F1 -> Host controls -> Let in.'
Start-Sleep -Seconds 20
