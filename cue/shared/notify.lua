--- @file src/surfaces/notify.lua
--- @description Notification API. Server calls take `src` first. Load after textui.lua (shared key watcher).
--[[
    cue.notify.send({ type = "success", title = "Purchased", text = "3x Bread" })
    cue.notify.send({ id = "trade", title = "Trade request", text = "Sam wants to trade", actions = {
        { key = "Y", label = "Accept", hold = 1000, on_action = function() print("yes") end },
        { key = "N", label = "Decline", on_action = function() print("no") end },
    } })
]]

cue.notify = {}

function cue.notify.send(src_or_opts, opts)
    local src, data = cue.args(src_or_opts, opts)
    if type(data) ~= "table" then return false end

    local id = tostring(data.id or ("%s|%s|%s"):format(tostring(data.type), tostring(data.title), tostring(data.text)))
    local message = data.actions and cue.prepare(src, "notify_" .. id, data, false) or cue.sanitize(data)
    message.action, message.id = "notify:send", id

    cue.dispatch(src, message)
    return id
end

function cue.notify.clear(src_or_id, id)
    local src, notify_id = cue.args(src_or_id, id)

    if notify_id then
        cue.release(src, "notify_" .. notify_id)
    else
        for key in pairs(cue.owners[tostring(src or "client")] or {}) do
            if key:find("^notify_") then cue.release(src, key) end
        end
    end

    cue.dispatch(src, { action = "notify:clear", id = notify_id })
    return true
end

if cue.client then

    local receive = cue.receive

    local function watch_actions(message)
        local key, actions, used = "notify:" .. message.id, message.actions, {}

        for _, action in pairs(actions) do
            action.surface, action.toast = "notify", message.id
            action.should_close = action.should_close ~= false
            used[action.key] = true
        end

        cue.unwatch_keys(function(other, list)
            if other == key or not other:find("^notify:") then return false end
            for _, action in pairs(list) do
                if used[action.key] then
                    SendNUIMessage({ action = "notify:clear", id = action.toast })
                    return true
                end
            end
            return false
        end)

        cue.watch_keys(key, actions)

        local left = message.duration or 10000
        if left <= 0 then return end

        CreateThread(function()
            local last, alive = GetGameTimer(), true

            while alive do
                Wait(50)

                local now, held = GetGameTimer(), false
                for _, action in pairs(actions) do held = held or action.holding end
                if not held then left = left - (now - last) end
                last, alive = now, false

                cue.unwatch_keys(function(_, list)
                    if list ~= actions then return false end
                    alive = left > 0
                    return not alive
                end)
            end
        end)
    end

    function cue.receive(message)
        if message.action == "notify:send" or message.action == "notify:clear" then
            cue.unwatch_keys(function(key)
                return key:find("^notify:") ~= nil and (not message.id or key == "notify:" .. message.id)
            end)
        end

        receive(message)

        if message.action == "notify:send" and message.actions then watch_actions(message) end
    end

end

exports("notify_send", cue.notify.send)
exports("notify_clear", cue.notify.clear)