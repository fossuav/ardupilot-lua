# CRSF Gain Tuner

`gain_tuner.lua` lets you adjust Copter's rate and angle gains in flight
from your transmitter over CRSF, and set up autotune and logging, without
a laptop. The menu appears as **Gain Tuner**. It needs Copter: the script
stops at load if any of the `ATC_`, `AUTOTUNE_`, `INS_LOG_BAT_` or `LOG_`
parameters it uses is missing.

## Installation

- Copy `gain_tuner.lua` to `APM/scripts/` on the flight controller's
  microSD card.
- Copy `modules/crsf_helper.lua` to `APM/scripts/modules/`. `require()`
  only looks for modules there, so the menu cannot load without it.
- Set `SCR_ENABLE` to 1 and reboot.

`update_scripts.py --connect <port> --restart crsf` uploads both, keeping
that layout.

## Menu

Changes apply at once but are not saved until you use the matching Save
command. Each area has its own Save and Revert, because TBS firmware
returns to the scripts root when you leave a sub-menu.

### Roll Gain, Pitch Gain, Yaw Gain

Scale the axis gains by +50%, +25%, +10%, +5%, Hold, -5%, -10%, -25% or
-50% of their baseline: the values when the script started or when the
gains were last saved. Hold restores the baseline. The suffix shows which
gains are scaled: (All), (P), (I), (D) or (A) for angle P.

Save Gains and Revert Gains, at the top level, act on these gains only.

### Settings

- **Gains to Tune** chooses which gains the axis selections scale: All,
  P, I, D or AngP (`ATC_ANG_xxx_P`). It returns to All at every boot.

### Autotune

- **Setup** sets `AUTOTUNE_AXES`: None (0), Roll/Pitch (3), Yaw (4) or
  Yaw D (8). Any choice but None also sets `AUTOTUNE_AGGR` to 0.075 and
  `AUTOTUNE_MIN_D` to 0.0003.
- **Backoff** sets `AUTOTUNE_GMBK`: Soft Tune 0.25, Firm Tune 0.1.
- **Save Autotune** and **Revert Autotune** act on those four
  `AUTOTUNE_` parameters.

### Logging

- **Batch Logging** On sets `INS_LOG_BAT_CNT` 2048, `INS_LOG_BAT_LGCT` 32,
  `INS_LOG_BAT_LGIN` 10, `INS_LOG_BAT_MASK` 3 and `INS_LOG_BAT_OPT` 4; Off
  sets `INS_LOG_BAT_MASK` 0.
- **Log Mode** Normal clears both fast attitude logging (`LOG_BITMASK`
  bit 0) and replay logging. Fast Attitude sets bit 0 and clears replay
  logging. Replay sets `LOG_REPLAY` 1 and `LOG_DISARMED` 2 and clears
  bit 0.
- **Save Logging** and **Revert Logging** act on the `INS_LOG_BAT_` and
  `LOG_` parameters above.
- **Erase All Logs** asks for confirmation, then erases every log. It is
  refused while armed, and only appears on firmware that provides
  `logger:EraseAll()`, which ArduPilot master does not.

### Save All and Revert All

Save or revert the gains, autotune and logging settings together.

## A Tuning Session

1. Start from a stable tune, and choose Gains to Tune before take-off.
2. In flight, step one axis at a time, e.g. Roll Gain +5%, and watch the
   response.
3. Use Hold or Revert Gains to return to the baseline.
4. When you are happy, Save Gains. The saved values become the new
   baseline, and the selections return to Hold.
