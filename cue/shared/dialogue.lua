--- @file src/surfaces/dialogue.lua
--- @description NPC dialogue API. Server calls take `src` first. See examples/dialogue.lua.
--- Pass `ped` (client) or `net_id` (server) to point a camera at the NPC.
--- `on_close` runs however the conversation ends.

cue.dialogue = {}

function cue.dialogue.open(src_or_id, id_or_data, data)
    local src, id, opts = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(opts) ~= "table" or type(opts.nodes) ~= "table" then return false end

    local message = {}
    for k, v in pairs(opts) do message[k] = v end
    message.on_close = nil
    message.closed = { on_action = opts.on_close }

    message = cue.prepare(src, "dialogue_" .. id, message, false)
    message.action, message.id, message.focus = "dialogue:open", id, true
    cue.dispatch(src, message)
    return true
end

function cue.dialogue.close(src)
    cue.dispatch(src, { action = "dialogue:close" })
    return true
end

if cue.client then

    local current, camera

    local function stop_camera()
        if not camera then return end
        RenderScriptCams(false, true, 500, true, false)
        DestroyCam(camera, false)
        camera = nil
    end

    local function start_camera(ped)
        local from = GetOffsetFromEntityInWorldCoords(ped, 0.35, 1.3, 0.6)
        local at = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.0, 0.45)

        camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
        SetCamCoord(camera, from.x, from.y, from.z)
        PointCamAtCoord(camera, at.x, at.y, at.z)
        SetCamFov(camera, 40.0)
        RenderScriptCams(true, true, 500, true, false)
    end

    local function finish()
        local job = current
        if not job then return end
        current = nil

        stop_camera()
        SetNuiFocus(false, false)

        local label = job.closed and job.closed.action
        if not label then return end

        local payload = { id = job.id, action = label }
        if cue.has_function(label) then
            local ok, err = pcall(cue.call_registered_function, label, payload)
            if not ok then print(("^1[%s] function '%s' failed: %s^7"):format(cue.metadata.name, label, err)) end
        else
            TriggerServerEvent(cue.resource_name .. ":server:nui_handler", payload)
        end
    end

    cue.register_function("dialogue_result", function(data)
        if current and data.id == current.id then finish() end
    end)

    local receive = cue.receive

    function cue.receive(message)
        if message.action == "dialogue:close" then
            receive(message)
            return finish()
        end

        if message.action ~= "dialogue:open" then return receive(message) end

        finish()
        current = message
        receive(message)

        local ped = message.ped or (message.net_id and NetworkGetEntityFromNetworkId(message.net_id))
        if ped and DoesEntityExist(ped) then start_camera(ped) end

        CreateThread(function()
            while current == message do
                Wait(200)
                if current == message and (IsEntityDead(PlayerPedId()) or (ped and not DoesEntityExist(ped))) then
                    cue.dialogue.close()
                end
            end
        end)
    end

    AddEventHandler("onResourceStop", function(resource)
        if resource == cue.resource_name then stop_camera() end
    end)

end

exports("dialogue_open", cue.dialogue.open)
exports("dialogue_close", cue.dialogue.close)