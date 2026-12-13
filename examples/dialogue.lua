--- /demo:dialogue

RegisterCommand("demo:dialogue", function()
    local npc = ClonePed(PlayerPedId(), false, false, true)
    local spot = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 1.8, -1.0)
    SetEntityCoords(npc, spot.x, spot.y, spot.z, false, false, false, false)
    SetEntityHeading(npc, GetEntityHeading(PlayerPedId()) + 180.0)
    FreezeEntityPosition(npc, true)
    SetEntityInvincible(npc, true)

    cue.dialogue.open("demo", {
        ped = npc,
        name = "Sam",
        role = "Mechanic",
        nodes = {
            start = { text = "Alright? That motor of yours has seen better days.", options = {
                { label = "What do you mean?", next = "explain" },
                { label = "Can you fix it?", next = "price" },
                { label = "I'm just passing." },
            } },
            explain = { text = "Smoke out the back, rattle up front. Want me to keep going?", options = {
                { label = "No, just fix it.", next = "price" },
                { label = "I'll live with it." },
            } },
            price = { text = "Five hundred, and I'll start right now.", options = {
                { label = "Do it.", on_action = function() ExecuteCommand("demo:progress") end },
                { label = "Too steep.", next = "start" },
            } },
        },
        on_close = function() DeleteEntity(npc) end,
    })
end, false)