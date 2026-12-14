--- @file src/surfaces/dui.lua
--- @description In-world DUI prompts for CUE. Uses DrawInteractiveSprite.
--[[
    cue.dui.add({
        id = "repair_bench",
        coords = vector3(100.0, 200.0, 30.0),
        header = "Repair Bench",
        icon = "fa-solid fa-wrench",
        keys = {
            { key = "e", label = "Repair", on_action = function() print("Repairing") end },
            { key = "g", label = "Inspect", hold = 1500, on_action = function() print("Inspected") end },
        },
        additional = {
            progressbars = { condition = { label = "Condition", value = 80 } },
            values = { cost = { label = "Cost", value = "$250" } },
        },
    })

    cue.dui.update("repair_bench", { additional = { values = { cost = { label = "Cost", value = "$200" } } } })
    cue.dui.remove("repair_bench")
]]

cue.dui = {}

--- @section Server

if cue.server then

    local function event(name)
        return ("%s:client:%s_dui_sprite"):format(cue.resource_name, name)
    end

    function cue.dui.add(src, options)
        if type(options) ~= "table" or not options.id then return false end
        TriggerClientEvent(event("add"), src, cue.prepare(src, "dui_" .. options.id, options, false))
        return true
    end

    function cue.dui.update(src, id, data)
        if not id or type(data) ~= "table" then return false end
        TriggerClientEvent(event("update"), src, id, cue.prepare(src, "dui_" .. id, data, true))
        return true
    end

    function cue.dui.remove(src, id)
        cue.release(src, "dui_" .. id)
        TriggerClientEvent(event("remove"), src, id)
        return true
    end

    if not cue.embeded then
        exports("add_dui_sprite", cue.dui.add)
        exports("update_dui_sprite", cue.dui.update)
        exports("remove_dui_sprite", cue.dui.remove)
    end
end

--- @section Client

if cue.client then

--- @section Constants

local KEYS = {
    ["enter"] = 191,
    ["escape"] = 322,
    ["backspace"] = 177,
    ["tab"] = 37,
    ["arrowleft"] = 174,
    ["arrowright"] = 175,
    ["arrowup"] = 172,
    ["arrowdown"] = 173,
    ["space"] = 22,
    ["delete"] = 178,
    ["insert"] = 121,
    ["home"] = 213,
    ["end"] = 214,
    ["pageup"] = 10,
    ["pagedown"] = 11,
    ["leftcontrol"] = 36,
    ["leftshift"] = 21,
    ["leftalt"] = 19,
    ["rightcontrol"] = 70,
    ["rightshift"] = 70,
    ["rightalt"] = 70,
    ["numpad0"] = 108,
    ["numpad1"] = 117,
    ["numpad2"] = 118,
    ["numpad3"] = 60,
    ["numpad4"] = 107,
    ["numpad5"] = 110,
    ["numpad6"] = 109,
    ["numpad7"] = 117,
    ["numpad8"] = 111,
    ["numpad9"] = 112,
    ["numpad+"] = 96,
    ["numpad-"] = 97,
    ["numpadenter"] = 191,
    ["numpad."] = 108,
    ["f1"] = 288,
    ["f2"] = 289,
    ["f3"] = 170,
    ["f4"] = 168,
    ["f5"] = 166,
    ["f6"] = 167,
    ["f7"] = 168,
    ["f8"] = 169,
    ["f9"] = 56,
    ["f10"] = 57,
    ["a"] = 34,
    ["b"] = 29,
    ["c"] = 26,
    ["d"] = 30,
    ["e"] = 46,
    ["f"] = 49,
    ["g"] = 47,
    ["h"] = 74,
    ["i"] = 27,
    ["j"] = 36,
    ["k"] = 311,
    ["l"] = 182,
    ["m"] = 244,
    ["n"] = 249,
    ["o"] = 39,
    ["p"] = 199,
    ["q"] = 44,
    ["r"] = 45,
    ["s"] = 33,
    ["t"] = 245,
    ["u"] = 303,
    ["v"] = 0,
    ["w"] = 32,
    ["x"] = 73,
    ["y"] = 246,
    ["z"] = 20,
    ["mouse1"] = 24,
    ["mouse2"] = 25
}

if cue.game == "redm" then
    KEYS = {
        e = 0xCEFD9220, g = 0x760A9C6F, f = 0xB2F377E8, h = 0x24978A28, r = 0xE30CD707, x = 0x8CC9CD42,
        space = 0xD9D0E1C0, enter = 0xC7B5340A, backspace = 0x156F7119,
    }
end

local DUI_RANGE = 1.5
local DUI_RANGE_SQUARED = DUI_RANGE * DUI_RANGE


--- @section Native Localization

