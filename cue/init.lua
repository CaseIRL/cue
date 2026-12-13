--- @file cue/init.lua
--- @description Main initialization file for CUE.

--- @section Namespace

cue = {}

cue.resource_name = GetCurrentResourceName()
cue.server = IsDuplicityVersion()
cue.client = not cue.server
cue.game = GetGameName()
cue.embeded = cue.resource_name ~= "cue"
cue.ui_path = "cue/ui" -- same layout standalone and embedded
cue.functions = {}

cue.manifest_id = "case-ui-cfx" -- fixed ID, independent of folder name
cue.manifest_url = ("https://raw.githubusercontent.com/caseirl/version-manifest-cfx/main/%s.json"):format(cue.manifest_id)

--- @section Resource Metadata

cue.metadata = {
    name = "cue",
    description = "Case's UI Elements.",
    version = "1.0.0",
    author = "CaseIRL",
}

--- @section Core Settings

cue.settings = {
    debug = true,
    language = "en",
    version_check = true,
}

--- @section Version Check

if cue.server then

    local function parse_version(v)
        local parts = {}
        for n in tostring(v):gsub("^v", ""):gmatch("%d+") do
            parts[#parts + 1] = tonumber(n)
        end
        return parts
    end

    local function compare(a, b)
        local x, y = parse_version(a), parse_version(b)
        for i = 1, math.max(#x, #y) do
            local p, q = x[i] or 0, y[i] or 0
            if p ~= q then return p > q and 1 or -1 end
        end
        return 0
    end

    --- Collects every version newer than current, oldest first.
    local function collect_changelog(manifest, current)
        local newer = {}
        for version, data in pairs(manifest.versions) do
            if compare(version, current) > 0 then
                newer[#newer + 1] = { version = version, data = data }
            end
        end
        table.sort(newer, function(a, b) return compare(a.version, b.version) < 0 end)
        return newer
    end

    local function render_startup(status, manifest)
        local current = cue.metadata.version
        local mode = cue.embeded and (" ^5(" .. cue.resource_name .. ")^7") or ""
        local tags = {
            disabled = "^3[Version check disabled]^7",
            unknown = "^8[Unable to verify]^7",
            current = "^2[Up to date]^7",
            outdated = manifest and ("^3[v" .. manifest.latest .. " available]^7") or "",
        }

        print(("^7[%s]^2 v%s^7%s %s"):format(cue.metadata.name, current, mode, tags[status]))

        if status ~= "outdated" or not manifest then return end

        for _, entry in ipairs(collect_changelog(manifest, current)) do
            print(("^3[%s] v%s^7"):format(cue.metadata.name, entry.version))
            for _, line in ipairs(entry.data.changelog or {}) do
                print(("  ^7- %s"):format(line))
            end
        end

        local latest = manifest.versions[manifest.latest]
        if latest and latest.download then
            print(("^3[%s] Update: ^5%s^7"):format(cue.metadata.name, latest.download))
        end
    end

    local function check_manifest()
        if not cue.settings.version_check then
            return render_startup("disabled")
        end

        PerformHttpRequest(cue.manifest_url, function(status, body)
            if status ~= 200 then return render_startup("unknown") end

            local ok, manifest = pcall(json.decode, body or "")
            if not ok or type(manifest) ~= "table"
                or type(manifest.latest) ~= "string"
                or type(manifest.versions) ~= "table" then
                return render_startup("unknown")
            end

            local outdated = compare(manifest.latest, cue.metadata.version) > 0
            render_startup(outdated and "outdated" or "current", manifest)
        end, "GET", "", { ["User-Agent"] = "CUE-VersionChecker" })
    end

    check_manifest()

end

--- @section Debug

function cue.debug(...)
    if not cue.settings.debug then return end

    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring((select(i, ...)))
    end

    print(("^3[%s]^7 %s"):format(cue.metadata.name, table.concat(parts, " ")))
end

--- @section Function Registry

local ACTION_KEYS = {
    on_action = "action",
    on_select = "on_select",
    on_close = "on_close",
}

cue.function_src = {}
cue.owners = {}

local function is_callable(v)
    if type(v) == "function" then return true end
    if type(v) ~= "table" then return false end

    local mt = getmetatable(v)
    return (mt and mt.__call ~= nil) or v.__cfx_functionReference ~= nil
end

function cue.has_function(label)
    return cue.functions[label] ~= nil
end

function cue.register_function(label, fn, src)
    cue.functions[label] = fn
    if cue.server then cue.function_src[label] = src or -1 end
end

function cue.call_registered_function(label, data, source)
    local fn = cue.functions[label]
    if not fn then return false end
    return fn(data, source)
end

function cue.sanitize(data, path, labels, src)
    path = path or "root"
    local out = {}

    for k, v in pairs(data) do
        local out_key = ACTION_KEYS[k]
        local p = (("%s_%s"):format(path, tostring(k)):gsub("[^%w_]", ""))

        if out_key and is_callable(v) then
            cue.register_function(p, v, src)
            if labels then labels[p] = true end
            out[out_key] = p
        elseif type(v) == "table" then
            out[k] = cue.sanitize(v, p, labels, src)
        elseif type(v) == "function" then
            cue.debug(("ignored a function under '%s' (use one of: on_action, on_select, on_close)"):format(tostring(k)))
        else
            out[k] = v
        end
    end

    return out
end

local function owner_key(src)
    return tostring(src or "client")
end

local function release_labels(labels)
    for label in pairs(labels) do
        cue.functions[label] = nil
        cue.function_src[label] = nil
    end
end

function cue.prepare(src, id, data, append)
    local key = owner_key(src)
    cue.owners[key] = cue.owners[key] or {}

    local labels = cue.owners[key][id]
    if labels and not append then release_labels(labels) end
    if not labels or not append then labels = {} end

    local root = cue.server and ("p%s_%s"):format(tostring(src), id) or id
    local out = cue.sanitize(data, (root:gsub("[^%w_]", "")), labels, src)

    cue.owners[key][id] = labels
    return out
end

function cue.release(src, id)
    local key = owner_key(src)
    local owned = cue.owners[key]
    if not owned then return end

    if id then
        if owned[id] then release_labels(owned[id]) end
        owned[id] = nil
    else
        for _, labels in pairs(owned) do release_labels(labels) end
        cue.owners[key] = nil
    end
end

--- @section Messages

function cue.args(...)
    if cue.server then return ... end
    return nil, ...
end

function cue.dispatch(src, message)
    if cue.server then
        TriggerClientEvent(cue.resource_name .. ":client:cue_message", src, message)
    else
        cue.receive(message)
    end
end

--- @section Server

if cue.server then

    RegisterNetEvent(cue.resource_name .. ":server:cue_nui_handler", function(data)
        local src = source
        if type(data) ~= "table" or not data.action then return end

        local owner = cue.function_src[data.action]
        if owner == nil or (owner ~= -1 and owner ~= src) then return end

        local ok, err = pcall(cue.call_registered_function, data.action, data, src)
        if not ok then
            print(("^1[%s] function '%s' failed for source %s: %s^7"):format(cue.metadata.name, data.action, src, err))
        end
    end)

    AddEventHandler("playerDropped", function()
        cue.release(source)
    end)

end

--- @section Client

if cue.client then

    --- Messages only take NUI focus when they ask for it (`focus = true`).
    function cue.receive(message)
        if message.focus then SetNuiFocus(true, true) end
        SendNUIMessage(message)
    end

    RegisterNetEvent(cue.resource_name .. ":client:cue_message", function(message)
        if type(message) == "table" then cue.receive(message) end
    end)

    RegisterNUICallback("cue_nui_handler", function(data, cb)
        if type(data) ~= "table" or not data.action then
            return cb(false)
        end

        if cue.has_function(data.action) then
            local ok, err = pcall(cue.call_registered_function, data.action, data)
            if not ok then
                print(("^1[%s] function '%s' failed: %s^7"):format(cue.metadata.name, data.action, err))
            end
        else
            TriggerServerEvent(cue.resource_name .. ":server:cue_nui_handler", data)
        end

        if data.should_close then SetNuiFocus(false, false) end
        cb(true)
    end)

    RegisterNUICallback("cue_remove_focus", function(_, cb)
        SetNuiFocus(false, false)
        cb(true)
    end)

    AddEventHandler("onResourceStop", function(resource)
        if resource == cue.resource_name then SetNuiFocus(false, false) end
    end)

end