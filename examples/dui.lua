--- /demo:dui

local active = false

RegisterCommand("demo:dui", function()
    active = not active
    if not active then return cue.dui.remove("demo") end

    local coords = GetEntityCoords(PlayerPedId())

    cue.dui.add({
        id = "demo",
        coords = vector3(coords.x, coords.y + 1.0, coords.z),
        header = "Some Test Dui",
        icon = "fa-solid fa-star",
        keys = {
            { key = "e", label = "Interact", on_action = function()
                cue.dui.update("demo", { additional = { values = { rank = { label = "Rank", value = "Captain" } } } })
            end },
            { key = "g", label = "Hold me", hold = 1500, on_action = function() cue.notify.send({ text = "Alternate" }) end },
        },
        additional = {
            progressbars = { strength = { label = "Strength", value = 75 }, agility = { label = "Agility", value = 50 } },
            values = { rank = { label = "Rank", value = "Sergeant" } },
        },
    })
end, false)