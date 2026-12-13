--- @file src/surfaces/textui.lua
--- @description Text UI API. Server calls take `src` first. Key presses are read in Lua, not NUI.
--[[
    cue.textui.show("vehicle", { items = {
        { key = "E", label = "Use", data = { plate = "ABC" }, on_action = function(data) print(data.plate) end },
        { key = "G", label = "Drop", should_close = true, on_action = function() print("dropped") end },
    } })
    cue.textui.hide("vehicle")

    -- Add `hold = 1500` (ms) to an item to make it a hold key.
]]

cue.textui = {}

-- "bottom" or "middle", both on the right
cue.textui = {
    position = "bottom",
    vehicle_position = "middle",
}

function cue.textui.show(src_or_id, id_or_data, data)
    local src, id, textui = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(textui) ~= "table" then return false end

    local message = cue.prepare(src, "textui_" .. id, textui, false)
    message.action = "textui:show"
    message.id = id

    cue.dispatch(src, message)
    return true
end

function cue.textui.hide(src_or_id, id)
    local src, textui_id = cue.args(src_or_id, id)

    if textui_id then
        cue.release(src, "textui_" .. textui_id)
    else
        for key in pairs(cue.owners[tostring(src or "client")] or {}) do
            if key:find("^textui_") then cue.release(src, key) end
        end
    end

    cue.dispatch(src, { action = "textui:hide", id = textui_id })
    return true
end

--- @section Client Key Handling

if cue.client then

    local CONTROLS = {
        fivem = {
            E = 38, Y = 246, N = 249, G = 47, F = 23, H = 74, R = 45, X = 73,
            SPACE = 22, ENTER = 191, BACKSPACE = 177,
        },
        redm = {
            E = 0xCEFD9220, N = 0x4BC9DABB, G = 0x760A9C6F, F = 0xB2F377E8, H = 0x24978A28, R = 0xE30CD707, X = 0x8CC9CD42,
            SPACE = 0xD9D0E1C0, ENTER = 0xC7B5340A, BACKSPACE = 0x156F7119,
        },
    }

    local active = {}
    local watching = false
    local holds = setmetatable({}, { __mode = "k" })

    local function ring(id, item, duration)
        item.holding = duration > 0
        SendNUIMessage({ action = (item.surface or "textui") .. ":hold", id = item.toast or id, key = item.key, duration = duration })
    end

    local function triggered(id, item, control)
        local duration = tonumber(item.hold) or 0
        if duration <= 0 then return IsControlJustPressed(0, control) end

        if IsControlJustPressed(0, control) then
            holds[item] = GetGameTimer()
            ring(id, item, duration)
        elseif holds[item] then
            local done = GetGameTimer() - holds[item] >= duration
            if done or not IsControlPressed(0, control) then
                holds[item] = nil
                ring(id, item, 0)
                return done
            end
        end

        return false
    end

    local position

    local function update_position()
        local in_vehicle = IsPedInAnyVehicle(PlayerPedId(), false)
        local wanted = in_vehicle and cue.textui.vehicle_position or cue.textui.position
        if wanted == position then return end

        position = wanted
        SendNUIMessage({ action = "textui:position", position = wanted })
    end

    local function control_for(item)
        local map = CONTROLS[cue.game] or {}
        return item.control or map[tostring(item.key):upper()]
    end

    local function press(id, item)
        local payload = {}
        for k, v in pairs(item.data or {}) do payload[k] = v end
        payload.id, payload.key, payload.action = item.toast or id, item.key, item.action

        if item.should_close then
            active[id] = nil
            SendNUIMessage({ action = item.surface and "notify:clear" or "textui:hide", id = item.toast or id })
        end

        if not cue.has_function(item.action) then
            return TriggerServerEvent(cue.resource_name .. ":server:nui_handler", payload)
        end

        CreateThread(function()
            local ok, err = pcall(cue.call_registered_function, item.action, payload)
            if not ok then print(("^1[%s] function '%s' failed: %s^7"):format(cue.metadata.name, item.action, err)) end
        end)
    end

    local function watch()
        if watching then return end
        watching = true

        CreateThread(function()
            while next(active) do
                Wait(0)
                update_position()

                local pressed = {}
                for id, items in pairs(active) do
                    for _, item in pairs(items) do
                        local control = item.action and not item.disabled and control_for(item)
                        if control and triggered(id, item, control) then
                            pressed[#pressed + 1] = { id, item }
                        end
                    end
                end

                for _, hit in ipairs(pressed) do press(hit[1], hit[2]) end
            end

            watching = false
        end)
    end

    function cue.watch_keys(id, items)
        active[id] = items
        watch()
    end

    function cue.unwatch_keys(match)
        for id, items in pairs(active) do
            if match(id, items) then active[id] = nil end
        end
    end

    local receive = cue.receive

    function cue.receive(message)
        if message.action == "textui:show" then
            update_position()
            active[message.id] = message.items or {}
            watch()
        elseif message.action == "textui:hide" then
            cue.unwatch_keys(function(id)
                if message.id then return id == message.id end
                return not id:find("^notify:")
            end)
        end

        receive(message)
    end

end

exports("textui_show", cue.textui.show)
exports("textui_hide", cue.textui.hide)