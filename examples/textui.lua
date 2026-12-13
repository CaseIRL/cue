--- /demo:textui

local shown = false

RegisterCommand("demo:textui", function()
    shown = not shown
    if not shown then return cue.textui.hide("demo") end

    cue.textui.show("demo", { items = {
        { key = "E", label = "Use", on_action = function() cue.notify.send({ text = "Tapped E" }) end },
        { key = "G", label = "Drop", hold = 1500, should_close = true, on_action = function()
            shown = false
            cue.notify.send({ type = "success", text = "Held G" })
        end },
    } })
end, false)