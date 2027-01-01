# Cutie Clock

A simple, Cutie-styled Clock app with **Clock**, **Alarm**, **Stopwatch**, and **Timer**.

## Project Layout

- `src/main.cpp` — Boots Qt/QML and registers the `AlarmManager` singleton (`Cutie.Clock 1.0`).
- `src/alarmscheduler.h/.cpp` — Isolated D-Bus helper:
  - Calls `org.freedesktop.systemd1.Manager.StartTransientUnit` with `WakeSystem=true` to wake the device **25 seconds early** (`kWakeLeadSeconds = 25`) before an alarm rings.
  - Sends a desktop notification via `org.freedesktop.Notifications.Notify` when an alarm or timer rings.
- `src/alarmmanager.h/.cpp` — Stores alarms in JSON (`AppDataLocation/alarms.json`), checks active alarms every second, and generates a built-in WAV tone played via QML `QtMultimedia` (`MediaPlayer` + `AudioOutput`).
- `src/qml/` — QML UI pages matching `cutie-settings` and `cutie-system-monitor` (`CutieWindow`, `CutiePage`, `CutiePageHeader`, `CutieListItem`, `Card`, `Tumbler`, `Atmosphere`).

## Build

```bash
cmake -B build
cmake --build build
```
