# ArduPilot LUA

A Collection of LUA Scripts for ArduPilot

- CRSF Menus (`crsf/`)
    - crsf-calibrate.lua - run calibration functions from your transmitter
    - flight.lua - change aspects of your flight configuration
    - gain_tuner.lua - easily modify your tune and logging setup
    - modules/crsf_helper.lua - library to support CRSF menus

- Beta CRSF Menus (`crsf-beta/`)
    - crsf-fft.lua - configure FFT noise spectrum visualization; needs
      firmware with the visualization feature, which ArduPilot master
      does not have yet

- update_scripts.py - easily upload a directory of scripts to your autopilot

Each menu script goes in `APM/scripts/` and `crsf_helper.lua` in
`APM/scripts/modules/`, the only place `require()` looks for it.
`update_scripts.py --connect <port> --restart crsf` uploads a directory
with that layout. Each menu has a `.md` file beside it describing its
items.
