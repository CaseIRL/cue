--- @file src/surfaces/progress.lua
--- @description Progress bar API, one at a time per player. Server calls take `src` first.
--[[
    cue.progress.start("repair", {
        label = "Repairing engine", duration = 5000, data = { plate = "ABC" },
        anim = { dict = "mini@repair", name = "fixing_a_player", flag = 49 },
        disable = { move = true, combat = true },
        on_complete = function(data) print("fixed " .. data.plate) end,
        on_cancel = function() print("stopped") end,
    })
    cue.progress.cancel()
]]

cue.progress = {}

local current

function cue.progress.start(src_or_id, id_or_data, data)
    local src, id, opts = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(opts) ~= "table" or not tonumber(opts.duration) then return false end
    if cue.client and current then return false end

    local complete = opts.on_complete

    if cue.server and complete then
        local fn, started = complete, GetGameTimer()
        complete = function(payload, player)
            if GetGameTimer() - started < opts.duration - 500 then return end
            if src ~= -1 then cue.release(src, "progress_" .. id) end
            return fn(payload, player)
        end
    end

    local message = {}
    for k, v in pairs(opts) do message[k] = v end
    message.on_complete, message.on_cancel = nil, nil
    message.complete = { on_action = complete }
    message.cancel = { on_action = opts.on_cancel }

    message = cue.prepare(src, "progress_" .. id, message, false)
    message.action, message.id = "progress:start", id
    cue.dispatch(src, message)
    return true
end

function cue.progress.cancel(src_or_id, id)
    local src, progress_id = cue.args(src_or_id, id)
    cue.dispatch(src, { action = "progress:cancel", id = progress_id })
    return true
end

if cue.client then

    local CANCEL = { fivem = 73, redm = 0x8CC9CD42 } -- X

    local DISABLE = {
        fivem = { move = { 21, 22, 30, 31 }, combat = { 24, 25, 140, 141, 142 } },
        redm = { move = { 0x4D8FB4C1, 0xFDA83190, 0x8FFC75D6, 0xD9D0E1C0 }, combat = { 0x07CE1E61, 0xF84FA74F } },
    }

    function cue.progress.busy()
        return current ~= nil
    end

    local function report(job, completed)
        local step = completed and job.complete or job.cancel
        local label = step and step.action
        if not label then return end

        local payload = {}
        for k, v in pairs(job.data or {}) do payload[k] = v end
        payload.id, payload.action = job.id, label

        if not cue.has_function(label) then
            return TriggerServerEvent(cue.resource_name .. ":server:nui_handler", payload)
        end

        CreateThread(function()
            local ok, err = pcall(cue.call_registered_function, label, payload)
            if not ok then print(("^1[%s] function '%s' failed: %s^7"):format(cue.metadata.name, label, err)) end
        end)
    end

    local function play_anim(job)
        local anim = job.anim
        if not anim or not anim.dict or not anim.name then return end

        CreateThread(function()
            RequestAnimDict(anim.dict)
            local timeout = GetGameTimer() + 2000
            while not HasAnimDictLoaded(anim.dict) and GetGameTimer() < timeout do Wait(0) end

            if current ~= job or not HasAnimDictLoaded(anim.dict) then return end
            TaskPlayAnim(PlayerPedId(), anim.dict, anim.name, 8.0, 8.0, -1, anim.flag or 49, 0.0, false, false, false)
        end)
    end

    local function finish(completed)
        local job = current
        if not job then return end
        current = nil

        if job.anim and job.anim.dict then StopAnimTask(PlayerPedId(), job.anim.dict, job.anim.name, 3.0) end
        SendNUIMessage({ action = "progress:end", id = job.id, completed = completed })
        report(job, completed)
    end

    local function run(job)
        current = job
        play_anim(job)

        CreateThread(function()
            local ends = GetGameTimer() + job.duration
            local disable, map = job.disable or {}, DISABLE[cue.game] or {}

            while current == job do
                Wait(0)

                for group, controls in pairs(map) do
                    if disable[group] then
                        for _, control in ipairs(controls) do DisableControlAction(0, control, true) end
                    end
                end

                if IsEntityDead(PlayerPedId()) or (job.can_cancel ~= false and IsControlJustPressed(0, CANCEL[cue.game])) then
                    finish(false)
                elseif GetGameTimer() >= ends then
                    finish(true)
                end
            end
        end)
    end

    local receive = cue.receive

    function cue.receive(message)
        if message.action == "progress:cancel" then
            if current and (not message.id or message.id == current.id) then finish(false) end
            return
        end

        if message.action == "progress:start" then
            if current then return report(message, false) end
            receive(message)
            return run(message)
        end

        receive(message)
    end

    AddEventHandler("onResourceStop", function(resource)
        if resource == cue.resource_name and current and current.anim then
            StopAnimTask(PlayerPedId(), current.anim.dict, current.anim.name, 3.0)
        end
    end)

end

exports("progress_start", cue.progress.start)
exports("progress_cancel", cue.progress.cancel)