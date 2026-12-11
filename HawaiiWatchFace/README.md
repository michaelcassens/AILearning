# Aloha (Garmin Fenix 8 Pro watch face)

A Hawaii watch face: large 12-hour digital time with a leading zero (08:42 AM), an island horizon,
slow-drifting clouds, moving water, and a longboard lying on the sea that holds battery %, steps,
UV index and temperature (°F).

## Choices
Two settings, both on the watch face's Settings screen in the Connect IQ / Garmin Connect app:
- **Scene:** Sleeping Giant (Kauai) or Diamond Head (Honolulu)
- **Color palette:** Kona Dusk (sand and soft coral over teal water) or Trade Wind (slate blue and gray)

You can also **tap the watch face** to step through the four looks on the watch itself
(Giant/Kona, Giant/Trade, Head/Kona, Head/Trade). Sideloaded copies usually don't show settings in the
phone app, so use the tap in that case.

## Motion
- Clouds drift based on the time of day (about 1 to 2 pixels per minute).
- Water lines slide and the sun glints twinkle while the screen is awake. In low-power mode the face shows
  only a dim time, to protect the AMOLED and save battery.

## Build and install
Same steps as the Trailhead project: open this folder in VS Code with the Monkey C extension, set a developer key
(**Monkey C: Generate a Developer Key**), then **Monkey C: Build for Device** and choose the Fenix 8 Pro 47mm or 51mm.
Copy the built `.prg` into `GARMIN/APPS` on the watch to sideload.

## Notes
- Written without access to the SDK, so it has not been compiled yet. If the build reports an error, send it over.
- UV index and temperature come from Garmin Weather (needs a recent phone sync). If the watch doesn't provide UV,
  it shows `--`.
- Tide is not shown: Garmin watches have no built-in tide data. It would need a phone-connected web request
  (for example to NOAA for Honolulu).
