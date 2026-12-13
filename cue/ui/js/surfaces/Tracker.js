/*
    Notes:
    Objective lists on the left. Never takes focus. A task is done when done = true or count reaches max.
*/

import { on } from '../core/Router.js';

class Tracker {
    constructor() {
        this.lists = new Map();
        this.$el = $('<div class="tracker"></div>').appendTo('#ui_main');
    }

    set({ id, title = '', tasks }) {
        let list = this.lists.get(id);

        if (!list) {
            list = { $el: $('<div class="tracker_list"></div>').appendTo(this.$el) };
            this.lists.set(id, list);
        }

        list.title = title;
        list.tasks = Object.values(tasks || {}).map((task) => ({ ...task }));
        this.render(list);
    }

    task({ id, task, changes }) {
        const list = this.lists.get(id);
        const found = list?.tasks.find((t) => t.id === task);
        if (!found) return;

        Object.assign(found, changes);
        this.render(list);
    }

    render(list) {
        list.$el.empty().append($('<div class="tracker_title"></div>').text(list.title));

        list.tasks.forEach((task) => {
            const done = task.done ?? (task.max ? (task.count || 0) >= task.max : false);
            const $task = $('<div class="tracker_task"><i></i><span></span><b></b></div>').toggleClass('is_done', done);
            $task.find('span').text(task.label || '');
            if (task.max) $task.find('b').text(`${Math.min(task.count || 0, task.max)}/${task.max}`);
            list.$el.append($task);
        });
    }

    remove(id) {
        const ids = id ? [id] : [...this.lists.keys()];

        ids.forEach((key) => {
            this.lists.get(key)?.$el.remove();
            this.lists.delete(key);
        });
    }
}

const tracker = new Tracker();

on('tracker:set', (msg) => tracker.set(msg));
on('tracker:task', (msg) => tracker.task(msg));
on('tracker:remove', (msg) => tracker.remove(msg.id));