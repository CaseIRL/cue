/*
    Notes:
    The link between the UI and Lua. There are two NUI callbacks on the Lua side (cue/init.lua):
    cue_nui_handler        every click or change. It receives the payload plus action = the label of the Lua function to run.
    cue_remove_focus   tells Lua that nothing is open any more, so it can give the mouse and keyboard back.

    In a normal browser (testing) both are only logged and a nui_callback event is fired,
    so the fake server in ui/dev can answer the way Lua would.
*/

const in_game = () => typeof GetParentResourceName === 'function';

async function post(endpoint, body) {
    const res = await fetch(`https://${GetParentResourceName()}/${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(body)
    });

    try {
        return await res.json();
    } catch {
        return null;
    }
}

export async function send_nui_callback(action, data = {}) {
    if (!in_game()) {
        console.log(`[nui] ${action}`, data);
        window.dispatchEvent(new CustomEvent('nui_callback', { detail: { action, data } }));
        return null;
    }

    return post('cue_nui_handler', { ...data, action });
}

export async function remove_focus() {
    if (!in_game()) {
        console.log('[nui] cue_remove_focus');
        window.dispatchEvent(new CustomEvent('nui_callback', { detail: { action: 'cue_remove_focus', data: {} } }));
        return null;
    }

    return post('cue_remove_focus', {});
}