--- @file src/surfaces/tracker.lua
--- @description Task tracker. Display only, your script keeps the progress. Server calls take `src` first.
--[[
    cue.tracker.set("wood", { title = "Lumberjack", tasks = {
        { id = "chop", label = "Chop wood", count = 0, max = 10 },
        { id = "sell", label = "Sell at the mill" },
    } })
    cue.tracker.task("wood", "chop", { count = 3 })
    cue.tracker.remove("wood")
]]

cue.tracker = {}

function cue.tracker.set(src_or_id, id_or_data, data)
    local src, id, opts = cue.args(src_or_id, id_or_data, data)
    if type(id) ~= "string" or type(opts) ~= "table" then return false end

    cue.dispatch(src, { action = "tracker:set", id = id, title = opts.title, tasks = opts.tasks or {} })
    return true
end

function cue.tracker.task(src_or_id, id_or_task, task_or_changes, changes)
    local src, id, task_id, patch = cue.args(src_or_id, id_or_task, task_or_changes, changes)
    if type(id) ~= "string" or not task_id or type(patch) ~= "table" then return false end

    cue.dispatch(src, { action = "tracker:task", id = id, task = task_id, changes = patch })
    return true
end

function cue.tracker.remove(src_or_id, id)
    local src, tracker_id = cue.args(src_or_id, id)
    cue.dispatch(src, { action = "tracker:remove", id = tracker_id })
    return true
end

exports("tracker_set", cue.tracker.set)
exports("tracker_task", cue.tracker.task)
exports("tracker_remove", cue.tracker.remove)