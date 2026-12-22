# Fallout 4 — кооп / split screen на одном ПК: F4Multiplayer + Sandboxie + ProtoInput Focus

[Русский](README.md) | [English](README.en.md)


Метод запуска **двух экземпляров Fallout 4 на одном компьютере** с модом
[F4Multiplayer](https://github.com/Jolley71717/F4Multiplayer) 0.32.1 (кооп ←→ через
UDP `127.0.0.1:7779`). Nucleus Co-op не нужен (от него берутся только файлы ProtoInput).

Проверено на: Windows 10, Fallout 4 **1.11.240**, F4SE 0.7.9,
Address Library 1.11.240, F4Multiplayer 0.32.1, Sandboxie-Plus 1.19.2, два монитора
(1536×864 основной + 1280×720 второй).

---

## Скриншот

![Fallout 4 кооп на одном ПК — два окна, горизонтальный split](docs/screenshot-horizontal-split.png)

*Горизонтальный split: два окна Fallout 4 на одном экране (по 1536×432).*

## Схема

![Как работает метод: хост в обычном процессе с Focus-хуком, joiner в Sandboxie, связь по UDP 127.0.0.1:7779](docs/architecture.svg)

## 1. Что нужно установить

1. **Fallout 4 1.11.240** — ровно эта версия: мод проверяет версию при старте.
2. **[F4SE 0.7.9](https://www.nexusmods.com/fallout4/mods/42147)** (runtime 1.11.240):
   из архива положить `f4se_loader.exe`, `f4se_1_11_240.dll`, `CustomControlMap.txt`
   и папку `Data\Scripts` в папку игры (Data — слиянием).
3. **[Address Library for F4SE Plugins](https://www.nexusmods.com/fallout4/mods/47327)**
   — файл версии 1.11.240 (не All-in-One): `version-1-11-240-0.bin` →
   `Data\F4SE\Plugins\`.
4. **[F4Multiplayer 0.32.1](https://github.com/Jolley71717/F4Multiplayer/releases)** —
   `F4Multiplayer-0.32.1.zip`: папки `F4SE`, `Interface`, `F4Multiplayer` из архива →
   в `Data\` (получится `Data\F4SE\Plugins\F4Multiplayer.dll`, `Data\Interface\F4Multiplayer\MPMenu.swf`,
   `Data\F4Multiplayer\F4MPServer.exe` и т.д.).
5. **[Sandboxie-Plus](https://github.com/sandboxie-plus/Sandboxie/releases)** — установить.
   Песочница `DefaultBox` создаётся сама.
6. **ProtoInput** — нужны только его DLL (входят в Nucleus Co-op): `ProtoInputLoader64.dll`,
   `ProtoInputHooks64.dll` и соседние `ProtoInput*.dll/exe`. Можно скачать
   [Nucleus Co-op](https://github.com/SplitScreen-Me/splitscreenme-nucleus/releases), распаковать
   и указать путь к этой папке в `ProtoDir`; интерфейсом Nucleus пользоваться не надо.
   (Исходники ProtoInput: https://github.com/SplitScreen-Me/splitscreenme-protoInput)
7. **Один раз запустить игру через `f4se_loader.exe`**, чтобы создались
   `Data\F4SE\Plugins\F4Multiplayer.ini` и `Documents\My Games\Fallout4\Fallout4Prefs.ini`.
   В `Documents\My Games\Fallout4\F4SE\F4Multiplayer.log` должны быть строки
   `Startup: Fallout 4 1.11.240`, `Startup: F4SE 0.7.9`,
   `Startup: Address Library: version-1-11-240-0.bin found`.

## 2. Настройка скрипта

Открой `Start-Fallout4Coop.ps1`, блок `$Cfg` в начале:

| Поле | Что это | Пример |
|---|---|---|
| `GamePath` | папка с `Fallout4.exe` и `f4se_loader.exe` | `C:\Games\Fallout 4` |
| `Player1Root` | «домашняя папка» хоста (Documents/AppData) | `C:\Users\You\NucleusCoop\Player1` |
| `Player2Root` | то же для joiner'а | `C:\Users\You\NucleusCoop\Player2` |
| `SandboxName` | песочница Sandboxie для joiner'а | `DefaultBox` |
| `ProtoDir` | папка, где лежит `ProtoInputLoader64.dll` | `C:\Nucleus-Co-op` |
| `SbieStart` | путь к `Start.exe` Sandboxie-Plus | `C:\Program Files\Sandboxie-Plus\Start.exe` |
| `HostW/H/X/Y` | окно хоста: ширина, высота, X, Y | `1536, 864, 0, 0` |
| `JoinW/H/X/Y` | окно joiner'а | `1280, 720, -1536, 0` |
| `HostName`, `JoinName` | `sPlayerName` игроков | `Host`, `Player2` |

- `Player1Root`/`Player2Root` держи внутри `C:\Users\<имя>`: Sandboxie хранит файлы
  joiner'а в `C:\Sandbox\<имя>\<песочница>\user\current\<путь относительно профиля>`.
- Координаты окон бери из «Параметров экрана» Windows: основной монитор обычно `0,0`;
   второй, стоящий слева, имеет отрицательный X (например `-1536` или `-1920`).
- При первом запуске скрипт сам создаст `…\Player1\Documents\My Games\Fallout4`
  и такой же для Player2 (копией из ваших Документов — туда попадут и сейвы),
  пропишет `iSize W/H` и `iLocation X/Y` в `Fallout4Prefs.ini` / `Fallout4Custom.ini`
  и `bAlwaysActive=1` в `Fallout4.ini`.

Запуск: дважды кликнуть `.ps1` (или создать ярлык
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<путь>\Start-Fallout4Coop.ps1"`).
Скрипт печатает прогресс; ждать `Both instances are ready.`

## 3. Как играть

1. Оба окна в главном меню. **Load** (или New Game) в каждом.
   Для коопа в Fallout 4 мод включает сеть, только когда вы **в мире** (и для нового
   персонажа — после выхода из Убежища 111).
2. Хост (`bHost=true`) сам начинает хостить при входе в мир на UDP 7779.
   Joiner уже настроен на `sServerAddress=127.0.0.1:7779` и подключается, как только
   загрузит сейв.
3. На хосте: **F1 → Host controls → Let in** (мод пускает входящих вручную).
4. Горячие клавиши мода: **F1** — меню, **F6** — список игроков, **F7** — телепорт
   к другу, **F8** — пинг, **F2–F4** — эмоции.
5. Персонажи у игроков разные; у каждого свои сейвы.

## 4. Что делает скрипт (и почему так)

| Шаг | Зачем |
|---|---|
| `F4Multiplayer.ini` перед стартом хоста: `sTransport=enet`, `bHost=true`, `sServerAddress=`, `sPlayerName=Host`, `iPort=7779`, `iMaxPlayers=2` | Хост хостит напрямую по UDP, без Steam-лобби |
| Подмена `HKCU\...\User Shell Folders\Personal` → `Player1\Documents` + `USERPROFILE/APPDATA/LOCALAPPDATA` | Свои `My Games\Fallout4`, сейвы, `Plugins.txt`, логи F4SE |
| Запуск `f4se_loader.exe` из `GamePath` | Хост — обычный процесс (не в песочнице) |
| Ожидание `Game data ready` в `Player1\...\F4SE\F4Multiplayer.log` | Мод загружен, окно готово |
| Инжект **Focus-хука ProtoInput только в хост**: `RemoteLoadLibraryInjectRuntime(pid, ProtoDir)` → `SetupState(handle,1)` → `InstallHook(handle,10)` | Хост всегда считает своё окно активным (см. ниже) |
| `F4Multiplayer.ini` для joiner: `bHost=false`, `sServerAddress=127.0.0.1:7779`, `sPlayerName=Player2` | Joiner подключается к хосту |
| `Start.exe /box:<SandboxName> "<GamePath>\f4se_loader.exe"` | Второй экземпляр запускается в Sandboxie |
| Ожидание `Game data ready` в `C:\Sandbox\<user>\<box>\user\current\...\F4Multiplayer.log` | Joiner готов |

### Почему Sandboxie

Без песочницы **второй экземпляр Fallout 4 выходит сразу после `CreationsReply`**
(до `Game data ready`) — проверено и с отключённым модом. Не помогли: копия игры в
другую папку, закрытие подозрительных Mutex, отключение lobby/overlay эмулятора Steam,
переименование заголовка окна. В Sandboxie `DefaultBox` второй экземпляр живёт.
Инжектить ProtoInput в процесс **внутри** Sandboxie нельзя — он от этого вылетает,
поэтому хост запускается без песочницы.

### Почему Focus-хук только у хоста

`F4Multiplayer` при `bRunInBackground=true` сам выключает ввод окну, которое не в
фокусе (`InputGate`: `pollingEnabled=false`). Windows отдаёт foreground только одному
окну. Focus-хук ProtoInput подменяет в процессе `GetForegroundWindow`/`GetActiveWindow`
и заставляет его думать, что оно в фокусе — хост остаётся «активным» всегда.
Joiner без хука: получает ввод, когда его окно реально в фокусе (кликнуть по нему).
Так как хост при этом продолжает считать себя активным, оба окна реагируют на ввод
одновременно — играйте с этим в уме (одна клавиатура/мышь на двоих — не тестовый
сценарий с раздельными устройствами; ProtoInput умеет и разделять устройства, но
здесь это не настроено).

### Окна

Размер и позиция окна Fallout 4 (borderless) берутся из `Fallout4Prefs.ini`
(`iSize W/H`, `bFull Screen=0`, `bBorderless=1`) и `Fallout4Custom.ini` (`iLocation X/Y`).
Скрипт пишет их в профили при старте.

## 5. Если что-то не так

| Симптом | Что делать |
|---|---|
| `ERROR: Host did not reach Game data ready` | Смотреть `Player1\Documents\My Games\Fallout4\F4SE\F4Multiplayer.log` — мод ругается на версию игры / Address Library / F4SE; проверить, что все файлы из п.1 на месте |
| `ERROR: Joiner did not reach Game data ready` | Смотреть лог в `C:\Sandbox\<user>\<box>\user\current\...\F4SE\F4Multiplayer.log`; проверить, что песочница существует (`Sandboxie-Plus` → Sandboxes) |
| Второй экземпляр выходит, хотя песочница есть | Убедиться, что второй запущен именно через `Start.exe /box:...` (не просто f4se_loader); проверить песочницу в Sandboxie-Plus |
| Ввод не доходит до одного из окон | Хост должен быть с Focus-хуком (в консоли скрипта: `ProtoInput Focus hook injected...`). Joiner — кликнуть по его окну. Двойной инжект через ProtoInputHost не делать |
| Завис процесс Fallout 4 (HasExited=True, но висит в списке) | Перезагрузить ПК: такой «зомби» не убивается и мешает новому запуску |
| Нет `F4Multiplayer.ini` | Запустить игру один раз через `f4se_loader.exe` |
| Не подключается | На хосте F1 → Host controls → Let in; проверить, что оба загрузили сейв и находятся в мире |

## 6. Ограничения

- Только Fallout 4 **1.11.240** + F4SE **0.7.9** + Address Library **1.11.240** + F4Multiplayer **0.32.1**.
  Обновления игры/мода ломают связку.
- Проверено на Fallout 4 1.11.240 под Windows 10; с лицензией Steam не проверялось (Steam-версия
  может вести себя иначе: Steam-клиент, Family Sharing и т.п.).
- Нужны права администратора для установки Sandboxie (его драйвер) и два монитора/рабочих
  стола для раздельных окон.
- Focus-хук даёт хостингу «вечный фокус» — это не полноценное разделение ввода
  (два набора клавиатур/мышей настраивается отдельно в ProtoInput).
- Файлы модов (F4SE, Address Library, F4Multiplayer, Sandboxie, Nucleus/ProtoInput)
  в комплект не входят — только инструкция и скрипт.

## 7. Благодарности

- **F4Multiplayer** — Jolley71717 и участники (GPL-3.0): https://github.com/Jolley71717/F4Multiplayer
- **F4SE** — ianpatt, behippo, purplelunchbox: https://f4se.silverlock.org/
- **Address Library for F4SE Plugins** — meh321 (Nexus 47327)
- **Sandboxie-Plus** — David Xanatos / xanasoft: https://github.com/sandboxie-plus/Sandboxie
- **ProtoInput** — Ilyaki, SplitScreen.Me: https://github.com/SplitScreen-Me/splitscreenme-protoInput
- Nucleus Co-op: https://github.com/SplitScreen-Me/splitscreenme-nucleus

## Лицензия

Текст и скрипт — MIT (см. LICENSE). Сторонние компоненты (F4SE, Address Library, F4Multiplayer, Sandboxie-Plus, ProtoInput) — под своими лицензиями.
