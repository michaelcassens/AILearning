# Denver Broncos: a Garmin watch face

Made for the fēnix 9 family; other models are listed in `manifest.xml`.

A Denver football inspired Connect IQ watch face with no logo. Fan-made, not
affiliated with or endorsed by the Denver Broncos or the NFL.

Colorways: Home Navy, Orange Crush, Road White, Royal Throwback, Midnight, Snowcap.
Styles: analog or digital. A Rocky Mountain outline sits behind the time.

**Status:** compiles with Connect IQ SDK 9.3.1 against a stand-in device file.
Not yet built with a real watch profile or run on a watch or simulator.

## Build and install

1. Install the Connect IQ SDK Manager from developer.garmin.com/connect-iq,
   sign in, and download the latest SDK and your watch model.
2. In VS Code, install the "Monkey C" extension and open this folder.
3. Run "Monkey C: Generate a Developer Key" (first time only).
4. Run "Monkey C: Build for Device" and pick your watch.
5. Plug the watch into the computer by USB and copy the `.prg` file into
   `GARMIN/APPS` on the watch. On a Mac, watches that use MTP need a file
   transfer app.
6. Unplug, then choose Denver Broncos from the watch face list.

To try it without a watch, use "Run Without Debugging" to open the simulator,
and change colorway or style under File > Edit Persistent Storage >
Edit Application.Properties data.

## Changing the look on the watch

Open the watch face list, choose Denver Broncos and open its settings. Press
Colorway or Style to step to the next choice. The default is Home Navy digital.

The face also shows Denver's elevation (5,280 ft) under the team name, the
date, your current elevation, the current temperature and battery percent.
Temperature is the outdoor weather synced from your phone, so it shows `--`
until the watch has weather data. Elevation uses the watch's barometer, so
calibrate the altimeter if it reads wrong.

On a sideloaded face, the Garmin Connect phone app may not offer the settings.
Use the on-watch menu instead. To change the default, edit `resources/settings/properties.xml` and rebuild.
Colorway is 0-5 in the order above. Style is 0 for analog, 1 for digital.
