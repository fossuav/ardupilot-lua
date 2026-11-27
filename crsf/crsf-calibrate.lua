--[[
-- A script to perform ArduPilot calibrations using a custom CRSF menu.
-- It needs crsf_helper.lua installed in APM/scripts/modules.
--]]

-- Load the CRSF helper library and its shared constants
local crsf_helper = require('crsf_helper')
local MAV_SEVERITY = crsf_helper.MAV_SEVERITY
local CRSF_COMMAND_STATUS = crsf_helper.CRSF_COMMAND_STATUS

-- MAVLink command constants
local MAV_CMD_PREFLIGHT_CALIBRATION = 241
local MAV_CMD_DO_START_MAG_CAL = 42424
local MAV_CMD_DO_ACCEPT_MAG_CAL = 42425
local MAV_CMD_DO_CANCEL_MAG_CAL = 42426

-- MAV_CMD_PREFLIGHT_CALIBRATION argument values (MAVLink PREFLIGHT_CALIBRATION_*).
-- COMMAND_INT carries param5 as x, and run_command_int reads only p1-p4, x, y
-- and z, so the param5 values are sent as x.
local CAL_GYRO = 1                 -- param1
local CAL_COMPASS_FORCE_SAVE = 76  -- param2
local CAL_ACCEL_TRIM = 2           -- param5
local CAL_ACCEL_SIMPLE = 4         -- param5
local CAL_ACCEL_FORCE_SAVE = 76    -- param5

-- This script-local variable tracks the state of the multi-step compass calibration
local compass_cal_running = false

-- Scheduled reboot time (nil = none). The reboot is delayed so the CRSF response
-- is sent first; otherwise the TX hangs waiting for a reply that never comes.
local reboot_time_ms = nil
local REBOOT_DELAY_MS = 300

-- ####################
-- # CALLBACK FUNCTIONS
-- ####################

-- These functions are called by the helper's event loop.
-- They must return the new status and info text for the command item.

--- Handles the compass calibration. Backing out of the menu leaves the cal
--- running (it autosaves) so the progress messages can be watched.
local function callback_compass_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        -- User pressed "Execute"
        if compass_cal_running then
            -- Was already running, cancel it first just in case
            gcs:run_command_int(MAV_CMD_DO_CANCEL_MAG_CAL, { p3 = 1 })
        end

        -- Start the new calibration
        compass_cal_running = true
        gcs:run_command_int(MAV_CMD_DO_START_MAG_CAL, { p3 = 1 })
        gcs:send_text(MAV_SEVERITY.INFO, "Compass cal running...")

        -- Tell the helper to update the TX UI to "Accept"
        return CRSF_COMMAND_STATUS.CONFIRMATION_NEEDED, "Accept"

    elseif command_action == CRSF_COMMAND_STATUS.CONFIRM then
        -- User pressed "Accept"
        if compass_cal_running then
            gcs:run_command_int(MAV_CMD_DO_ACCEPT_MAG_CAL, { p3 = 1 })
            gcs:send_text(MAV_SEVERITY.INFO, "Compass calibration accepted")
            compass_cal_running = false
        end

        -- Tell the helper to update the TX UI back to "Execute"
        return CRSF_COMMAND_STATUS.READY, "Execute"

    elseif command_action == CRSF_COMMAND_STATUS.CANCEL then
        -- Backing out of the menu sends CANCEL. Do NOT abort the calibration:
        -- leaving it running lets the user exit to watch the progress messages,
        -- and autosave (p3=1 on START) commits the result when it completes.
        gcs:send_text(MAV_SEVERITY.INFO, "Compass cal still running; autosaves when done")
        return CRSF_COMMAND_STATUS.READY, "Execute"
    end

    -- Any other action (e.g. POLL) must leave the item state untouched: returning
    -- a status here would collapse the "Accept" prompt back to "Execute" on the
    -- next poll. Returning nil tells the helper to keep the current status.
    return nil
end

