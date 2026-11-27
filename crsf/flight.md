# CRSF Flight Menu

`flight.lua` switches Copter's ACRO behaviour and its EKF source set
between outdoor and indoor flight from your transmitter over CRSF. The
menu appears as **Flight**. It needs Copter: the script stops at load if
`ACRO_OPTIONS` or any of the EKF parameters below is missing.

## Installation

- Copy `flight.lua` to `APM/scripts/` on the flight controller's microSD
  card.
- Copy `modules/crsf_helper.lua` to `APM/scripts/modules/`.
- Set `SCR_ENABLE` to 1 and reboot.

`update_scripts.py --connect <port> --restart crsf` uploads both, keeping
that layout.

## Menu

Selections apply at once but are not saved: use Save Settings to keep
them across a reboot, or Revert Settings to undo them.

### Acro Mode

- **Rate** sets `ACRO_OPTIONS` bit 1, Rate Loop Only.
- **Angle** clears that bit, returning ACRO to its default behaviour.

### Environment

| Parameter | Outdoor | Indoor |
|-----------|---------|--------|
| `EK3_SRC1_POSXY` | 3 (GPS) | 0 (None) |
| `EK3_SRC1_VELXY` | 3 (GPS) | 5 (OpticalFlow) |
| `EK3_SRC1_VELZ` | 3 (GPS) | 0 (None) |
| `EK3_SRC_OPTIONS` | 1 (FuseAllVelocities) | 0 |
| `EK3_RNG_USE_HGT` | -1 (disabled) | 3 (% of `RNGFNDx_MAX`) |

At startup the menu shows Outdoor when `EK3_SRC_OPTIONS` is 1 and Indoor
otherwise.

### Save Settings and Revert Settings

Save Settings writes all six parameters above to permanent storage and
makes their values the new baseline. Revert Settings restores the values
they had when the script started, or at the last save.
