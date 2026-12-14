# Examples

Below are practical examples for every module included in CUE.

---

## Dialogue (`cue.dialogue`)

Creates a branching NPC dialogue interaction. Supports nested `nodes`, custom labels, `next` node routing, and `on_action` / `on_close` callbacks.

```lua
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
```

---

## 3D DUI (`cue.dui`)

Renders an interactive 3D UI element at world coordinates. Supports tap/hold keybinds, progress bars, key-value displays, and live updates via `cue.dui.update`.

```lua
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
```

---

## Progress Bar (`cue.progress`)

Starts a timed progress bar. Returns `false` if a progress bar is already active. Supports animations, control locks, and completion/cancellation callbacks.

```lua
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
```

---

## Radial Menu (`cue.radial`)

Opens a circular action menu with support for nested submenus, custom data payloads, disabled states, and `should_close` toggles.

```lua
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
```

---

## Skillcheck (`cue.skillcheck`)

Triggers a multi-round key-press minigame with configurable keys, round counts, and allowed mistakes.

```lua
RegisterCommand("demo:skillcheck", function()
    cue.skillcheck.start("demo", {
        keys = { "Q", "W", "E" },
        rounds = 4,
        mistakes = 1,
        on_success = function() cue.notify.send({ type = "success", text = "Lock opened" }) end,
        on_fail = function() cue.notify.send({ type = "error", text = "Pick snapped" }) end,
    })
end, false)
```

---

## Text UI (`cue.textui`)

Displays on-screen keybind prompts. Supports instant tap actions, timed `hold` actions, and automatic closing via `should_close`.

```lua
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
```

---

## Notifications / Toasts (`cue.notify`)

Sends toast notifications. Supports standard types (`success`, `error`, `warn`), persistent notifications (`duration = 0`), and interactive key actions.

```lua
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
```

---

## Task Tracker (`cue.tracker`)

Displays a persistent objective/task list on screen. Individual task progress can be updated dynamically with `cue.tracker.task`.

```lua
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
```