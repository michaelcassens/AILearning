# Roman Sky: a Garmin watch face

For the fēnix 9 Pro 47mm. It rotates through the seven first images from NASA's
Nancy Grace Roman Space Telescope (released 7 December 2026), with each
picture's name, the time,
temperature, heart rate, steps and battery.

In the watch face's settings on the watch, choose when the picture changes:
each wrist raise, every minute (default), every 5 minutes or every hour.
The dim always-on screen shows only the time, to protect the AMOLED display.

## Image credits

NASA, STScI, Caltech/IPAC; image processing: Joseph DePasquale, Alyssa Pagan,
Dario Fadda (STScI), Robert Hurt (Caltech/IPAC), Maxime Rizzo (NASA-GSFC),
NASA Roman Mission Team. Cropped and shaded for the watch. NASA does not endorse
this watch face.

Source: https://science.nasa.gov/mission/roman-space-telescope/first-images/

**Status:** compiles with Connect IQ SDK 9.3.1 against a stand-in device file.
Not yet run on a watch or simulator.

## Build and install

1. Install Garmin's Connect IQ SDK Manager, sign in, download the SDK and the
   fēnix 9 Pro 47mm device.
2. In VS Code, install the "Monkey C" extension and open this folder.
3. Run "Monkey C: Generate a Developer Key" (first time only).
4. Run "Monkey C: Build for Device" and pick `fenix9pro47mm`.
5. Connect the watch by USB, copy the `.prg` file to `GARMIN/APPS`, unplug,
   then choose Roman Sky from the watch face list.
