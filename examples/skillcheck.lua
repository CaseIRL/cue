--- /demo:skillcheck

RegisterCommand("demo:skillcheck", function()
    cue.skillcheck.start("demo", {
        keys = { "Q", "W", "E" },
        rounds = 4,
        mistakes = 1,
        on_success = function() cue.notify.send({ type = "success", text = "Lock opened" }) end,
        on_fail = function() cue.notify.send({ type = "error", text = "Pick snapped" }) end,
    })
end, false)