# Quick Install

This is built self-contained and can run either as a standalone resource (`cue`) or embedded inside another resource (such as `RIG`).

## 1. Download

Grab the latest release from [CaseIRL/cue](https://github.com/CaseIRL/cue/releases/latest) (or clone the repository) and place it in your server's resources folder.

## 2. Config (`cue/init.lua`)

There isn't much to configure—core settings live in `cue/init.lua` under `cue.settings`:

```lua
cue.settings = {
    debug = true,
    language = "en",
    version_check = true,
}
```

* **`debug` (`boolean`, default `true`):** Controls `cue.debug(...)` output prefixed with `^3[cue]^7` and logs warnings when a function is passed under an unsupported key (such as something other than `on_action`, `on_complete`, `on_cancel`, `on_success`, `on_fail`, or `on_close`). Set to `false` to silence debug/registry warnings.
* **`language` (`string`, default `"en"`):** Language setting in `cue.settings`.
* **`version_check` (`boolean`, default `true`):** When `true` on the server, queries the latest release from `https://api.github.com/repos/CaseIRL/cue/releases/latest` at startup and prints the status (`Up to date`, `vX.Y.Z Available`, `Unable to verify`, or `Version check disabled`).

## 3. Remove Examples (Optional)

If you don't want the demo commands (`/demo:*`) in your resource, remove or comment out the example scripts in your `fxmanifest.lua`.

## 4. Standalone vs. Embedded Setup

CUE detects how it is loaded automatically:

```lua
cue.resource_name = GetCurrentResourceName()
cue.server = IsDuplicityVersion()
cue.client = not cue.server
cue.embeded = cue.resource_name ~= "cue"
```

### Standalone (`cue`)

1. Ensure `cue` is started in your server config (`ensure cue`).
2. Call methods from other resources via `exports.cue:<method>(...)` (or `exports.cue.<method>(...)`), passing `src` as the first argument when calling from the server.

### Embedded

1. Copy CUE's files into your resource.
2. In your `fxmanifest.lua`, include `cue/init.lua` in `shared_scripts` (or `client_scripts` / `server_scripts` as appropriate) and add your UI page and NUI assets under `files` / `ui_page`.
3. Call `cue.<method>(...)` directly in Lua—exports are only registered when `not cue.embeded`.

## 5. Build Your UIs

Trigger elements and register callbacks (`on_action`, `on_complete`, `on_cancel`, `on_success`, `on_fail`, `on_close`) from client or server scripts using `cue.dialogue`, `cue.dui`, `cue.notify`, `cue.progress`, `cue.radial`, `cue.skillcheck`, `cue.textui`, and `cue.tracker`.

## 6. Preview in Browser

If you are iterating on the NUI/HTML/CSS layout outside of FiveM/RedM, you can open/preview the UI files directly in your browser.