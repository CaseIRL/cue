--- /demo:tracker

local count

RegisterCommand("demo:tracker", function()
    if not count then
        count = 0
        return cue.tracker.set("demo", { title = "Lumberjack", tasks = {
            { id = "chop", label = "Chop wood", count = 0, max = 3 },
            { id = "sell", label = "Sell at the mill" },
        } })
    end

    count = count + 1
    if count <= 3 then return cue.tracker.task("demo", "chop", { count = count }) end

    cue.tracker.remove("demo")
    count = nil
end, false)