local GetActiveScreenResolution = GetActiveScreenResolution
local CreateDui = CreateDui
local CreateRuntimeTxd = CreateRuntimeTxd
local CreateRuntimeTextureFromDuiHandle = CreateRuntimeTextureFromDuiHandle
local GetDuiHandle = GetDuiHandle
local IsControlJustReleased = IsControlJustReleased
local IsControlJustPressed = IsControlJustPressed
local IsControlPressed = IsControlPressed
local GetGameTimer = GetGameTimer
local TriggerEvent = TriggerEvent
local TriggerServerEvent = TriggerServerEvent
local SetDrawOrigin = SetDrawOrigin
local HasStreamedTextureDictLoaded = HasStreamedTextureDictLoaded
local GetClosestObjectOfType = GetClosestObjectOfType
local GetHashKey = GetHashKey
local DrawInteractiveSprite = DrawInteractiveSprite
local SendDuiMessage = SendDuiMessage
local DoesEntityExist = DoesEntityExist
local SetEntityDrawOutline = SetEntityDrawOutline
local SetEntityDrawOutlineColor = SetEntityDrawOutlineColor
local SetEntityDrawOutlineShader = SetEntityDrawOutlineShader
local Wait = Wait
local GetEntityCoords = GetEntityCoords
local ClearDrawOrigin = ClearDrawOrigin

--- @section Tables

local dui_locations = {}

--- @section Functions

local function create_dui(location_id)
    local name = cue.resource_name .. "_" .. location_id
    local txd_name, txt_name = name, name
    local dui_url = ("https://cfx-nui-%s/ui/dui.html"):format(cue.resource_name)
    local screen_width, screen_height = GetActiveScreenResolution()
    local dui_object = CreateDui(dui_url, screen_width, screen_height)
    local txd = CreateRuntimeTxd(txd_name)
    CreateRuntimeTextureFromDuiHandle(txd, txt_name, GetDuiHandle(dui_object))

    return {
        dui_object = dui_object,
        txd_name = txd_name,
        txt_name = txt_name,
        initialized_at = GetGameTimer() + 250
    }
end

--- Removes a DUI zone by its ID.
--- @param id string: The unique ID of the zone to remove.
local function remove_dui_sprite(id)
    local data = dui_locations[id]
    if not data then return end

    if data._last_outline_state and data.entity and DoesEntityExist(data.entity) then
        SetEntityDrawOutline(data.entity, false)
    end

    if data.dui_object and data.dui_object.dui_object then
        DestroyDui(data.dui_object.dui_object)
    end

    dui_locations[id] = nil
end

