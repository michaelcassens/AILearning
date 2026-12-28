# Griz Esports (Garmin Fenix 8 Pro watch face)

A stepped, dithered gradient background (top color to bottom color) with an 8-bit pixel-block texture and stepped pixel ring, a small Griz Esports logo above the large 12-hour time (with leading zero,
e.g. 08:42 AM), the date below it, and a wide Steam Deck-style handheld whose center screen shows battery % and heart rate (bpm).

## Choices
- **Colorway:** Maroon to Black (white logo), Orange to Burnt Orange (black logo) or Black to Charcoal (silver logo).
  Change it in the watch face's Settings in the Connect IQ / Garmin Connect app, or **tap the watch face** to
  cycle through them (this works for sideloaded copies, which usually don't show settings in the phone app).

## Logo
The three `logo_*.png` files in `resources/drawables` are small 120 x 108 pictures made from the Griz Esports
logo files, drawn on each colorway's background color. The Griz logo is a registered University of Montana
trademark, so check the university's brand guidelines before sharing the face outside UM.

## Build and install
Same steps as the other faces: open this folder in VS Code with the Monkey C extension, set a developer key
(**Monkey C: Generate a Developer Key**), then **Monkey C: Build for Device** and choose the Fenix 8 Pro 47mm or 51mm.
Copy the built `.prg` into `GARMIN/APPS` on the watch to sideload.

## Devices
The manifest lists the Fenix 8 Pro, Fenix 9 family, Fenix 7, Epix 2, Forerunner 165/255/265/955/965, Venu 2/3 and Vivoactive 4/5.
The layout scales to the screen size. If the build rejects a device (for example, because its API level is too old),
remove its `<iq:product>` line from `manifest.xml`. On the non-AMOLED watches (Fenix 7, FR255, Vivoactive 4) colors are reduced to the screen's palette.

## Notes
- Written without access to the SDK, so it has not been compiled yet. If the build reports an error, send it over.
- Heart rate shows the live value, or the latest saved sample; `--` if the watch has none (for example, not worn).
  If it stays `--` while the watch is on your wrist, add the `SensorHistory` permission in `manifest.xml` and let me know.
- In low-power mode the face shows only a dim time, to protect the AMOLED and save battery.
