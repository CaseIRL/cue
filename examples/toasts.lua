--- /demo:notify or /demo:toasts

local function demo()
    cue.notify.send({ type = "success", title = "Purchased", text = "3x Bread" })
    cue.notify.send({ type = "error", title = "Failed", text = "Not enough cash" })

    cue.notify.send({ id = "demo_trade", title = "Trade request", text = "Sam wants to trade", actions = {
        { key = "H", label = "Accept", hold = 1000, on_action = function() cue.notify.send({ type = "success", text = "Accepted" }) end },
        { key = "N", label = "Decline", on_action = function() cue.notify.send({ type = "warn", text = "Declined" }) end },
    } })

    cue.notify.send({ id = "demo_impound", type = "warn", title = "Vehicle impounded", text = "Stays until dismissed", duration = 0, actions = {
        { key = "R", label = "Dismiss", hold = 1500, on_action = function() cue.notify.send({ text = "Dismissed" }) end },
    } })
end

RegisterCommand("demo:notify", demo, false)
RegisterCommand("demo:toasts", demo, false)