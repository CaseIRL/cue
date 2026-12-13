--- @file src/surfaces/skillcheck.lua
--- @description Skill check API, one at a time per player. Server calls take `src` first.
--[[
    cue.skillcheck.start("lockpick", {
        keys = { "Q", "W", "E" }, rounds = 4, speed = 1600, zone = 45, mistakes = 1,
        on_success = function() print("opened") end,
        on_fail = function() print("snapped") end,
    })
]]

cue.skillcheck = {}

function cue.skillcheck.start(src_or_id, id_or_data, data)
    local src, id, opts = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(opts) ~= "table" then return false end

    local message = {}
    for k, v in pairs(opts) do message[k] = v end
    message.on_success, message.on_fail = nil, nil
    message.success = { on_action = opts.on_success }
    message.fail = { on_action = opts.on_fail }

    message = cue.prepare(src, "skillcheck_" .. id, message, false)
    message.action, message.id = "skillcheck:start", id
    cue.dispatch(src, message)
    return true
end

function cue.skillcheck.cancel(src)
    cue.dispatch(src, { action = "skillcheck:cancel" })
    return true
end

if cue.client then

    local current

    local function report(job, success)
        local step = success and job.success or job.fail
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

    local function finish(success)
        local job = current
        if not job then return end
        current = nil

        SetNuiFocus(false, false)
        report(job, success)
    end

    cue.register_function("skillcheck_result", function(data)
        if current and data.id == current.id then finish(data.success == true) end
    end)

    local receive = cue.receive

    function cue.receive(message)
        if message.action == "skillcheck:cancel" then
            receive(message)
            return finish(false)
        end

        if message.action ~= "skillcheck:start" then return receive(message) end
        if current then return report(message, false) end

        current = message
        SetNuiFocus(true, false)
        receive(message)

        CreateThread(function()
            while current == message do
                if IsEntityDead(PlayerPedId()) then cue.skillcheck.cancel() end
                Wait(200)
            end
        end)
    end

end

exports("skillcheck_start", cue.skillcheck.start)
exports("skillcheck_cancel", cue.skillcheck.cancel)