local function add_dui_sprite(options)
    if not options.id or not options.coords or not options.header then return end
    remove_dui_sprite(options.id)

    local valid_keys = {}

    for _, key_data in ipairs(options.keys or {}) do
        local key_control = KEYS[string.lower(key_data.key)]
        if key_control then
            key_data.key_control = key_control
            valid_keys[#valid_keys + 1] = key_data
        end
    end

    local entity = nil
    if options.entity and options.model then
        entity = GetClosestObjectOfType(options.coords.x, options.coords.y, options.coords.z, 1.0, GetHashKey(options.model), false, false, false)
    end

    dui_locations[options.id] = {
        _state_dirty = true,
        _last_outline_state = nil,
        _last_access_check = 0,
        _last_access_result = true,
        id = options.id,
        model = options.model,
        entity = entity or nil,
        coords = vector3(options.coords.x + 0.025, options.coords.y + 0.025, options.coords.z),
        header = options.header,
        icon = options.icon or "",
        image = options.image or nil,
        keys = valid_keys,
        outline = options.outline,
        can_access = options.can_access,
        dui_object = create_dui(options.id),
        in_proximity = false,
        is_destroyed = false,
        is_hidden = false,
        additional = options.additional or {}
    }
end

local function fire_key(location, key_data)
    if key_data.on_action then
        key_data.on_action()
    elseif key_data.action then
        TriggerServerEvent(cue.resource_name .. ":server:nui_handler", { action = key_data.action, id = location.id })
    end
end

local function send_hold(location, key_data, duration)
    SendDuiMessage(location.dui_object.dui_object, json.encode({
        func = "hold_dui",
        payload = { key = key_data.key, duration = duration }
    }))
end

local function handle_hold(location, key_data)
    local control = key_data.key_control

    if IsControlJustPressed(0, control) then
        local now = GetGameTimer()
        key_data.hold_started, key_data.hold_seen = now, now
        send_hold(location, key_data, key_data.hold)
        return
    end

    if not key_data.hold_started then return end

    local now = GetGameTimer()
    local interrupted = now - key_data.hold_seen > 200 -- walked away mid hold
    local done = not interrupted and now - key_data.hold_started >= key_data.hold
    key_data.hold_seen = now

    if done or interrupted or not IsControlPressed(0, control) then
        key_data.hold_started = nil
        send_hold(location, key_data, 0)
        if done then fire_key(location, key_data) end
    end
end

local function handle_key_presses(location)
    for i = 1, #location.keys do
        local key_data = location.keys[i]
        if key_data.hold then
            handle_hold(location, key_data)
        elseif IsControlJustReleased(0, key_data.key_control) then
            fire_key(location, key_data)
        end
    end
end

local function toggle_outline(location, state)
    if location._last_outline_state == state then return end
    location._last_outline_state = state

    local entity = location.entity
    if not entity or not DoesEntityExist(entity) then return end

    SetEntityDrawOutline(entity, state)
    if state then
        SetEntityDrawOutlineColor(255, 255, 255, 255)
        SetEntityDrawOutlineShader(1)
    end
end

local function render_dui(location, player_coords)
    if location.is_hidden then return end
    if GetGameTimer() < (location.dui_object.initialized_at or 0) then return end

    local dui = location.dui_object
    if not dui then return end

    if HasStreamedTextureDictLoaded(dui.txd_name) then
        SetDrawOrigin(location.coords.x, location.coords.y, player_coords.z + 0.5)
        DrawInteractiveSprite(dui.txd_name, dui.txt_name, 0, 0, 0.7, 0.7, 0.0, 255, 255, 255, 255)
        ClearDrawOrigin()
    end

    if location._state_dirty then
        location._state_dirty = false
        local safe_keys = {}
        for i = 1, #location.keys do
            local k = location.keys[i]
            safe_keys[i] = { key = k.key, label = k.label, key_control = k.key_control, hold = k.hold }
        end
        SendDuiMessage(dui.dui_object, json.encode({
            func = "show_dui",
            payload = {
                image = location.image,
                header = location.header,
                model = location.model,
                icon = location.icon,
                keys = safe_keys,
                outline = location.outline,
                is_destroyed = location.is_destroyed,
                is_hidden = location.is_hidden,
                additional = location.additional
            }
        }))
    end
end

local function update_dui_sprite(id, updated_data)
    local location = dui_locations[id]
    if not location then return end

    for key, value in pairs(updated_data) do
        if key == "keys" and type(value) == "table" then
            local valid_keys = {}
            for _, key_data in ipairs(value) do
                local key_name = string.lower(key_data.key or "")
                local key_control = KEYS[key_name]
                if key_control then
                    key_data.key_control = key_control
                    valid_keys[#valid_keys + 1] = key_data
                end
            end
            location[key] = valid_keys
        else
            location[key] = value
        end
    end

    location._state_dirty = true
end

--- @section Events

RegisterNetEvent(cue.resource_name .. ":client:update_dui_sprite", function(id, updated_data)
    if not id or not updated_data then return end
    update_dui_sprite(id, updated_data)
end)

RegisterNetEvent(cue.resource_name .. ":client:add_dui_sprite", function(options)
    if not options then return end
    add_dui_sprite(options)
end)

RegisterNetEvent(cue.resource_name .. ":client:remove_dui_sprite", function(id)
    if not id then return end
    remove_dui_sprite(id)
end)

--- @section Threads

CreateThread(function()
    while true do
        local player_ped = PlayerPedId()
        local player_coords = GetEntityCoords(player_ped)
        local now = GetGameTimer()

        for _, location in pairs(dui_locations) do
            if location.is_destroyed then
                remove_dui_sprite(location.id)
            else
                local should_show = true

                if location.can_access then
                    if now - location._last_access_check > 2000 then
                        location._last_access_check = now
                        local ok, result = pcall(location.can_access)
                        location._last_access_result = ok and result == true
                    end
                    should_show = location._last_access_result
                end

                if should_show and not location.is_hidden then
                    local dx = player_coords.x - location.coords.x
                    local dy = player_coords.y - location.coords.y
                    local dz = player_coords.z - location.coords.z
                    local distance_squared = dx * dx + dy * dy + dz * dz

                    if distance_squared <= DUI_RANGE_SQUARED then
                        location.in_proximity = true
                        if location.outline and location.entity then
                            toggle_outline(location, true)
                        end
                    else
                        if location.in_proximity then
                            location.in_proximity = false
                            if location.outline and location.entity then
                                toggle_outline(location, false)
                            end
                        end
                    end
                else
                    if location.in_proximity then
                        location.in_proximity = false
                        if location.outline and location.entity then
                            toggle_outline(location, false)
                        end
                    end
                end
            end
        end

        Wait(250)
    end
end)

CreateThread(function()
    while true do
        local player_ped = PlayerPedId()
        local player_coords = GetEntityCoords(player_ped)
        local any_nearby = false

        for _, location in pairs(dui_locations) do
            if location.in_proximity and not location.is_hidden and not location.is_destroyed then
                render_dui(location, player_coords)
                handle_key_presses(location)
                any_nearby = true
            end
        end

        Wait(any_nearby and 0 or 250)
    end
end)

--- @section API

cue.dui.add = add_dui_sprite
cue.dui.update = update_dui_sprite
cue.dui.remove = remove_dui_sprite

if not cue.embeded then
    exports("add_dui_sprite", add_dui_sprite)
    exports("update_dui_sprite", update_dui_sprite)
    exports("remove_dui_sprite", remove_dui_sprite)
end

AddEventHandler("onResourceStop", function(resource)
    if resource ~= cue.resource_name then return end
    for id in pairs(dui_locations) do remove_dui_sprite(id) end
end)

end