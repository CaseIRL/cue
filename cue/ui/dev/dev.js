/*
    Notes:
    Browser preview only. Sends the same messages Lua would.
    R reopens the radial. Tap E to use, hold G to drop. V toggles the vehicle position.
    M shows notifications: hold Y to accept, tap N to decline.
*/

const send = (msg) => window.postMessage(msg, '*');

const demo = {
    action: 'radial:open',
    id: 'player',
    menus: {
        main: {
            title: 'Actions',
            items: [
                { label: 'Vehicle', icon: 'fa-solid fa-car', submenu: 'vehicle', description: 'Doors and engine' },
                { label: 'Inventory', icon: 'fa-solid fa-box-open', action: 'inventory' },
                { label: 'Emotes', icon: 'fa-solid fa-person-walking', action: 'emotes' },
                { label: 'Phone', icon: 'fa-solid fa-mobile-screen', action: 'phone' },
                { label: 'Give cash', icon: 'fa-solid fa-money-bill', disabled: true, description: 'Nobody is nearby' },
                { label: 'ID card', icon: 'fa-solid fa-id-card', action: 'id_card' }
            ]
        },
        vehicle: {
            title: 'Vehicle',
            items: [
                { label: 'Engine', icon: 'fa-solid fa-power-off', action: 'engine' },
                { label: 'Doors', icon: 'fa-solid fa-door-open', action: 'doors', should_close: false },
                { label: 'Trunk', icon: 'fa-solid fa-suitcase', action: 'trunk' }
            ]
        }
    }
};

const prompts = [
    { key: 'E', label: 'Use' },
    { key: 'G', label: 'Drop', hold: 1500 }
];

const invite = [
    { key: 'Y', label: 'Accept', hold: 1000, surface: 'notify', id: 'trade' },
    { key: 'N', label: 'Decline', surface: 'notify', id: 'trade' }
];

const report = [{ key: 'H', label: 'Dismiss', hold: 1500, surface: 'notify', id: 'report' }];

function show_notifications() {
    send({ action: 'notify:send', id: 'report', type: 'warn', title: 'Vehicle impounded', text: 'Stays until you dismiss it', duration: 0, actions: report });
    send({ action: 'notify:send', id: 'bought', type: 'success', title: 'Purchased', text: '3x Bread' });
    send({ action: 'notify:send', id: 'trade', title: 'Trade request', text: 'Sam wants to trade', actions: invite });
}

// stands in for the key loop in textui.lua
const timers = {};

const find_prompt = (key) => [...prompts, ...invite, ...report].find((p) => p.key === key);

const ring = (p, duration) => send({ action: `${p.surface || 'textui'}:hold`, id: p.id || 'demo', key: p.key, duration });

function done(p, how) {
    console.log(`[dev] ${p.label} (${how})`);
    if (p.surface === 'notify') send({ action: 'notify:clear', id: p.id });
}

function release(key) {
    if (!timers[key]) return;
    clearTimeout(timers[key]);
    delete timers[key];
    ring(find_prompt(key), 0);
}

window.addEventListener('keydown', (e) => {
    if (e.repeat) return;
    if (e.key.toLowerCase() === 'r') return send(demo);
    if (e.key.toLowerCase() === 'm') return show_notifications();

    const prompt = find_prompt(e.key.toUpperCase());
    if (!prompt) return;
    if (!prompt.hold) return done(prompt, 'tap');

    ring(prompt, prompt.hold);
    timers[prompt.key] = setTimeout(() => {
        release(prompt.key);
        done(prompt, 'held');
    }, prompt.hold);
});

window.addEventListener('keyup', (e) => release(e.key.toUpperCase()));
window.addEventListener('blur', () => Object.keys(timers).forEach(release));

let middle = false;
window.addEventListener('keydown', (e) => {
    if (e.key.toLowerCase() !== 'v' || e.repeat) return;
    middle = !middle;
    send({ action: 'textui:position', position: middle ? 'middle' : 'bottom' });
});

document.body.classList.add('dev');
send({ action: 'textui:show', id: 'demo', items: prompts });
send(demo);
show_notifications();

// progress: P starts, X cancels
let progress_timer = null;

function end_progress(completed) {
    if (!progress_timer) return;
    clearTimeout(progress_timer);
    progress_timer = null;
    send({ action: 'progress:end', id: 'repair', completed });
    console.log(`[dev] progress ${completed ? 'completed' : 'cancelled'}`);
}

window.addEventListener('keydown', (e) => {
    const key = e.key.toLowerCase();
    if (key === 'x') end_progress(false);
    if (key === 'p') start_progress();
});

function start_progress() {
    if (progress_timer) return;
    send({ action: 'progress:start', id: 'repair', label: 'Repairing engine', duration: 5000 });
    progress_timer = setTimeout(() => end_progress(true), 5000);
}

start_progress();

// skill check: press K, then the shown keys (Q, W, E)
window.addEventListener('keydown', (e) => {
    if (e.key.toLowerCase() !== 'k' || e.repeat) return;
    send({ action: 'skillcheck:start', id: 'lockpick', keys: ['Q', 'W', 'E'], rounds: 4, mistakes: 1 });
});

// dialogue: press T
window.addEventListener('keydown', (e) => {
    if (e.key.toLowerCase() !== 't' || e.repeat) return;
    send({
        action: 'dialogue:open', id: 'sam', name: 'Sam', role: 'Mechanic',
        nodes: {
            start: { text: 'Alright? That motor of yours has seen better days.', options: [
                { label: 'Can you fix it?', next: 'price' },
                { label: "I'm just passing." }
            ] },
            price: { text: "Five hundred, and I'll start right now.", options: [
                { label: 'Do it.', action: 'repair' },
                { label: 'Too steep.', next: 'start' }
            ] }
        }
    });
});

// task tracker: shows on load, J adds wood
let wood = 0;
send({ action: 'tracker:set', id: 'wood', title: 'Lumberjack', tasks: [
    { id: 'chop', label: 'Chop wood', count: 3, max: 3 },
    { id: 'sell', label: 'Sell at the mill' }
] });
window.addEventListener('keydown', (e) => {
    if (e.key.toLowerCase() !== 'j' || e.repeat) return;
    send({ action: 'tracker:task', id: 'wood', task: 'chop', changes: { count: ++wood } });
});