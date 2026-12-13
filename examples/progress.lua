--- /demo:progress

RegisterCommand("demo:progress", function()
    local started = cue.progress.start("demo", {
        label = "Repairing engine",
        duration = 5000,
        anim = cue.game == "fivem" and { dict = "mini@repair", name = "fixing_a_player" } or nil,
        disable = { move = true, combat = true },
        on_complete = function() cue.notify.send({ type = "success", text = "Repaired" }) end,
        on_cancel = function() cue.notify.send({ type = "error", text = "Cancelled" }) end,
    })

    if not started then cue.notify.send({ type = "warn", text = "Already busy" }) end
end, false)