--- Explicitly cancels a running compass calibration.
local function callback_cancel_compass_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        if compass_cal_running then
            gcs:run_command_int(MAV_CMD_DO_CANCEL_MAG_CAL, { p3 = 1 })
            gcs:send_text(MAV_SEVERITY.WARNING, "Compass calibration cancelled")
            compass_cal_running = false
        else
            gcs:send_text(MAV_SEVERITY.INFO, "No compass cal running")
        end
    end
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Handles the simple, one-shot gyro calibration.
local function callback_gyro_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:run_command_int(MAV_CMD_PREFLIGHT_CALIBRATION, { p1 = CAL_GYRO })
        gcs:send_text(MAV_SEVERITY.INFO, "Gyros calibrated")
    end
    -- Always return to READY state
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Handles the simple, one-shot accel calibration.
local function callback_accel_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:run_command_int(MAV_CMD_PREFLIGHT_CALIBRATION, { x = CAL_ACCEL_SIMPLE })
        gcs:send_text(MAV_SEVERITY.INFO, "Accels calibrated")
    end
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Handles the simple, one-shot "force" accel calibration.
local function callback_force_accel_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:run_command_int(MAV_CMD_PREFLIGHT_CALIBRATION, { x = CAL_ACCEL_FORCE_SAVE })
        gcs:send_text(MAV_SEVERITY.INFO, "Accels force calibrated")
    end
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Handles the simple, one-shot "force" compass calibration.
local function callback_force_compass_cal(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:run_command_int(MAV_CMD_PREFLIGHT_CALIBRATION, { p2 = CAL_COMPASS_FORCE_SAVE })
        gcs:send_text(MAV_SEVERITY.INFO, "Compass force calibrated")
    end
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Handles the simple, one-shot AHRS trim.
local function callback_ahrs_trim(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:run_command_int(MAV_CMD_PREFLIGHT_CALIBRATION, { x = CAL_ACCEL_TRIM })
        gcs:send_text(MAV_SEVERITY.INFO, "AHRS trimmed")
    end
    return CRSF_COMMAND_STATUS.READY, "Execute"
end

--- Schedules a flight controller reboot to apply calibration results.
local function callback_reboot(command_action)
    if command_action == CRSF_COMMAND_STATUS.START then
        gcs:send_text(MAV_SEVERITY.WARNING, "Rebooting...")
        reboot_time_ms = millis():tofloat() + REBOOT_DELAY_MS
        return CRSF_COMMAND_STATUS.READY, "Rebooting"
    end
    return CRSF_COMMAND_STATUS.READY, "Reboot"
end

-- ####################
-- # MENU DEFINITION
-- ####################

-- This table defines the entire menu structure.
-- The helper library will parse this and build the menu.
local menu_definition = {
    name = 'Calibrate',
    items = {
        {
            type = 'COMMAND',
            name = 'Calibrate Compass',
            callback = callback_compass_cal
            -- info = "Execute" -- This is the default
        },
        {
            type = 'COMMAND',
            name = 'Cancel Compass Cal',
            callback = callback_cancel_compass_cal
        },
        {
            type = 'COMMAND',
            name = 'Calibrate Accels',
            callback = callback_accel_cal
        },
        {
            type = 'COMMAND',
            name = 'Calibrate Gyros',
            callback = callback_gyro_cal
        },
        {
            type = 'COMMAND',
            name = 'Forcecal Accels',
            callback = callback_force_accel_cal
        },
        {
            type = 'COMMAND',
            name = 'Forcecal Compass',
            callback = callback_force_compass_cal
        },
        {
            type = 'COMMAND',
            name = 'Trim AHRS',
            callback = callback_ahrs_trim
        },
        {
            type = 'COMMAND',
            name = 'Reboot FC',
            info = 'Reboot',
            callback = callback_reboot
        }
    }
}

-- ####################
-- # SCRIPT START
-- ####################

-- Register the menu definition with the helper. This builds the menu and
-- returns the helper's event loop, which we wrap to service a delayed reboot.
local crsf_event_handler, crsf_delay = crsf_helper.register_menu(menu_definition)
if not crsf_event_handler then
    gcs:send_text(MAV_SEVERITY.ERROR, "Calibrate CRSF menu init failed")
    return
end

--- Main loop wrapper that fires a scheduled reboot before CRSF event handling.
local function main_loop()
    if reboot_time_ms and millis():tofloat() >= reboot_time_ms then
        reboot_time_ms = nil
        vehicle:reboot(false)
        return  -- FC is rebooting, won't return
    end

    local next_fn, next_delay = crsf_event_handler()
    if next_fn then
        crsf_event_handler = next_fn
    end

    return main_loop, next_delay or 100
end

return main_loop, crsf_delay