# Fallout 4 — co-op / split screen on one PC: F4Multiplayer + Sandboxie + ProtoInput Focus

[Русский](README.md) | **English**

A way to run **two instances of Fallout 4 on one computer** with the
[F4Multiplayer](https://github.com/Jolley71717/F4Multiplayer) 0.32.1 mod (co-op over
UDP `127.0.0.1:7779`). Nucleus Co-op is not needed (only its ProtoInput files are used).

Tested on: Windows 10, Fallout 4 **1.11.240**, F4SE 0.7.9, Address Library 1.11.240,
F4Multiplayer 0.32.1, Sandboxie-Plus 1.19.2, two monitors
(1536×864 primary + 1280×720 secondary).

---

## Screenshot

![Fallout 4 co-op on one PC — two windows, horizontal split](docs/screenshot-horizontal-split.png)

*Horizontal split: two Fallout 4 windows on one screen (1536×432 each).*

## Diagram

![How it works: the host is a normal process with the Focus hook, the joiner runs in Sandboxie, linked by UDP 127.0.0.1:7779](docs/architecture.svg)

## 1. What you need to install

1. **Fallout 4 1.11.240** — exactly this version: the mod checks the game version on start-up.
2. **[F4SE 0.7.9](https://www.nexusmods.com/fallout4/mods/42147)** (runtime 1.11.240):
   from the archive copy `f4se_loader.exe`, `f4se_1_11_240.dll`, `CustomControlMap.txt`
   and the `Data\Scripts` folder into the game folder (`Data` merged).
3. **[Address Library for F4SE Plugins](https://www.nexusmods.com/fallout4/mods/47327)**
   — the 1.11.240 file (not All-in-One): `version-1-11-240-0.bin` →
   `Data\F4SE\Plugins\`.
4. **[F4Multiplayer 0.32.1](https://github.com/Jolley71717/F4Multiplayer/releases)** —
   `F4Multiplayer-0.32.1.zip`: the `F4SE`, `Interface`, `F4Multiplayer` folders from the archive →
   into `Data\` (you get `Data\F4SE\Plugins\F4Multiplayer.dll`, `Data\Interface\F4Multiplayer\MPMenu.swf`,
   `Data\F4Multiplayer\F4MPServer.exe`, etc.).
5. **[Sandboxie-Plus](https://github.com/sandboxie-plus/Sandboxie/releases)** — install it.
   The `DefaultBox` sandbox is created automatically.
6. **ProtoInput** — only its DLLs are needed (they ship with Nucleus Co-op): `ProtoInputLoader64.dll`,
   `ProtoInputHooks64.dll` and the neighbouring `ProtoInput*.dll/exe`. Download
   [Nucleus Co-op](https://github.com/SplitScreen-Me/splitscreenme-nucleus/releases), unpack it
   and set `ProtoDir` to that folder; you do **not** need to use the Nucleus UI.
   (ProtoInput sources: https://github.com/SplitScreen-Me/splitscreenme-protoInput)
7. **Run the game once through `f4se_loader.exe`** so that
   `Data\F4SE\Plugins\F4Multiplayer.ini` and `Documents\My Games\Fallout4\Fallout4Prefs.ini` exist.
   `Documents\My Games\Fallout4\F4SE\F4Multiplayer.log` should contain the lines
   `Startup: Fallout 4 1.11.240`, `Startup: F4SE 0.7.9`,
   `Startup: Address Library: version-1-11-240-0.bin found`.

## 2. Configuring the script

Open `Start-Fallout4Coop.ps1`, the `$Cfg` block at the top:

| Field | Meaning | Example |
|---|---|---|
| `GamePath` | folder with `Fallout4.exe` and `f4se_loader.exe` | `C:\Games\Fallout 4` |
| `Player1Root` | host's "home folder" (Documents/AppData) | `C:\Users\You\NucleusCoop\Player1` |
| `Player2Root` | the same for the joiner | `C:\Users\You\NucleusCoop\Player2` |
| `SandboxName` | Sandboxie sandbox for the joiner | `DefaultBox` |
| `ProtoDir` | folder containing `ProtoInputLoader64.dll` | `C:\Nucleus-Co-op` |
| `SbieStart` | path to Sandboxie-Plus `Start.exe` | `C:\Program Files\Sandboxie-Plus\Start.exe` |
| `HostW/H/X/Y` | host window: width, height, X, Y | `1536, 864, 0, 0` |
| `JoinW/H/X/Y` | joiner window | `1280, 720, -1536, 0` |
| `HostName`, `JoinName` | players' `sPlayerName` | `Host`, `Player2` |

- Keep `Player1Root`/`Player2Root` inside `C:\Users\<name>`: Sandboxie stores the joiner's files
  in `C:\Sandbox\<name>\<sandbox>\user\current\<path relative to the profile>`.
- Take window coordinates from Windows display settings: the primary monitor is usually `0,0`;
  a monitor standing to the left has a negative X (e.g. `-1536` or `-1920`).
- On the first run the script creates `…\Player1\Documents\My Games\Fallout4`
  and the same for Player2 (copied from your real Documents — saves included),
  writes `iSize W/H` and `iLocation X/Y` into `Fallout4Prefs.ini` / `Fallout4Custom.ini`
  and `bAlwaysActive=1` into `Fallout4.ini`.

Running: double-click the `.ps1` (or make a shortcut
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<path>\Start-Fallout4Coop.ps1"`).
The script prints its progress; wait for `Both instances are ready.`

## 3. How to play

1. Both windows are at the main menu. **Load** (or New Game) in each.
   F4Multiplayer turns networking on only when you are **in the world** (and for a new
   character — after leaving Vault 111).
2. The host (`bHost=true`) starts hosting on UDP 7779 as soon as it enters the world.
   The joiner is already pointed at `sServerAddress=127.0.0.1:7779` and connects as soon as
   it loads a save.
3. On the host: **F1 → Host controls → Let in** (the mod lets joiners in manually).
4. Mod hotkeys: **F1** — menu, **F6** — player list, **F7** — teleport to a friend,
   **F8** — ping, **F2–F4** — emotes.
5. Players have separate characters and their own saves.

## 4. What the script does (and why)

| Step | Why |
|---|---|
| `F4Multiplayer.ini` before the host starts: `sTransport=enet`, `bHost=true`, `sServerAddress=`, `sPlayerName=Host`, `iPort=7779`, `iMaxPlayers=2` | The host hosts directly over UDP, no Steam lobby |
| Redirect `HKCU\...\User Shell Folders\Personal` → `Player1\Documents` + `USERPROFILE/APPDATA/LOCALAPPDATA` | Separate `My Games\Fallout4`, saves, `Plugins.txt`, F4SE logs |
| Start `f4se_loader.exe` from `GamePath` | The host is a normal process (not sandboxed) |
| Wait for `Game data ready` in `Player1\...\F4SE\F4Multiplayer.log` | Mod loaded, window ready |
| Inject the **ProtoInput Focus hook into the host only**: `RemoteLoadLibraryInjectRuntime(pid, ProtoDir)` → `SetupState(handle,1)` → `InstallHook(handle,10)` | The host always considers its own window active (see below) |
| `F4Multiplayer.ini` for the joiner: `bHost=false`, `sServerAddress=127.0.0.1:7779`, `sPlayerName=Player2` | The joiner connects to the host |
| `Start.exe /box:<SandboxName> "<GamePath>\f4se_loader.exe"` | The second instance starts inside Sandboxie |
| Wait for `Game data ready` in `C:\Sandbox\<user>\<box>\user\current\...\F4Multiplayer.log` | Joiner ready |

### Why Sandboxie

Without a sandbox **the second Fallout 4 instance exits right after `CreationsReply`**
(before `Game data ready`) — checked with the mod disabled as well. These did not help: copying
the game to another folder, closing suspicious mutexes, turning off the Steam emulator's
lobby/overlay, renaming the window title. Inside Sandboxie `DefaultBox` the second instance
stays alive. You cannot inject ProtoInput into a process **inside** Sandboxie — it crashes;
that is why the host runs without the sandbox.

### Why the Focus hook only in the host

With `bRunInBackground=true`, `F4Multiplayer` itself disables input for a window that is not
in the foreground (`InputGate`: `pollingEnabled=false`). Windows gives the foreground to only one
window. ProtoInput's Focus hook replaces `GetForegroundWindow`/`GetActiveWindow` inside the
process and makes it think it is in the foreground — the host stays "active" all the time.
The joiner (no hook) gets input when its window is actually focused (click it).
Because the host keeps believing it is active, both windows react to input at the same time —
keep that in mind (one keyboard/mouse for two players is not the tested scenario with separate
devices; ProtoInput can separate devices too, but that is not configured here).

### Windows

Fallout 4's (borderless) window size and position come from `Fallout4Prefs.ini`
(`iSize W/H`, `bFull Screen=0`, `bBorderless=1`) and `Fallout4Custom.ini` (`iLocation X/Y`).
The script writes them into the profiles on start.

## 5. Troubleshooting

| Symptom | What to do |
|---|---|
| `ERROR: Host did not reach Game data ready` | Read `Player1\Documents\My Games\Fallout4\F4SE\F4Multiplayer.log` — the mod complains about the game version / Address Library / F4SE; make sure all files from section 1 are in place |
| `ERROR: Joiner did not reach Game data ready` | Read the log in `C:\Sandbox\<user>\<box>\user\current\...\F4SE\F4Multiplayer.log`; check that the sandbox exists (`Sandboxie-Plus` → Sandboxes) |
| The second instance exits although the sandbox exists | Make sure the second one is started through `Start.exe /box:...` (not just f4se_loader); check the sandbox in Sandboxie-Plus |
| One of the windows gets no input | The host must have the Focus hook (script console: `ProtoInput Focus hook injected...`). For the joiner — click its window. Do not inject again via ProtoInputHost |
| A Fallout 4 process hangs (HasExited=True but it is still in the process list) | Reboot the PC: such a "zombie" cannot be killed and blocks a new launch |
| No `F4Multiplayer.ini` | Run the game once through `f4se_loader.exe` |
| It does not connect | On the host F1 → Host controls → Let in; make sure both loaded a save and are in the world |

## 6. Limitations

- Only Fallout 4 **1.11.240** + F4SE **0.7.9** + Address Library **1.11.240** + F4Multiplayer **0.32.1**.
  Game/mod updates break the combination.
- Verified on Fallout 4 1.11.240 under Windows 10; not tested with a Steam licence (the Steam
  version may behave differently: Steam client, Family Sharing, etc.).
- Administrator rights are needed to install Sandboxie (its driver), and two monitors/desktops
  for separate windows.
- The Focus hook gives the host "permanent focus" — this is not full input separation
  (two keyboards/mice are configured separately in ProtoInput).
- Mod files (F4SE, Address Library, F4Multiplayer, Sandboxie, Nucleus/ProtoInput) are not
  included — only this guide and the script.

## 7. Credits

- **F4Multiplayer** — Jolley71717 and contributors (GPL-3.0): https://github.com/Jolley71717/F4Multiplayer
- **F4SE** — ianpatt, behippo, purplelunchbox: https://f4se.silverlock.org/
- **Address Library for F4SE Plugins** — meh321 (Nexus 47327)
- **Sandboxie-Plus** — David Xanatos / xanasoft: https://github.com/sandboxie-plus/Sandboxie
- **ProtoInput** — Ilyaki, SplitScreen.Me: https://github.com/SplitScreen-Me/splitscreenme-protoInput
- Nucleus Co-op: https://github.com/SplitScreen-Me/splitscreenme-nucleus

## License

The text and the script are MIT (see `LICENSE`). Third-party components (F4SE, Address Library,
F4Multiplayer, Sandboxie-Plus, ProtoInput) are under their own licenses.
