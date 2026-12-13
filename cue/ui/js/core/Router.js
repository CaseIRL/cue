/*
    Notes:
    Routes messages from Lua (cue.dispatch) to whichever UI registered the action.
    on('radial:open', fn)     handle a message
    on_escape(fn)             return true from fn if it closed something
*/

const handlers = {};
const escapes = [];

export function on(action, fn) {
    handlers[action] = fn;
}

export function on_escape(fn) {
    escapes.push(fn);
}

window.addEventListener('message', ({ data }) => {
    handlers[data?.action]?.(data);
});

window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') escapes.some((fn) => fn());
});