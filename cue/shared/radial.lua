--- @file src/surfaces/radial.lua
--- @description Radial menu API. Server calls take `src` first.
--[[
    cue.radial.open("player", {
        menus = {
            main = { title = "Actions", items = {
                { label = "Vehicle", icon = "fa-solid fa-car", submenu = "vehicle" },
                { label = "Wave", icon = "fa-solid fa-hand", data = { emote = "wave" },
                  on_action = function(data) print(data.emote) end },
            } },
            vehicle = { title = "Vehicle", items = {
                { label = "Engine", icon = "fa-solid fa-power-off", on_action = function() print("engine") end },
            } },
        },
        options = { style = { accent = "#cd412b", radial = { size = "600px" } } },
    })
]]

cue.radial = {}

local function send(action, src, id, data, append)
    local message = cue.prepare(src, "radial_" .. id, data, append)
    message.action = action
    message.id = id
    message.focus = action == "radial:open"
    cue.dispatch(src, message)
    return true
end

function cue.radial.open(src_or_id, id_or_data, data)
    local src, id, radial = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(radial) ~= "table" then return false end
    return send("radial:open", src, id, radial, false)
end

function cue.radial.update(src_or_id, id_or_data, data)
    local src, id, radial = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(radial) ~= "table" then return false end
    return send("radial:update", src, id, radial, true)
end

function cue.radial.close(src_or_id, id)
    local src, radial_id = cue.args(src_or_id, id)
    if type(radial_id) ~= "string" then return false end

    cue.release(src, "radial_" .. radial_id)
    cue.dispatch(src, { action = "radial:close", id = radial_id })
    return true
end

exports("radial_open", cue.radial.open)
exports("radial_update", cue.radial.update)
exports("radial_close", cue.radial.close)