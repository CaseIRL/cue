--- /demo:radial

local function say(data)
    cue.notify.send({ title = "Radial", text = "Picked " .. tostring(data.name) })
end

RegisterCommand("demo:radial", function()
    cue.radial.open("demo", {
        menus = {
            main = { title = "Actions", items = {
                { label = "Vehicle", icon = "fa-solid fa-car", submenu = "vehicle", description = "Opens a sub menu" },
                { label = "Text UI", icon = "fa-solid fa-keyboard", on_action = function() ExecuteCommand("demo:textui") end },
                { label = "Repair", icon = "fa-solid fa-wrench", on_action = function() ExecuteCommand("demo:progress") end },
                { label = "Lockpick", icon = "fa-solid fa-lock", on_action = function() ExecuteCommand("demo:skillcheck") end },
                { label = "Disabled", icon = "fa-solid fa-ban", disabled = true, description = "Not available" },
            } },
            vehicle = { title = "Vehicle", items = {
                { label = "Engine", icon = "fa-solid fa-power-off", data = { name = "Engine" }, on_action = say },
                { label = "Doors", icon = "fa-solid fa-door-open", data = { name = "Doors" }, should_close = false, on_action = say },
                { label = "Trunk", icon = "fa-solid fa-suitcase", data = { name = "Trunk" }, on_action = say },
            } },
        },
    })
end, false)