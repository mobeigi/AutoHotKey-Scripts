# Terra Pro Helper

Press **F14** to cycle through **250 → 1,000 → 8,000 Hz** on a Teevolution Terra Pro. The switcher reads the current rate on each press and skips rates the connection does not support. For example, the wired mouse cycles between 250 and 1,000 Hz. Windows shows a notification after the mouse confirms the new rate.

Right-click the tray icon to read the current polling rate and open **Set polling rate**. The submenu lists all rates the current connection reports, including rates outside the F14 presets. It checks the active rate. The helper does not monitor the mouse in the background.

**Start with Windows** is off by default. Enable it from the tray menu to launch the helper at sign-in, or uncheck it to remove its Startup shortcut. The option works even when the mouse is disconnected.

## Setup

- Install [OpenMouse Bridge v1.0.5](https://github.com/OpenMouse-Project/OpenMouse-Bridge/releases/tag/v1.0.5) under `C:\Program Files\OpenMouse-Bridge`. Bridge's tray app does not need to run.
- Run `Terra Pro Helper.exe`, or run `Terra Pro Helper.ahk` with AutoHotkey v2. Keep `SwitchPollingRate.mjs` and the icons alongside it. If the HID interface is busy, exit the Teevolution configurator or disconnect TeevoLink.
- `TerraPro.ico` is the app icon rendered from `terrapro.svg`. To change the embedded icon, replace `TerraPro.ico` and recompile the `.ahk` with Ahk2Exe. Each rate uses a matching notification icon, such as `500Hz.ico` or `8000Hz.ico`.
