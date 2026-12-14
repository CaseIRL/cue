# CUE - Case's UI Elements

CUE is exactly what it's named, it's my UI elements library for handling all the smaller, everyday HUD and interaction UIs on CFX (FiveM/RedM) platforms.

While CUP handles full panels and menus, CUE covers all the standalone elements—notifications, progress bars, radial menus, dialogue, skillchecks, text UI, 3D DUIs, and task trackers.

It has been designed to be run either standalone through `exports` or embedded into your resources.

## Screenshots

<details>
<summary>Show screenshots</summary>

<img width="1280" height="720" alt="cue_radial" src="https://github.com/user-attachments/assets/bc88a847-be06-43e0-99b0-6041b4f1b361" />
<img width="1280" height="720" alt="cue_skillcheck" src="https://github.com/user-attachments/assets/edb7602d-1abe-4ee3-ad18-e7dceb62433c" />
<img width="1280" height="720" alt="cue_textui" src="https://github.com/user-attachments/assets/d900618a-e02d-4443-9098-c96a5389a118" />
<img width="1280" height="720" alt="cue_dialogue" src="https://github.com/user-attachments/assets/ea7094e3-f758-460c-b546-9c79266040e7" />
<img width="1280" height="720" alt="cue_tracker" src="https://github.com/user-attachments/assets/b5674b5e-693a-43a4-8cb3-4bd3a0c7b89c" />
<img width="1280" height="720" alt="cue_notify" src="https://github.com/user-attachments/assets/8c352270-ca2c-43d0-9a9f-02f5407e65ad" />

</details>

## What's The Point?

FiveM/RedM loads a separate `ui_page` for each resource using one.
This creates memory buildup. Running one unified `ui_page` to handle all of a server's UI elements is just smart.

A by-product of this is having a unified look and feel to the entire server or a catalogue of scripts, whilst having one single location to modify themes.

My plan for this is to use it alongside CUP in all future script updates where it will be required standalone, and to embed CUE inside RIG plus any additional framework/game build ideas I have. Doing this will allow everything I make to run through a single UI setup which tbh? That's just way easier for me to maintain.

## Current Elements

* **Dialogue** (`cue.dialogue`) - Branching NPC conversation trees with camera/ped focus and action callbacks
* **3D DUI** (`cue.dui`) - World-space interactive prompts with dynamic values, progress bars, and tap/hold keybinds
* **Notify / Toasts** (`cue.notify`) - Toast notifications with types, persistent durations, and interactive key actions
* **Progress** (`cue.progress`) - Timed progress bars with animation support, control locks, and completion/cancel callbacks
* **Radial** (`cue.radial`) - Multi-level circular action menus with nested submenus, descriptions, icons, and custom data payloads
* **Skillcheck** (`cue.skillcheck`) - Multi-round key-press minigames with configurable keys and mistake allowances
* **Text UI** (`cue.textui`) - Screen-space keybind prompts supporting instant tap and timed hold actions
* **Tracker** (`cue.tracker`) - On-screen objective/task lists with live progress counters and dynamic updates

## API

Every `cue.*` method works on both **client** and **server**. 

When called on the **server**, pass `src` (player server ID) as the first argument.

When running standalone (`cue` resource), call via `exports.cue:<method>(...)` (or `exports.cue.<method>(...)`). When embedded, call `cue.<method>(...)` directly.

### Dialogue

* `cue.dialogue.open(id, data)` / `cue.dialogue.open(src, id, data)` - Opens a branching NPC dialogue tree with `nodes`, `ped`, `name`, `role`, and `on_close`.
* `cue.dialogue.close(id?)` / `cue.dialogue.close(src, id?)` - Closes the active dialogue.

### 3D DUI

* `cue.dui.add(data)` / `cue.dui.add(src, data)` - Spawns a 3D world-space UI prompt at `coords` with `keys`, `progressbars`, and `values`.
* `cue.dui.update(id, data)` / `cue.dui.update(src, id, data)` - Updates values, progress bars, or properties on an existing 3D DUI.
* `cue.dui.remove(id)` / `cue.dui.remove(src, id)` - Removes a 3D DUI by ID.

### Notify / Toasts

* `cue.notify.send(opts)` / `cue.notify.send(src, opts)` - Sends a toast notification (`type`: `"info" | "success" | "error" | "warn"`, `duration` in ms, `0` stays until dismissed, plus optional `actions` keybinds).
* `cue.notify.clear(id?)` / `cue.notify.clear(src, id?)` - Clears active notifications, or a specific one by `id`.

### Progress

* `cue.progress.start(id, opts)` / `cue.progress.start(src, id, opts)` - Starts a timed progress bar (`duration`, `anim`, `disable`, `on_complete`, `on_cancel`). Returns `false` if already busy.
* `cue.progress.cancel(id?)` / `cue.progress.cancel(src, id?)` - Cancels an active progress bar.

### Radial

* `cue.radial.open(id, data)` / `cue.radial.open(src, id, data)` - Opens a radial menu with `menus` (supports nested `submenu` routing, `disabled` items, and `should_close`).
* `cue.radial.close(id?)` / `cue.radial.close(src, id?)` - Closes the active radial menu.

### Skillcheck

* `cue.skillcheck.start(id, opts)` / `cue.skillcheck.start(src, id, opts)` - Starts a key-press skillcheck (`keys`, `rounds`, `mistakes`, `on_success`, `on_fail`).
* `cue.skillcheck.cancel(id?)` / `cue.skillcheck.cancel(src, id?)` - Cancels an active skillcheck.

### Text UI

* `cue.textui.show(id, data)` / `cue.textui.show(src, id, data)` - Shows screen-space keybind prompts (`items` with `key`, `label`, optional `hold` time, and `should_close`).
* `cue.textui.hide(id?)` / `cue.textui.hide(src, id?)` - Hides the active Text UI.

### Tracker

* `cue.tracker.set(id, data)` / `cue.tracker.set(src, id, data)` - Creates or replaces an objective tracker with a `title` and `tasks` list.
* `cue.tracker.task(id, task_id, data)` / `cue.tracker.task(src, id, task_id, data)` - Updates an individual task inside a tracker (e.g. `count`).
* `cue.tracker.remove(id)` / `cue.tracker.remove(src, id)` - Removes a tracker by ID.

### Callback Keys

Pass functions directly in your definitions—CUE registers and routes them automatically:

* `on_action` - Triggered when selecting a dialogue option, radial item, Text UI keybind, 3D DUI keybind, or notification action.
* `on_complete` - Triggered when a progress bar finishes (`cue.progress`).
* `on_cancel` - Triggered when a progress bar is cancelled (`cue.progress`).
* `on_success` - Triggered when all skillcheck rounds are passed (`cue.skillcheck`).
* `on_fail` - Triggered when a skillcheck fails (`cue.skillcheck`).
* `on_close` - Triggered when a dialogue is closed by the player (`cue.dialogue`).

## Contributions

I'm not currently looking for contributions, as CUE is primarily a personal UI kit.
That said, I'm a big supporter of open source. You're more than welcome to fork the project and experiment with it.

## Support

If you need help with this resource or any of my other CFX resources. Discord is the best place to go. 

[CaseIRL Discord](https://discord.com/invite/MUckUyS5Kq)

## License

CUE is released under the [MIT License](https://github.com/CaseIRL/cue/blob/main/LICENSE).

You are free to use CUE inside your own projects, just keep it in mind it may change frequently as my own needs for it grow.
