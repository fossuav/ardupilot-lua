# CRSF Calibration Menu

`crsf-calibrate.lua` runs ArduPilot's calibrations from your transmitter
over CRSF, so a vehicle can be calibrated in the field without a laptop.
The menu appears as **Calibrate**.

## Installation

- Copy `crsf-calibrate.lua` to `APM/scripts/` on the flight controller's
  microSD card.
- Copy `modules/crsf_helper.lua` to `APM/scripts/modules/`. `require()`
  only looks for modules there, so the menu cannot load without it.
- Set `SCR_ENABLE` to 1 and reboot.

`update_scripts.py --connect <port> --restart crsf` uploads both, keeping
that layout.

Open the menu from your transmitter's CRSF device tools (TBS Agent Lite,
or the ExpressLRS Lua script's Other Devices).

## Menu

| Item | What it does |
|------|--------------|
| Calibrate Compass | Starts the onboard compass calibration on every compass, with autosave, and offers Accept. Rotate the vehicle until the calibration completes, then accept it, or leave it to save itself. |
| Cancel Compass Cal | Cancels a compass calibration started from this menu. |
| Calibrate Accels | Simple one-position accelerometer calibration. The vehicle must be level and still. |
| Calibrate Gyros | Gyro calibration. The vehicle must be still. |
| Forcecal Accels | Marks the existing accelerometer calibration as valid without recalibrating, e.g. after reloading parameters. |
| Forcecal Compass | Marks the existing compass calibration as valid without recalibrating. |
| Trim AHRS | Sets the AHRS level trim from the vehicle's current attitude. The vehicle must be level. |
| Reboot FC | Reboots the flight controller so new calibrations take effect. |

The calibrations and Reboot FC are refused while the vehicle is armed.
A calibration that fails shows **Failed** on its item and sends a message to the ground
station naming the calibration and its MAVLink result.

Backing out of the compass calibration leaves it running so you can watch
its progress messages; it saves itself when it succeeds. Pressing Accept
stops it, so press it only once the calibration has finished: pressed
early, nothing is saved, the item shows **Failed** and the ground station
is told the calibration stopped.
