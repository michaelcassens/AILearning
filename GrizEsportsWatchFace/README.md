# Griz Esports (Garmin Fenix 8 Pro watch face)

The dimmed Griz Esports logo sits in the background, the large 12-hour time (with leading zero, e.g. 08:42 AM)
sits on top of it, and a game controller at the bottom holds three readouts:
battery %, heart rate (bpm) and temperature (°F). A small date is at the top.

## Choices
- **Logo color:** Maroon, Orange or Silver (dimmed brand colors on black).
  Change it in the watch face's Settings in the Connect IQ / Garmin Connect app, or **tap the watch face** to
  cycle through the three (this works for sideloaded copies, which usually don't show settings in the phone app).

## Logo
The three `logo_*.png` files in `resources/drawables` are full-screen 454 x 454 pictures made from the
Griz Esports logo files (logo dimmed, on black). They are not recolored by the code. The Griz logo is a registered
University of Montana trademark, so check the university's brand guidelines before sharing the face outside UM.

## Build and install
Same steps as the other faces: open this folder in VS Code with the Monkey C extension, set a developer key
(**Monkey C: Generate a Developer Key**), then **Monkey C: Build for Device** and choose the Fenix 8 Pro 47mm or 51mm.
Copy the built `.prg` into `GARMIN/APPS` on the watch to sideload.

## Notes
- Written without access to the SDK, so it has not been compiled yet. If the build reports an error, send it over.
- Heart rate shows the live value, or the latest saved sample; `--` if the watch has none (for example, not worn).
  If it stays `--` while the watch is on your wrist, add the `SensorHistory` permission in `manifest.xml` and let me know.
- Temperature comes from Garmin Weather (needs a recent phone sync) and shows `--` if unavailable.
- In low-power mode the face shows only a dim time, to protect the AMOLED and save battery.
