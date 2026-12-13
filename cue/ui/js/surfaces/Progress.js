/*
    Notes:
    Progress bar, bottom centre. Lua owns the timing and cancelling, this only draws.
*/

import { on } from '../core/Router.js';

class Progress {
    start({ id, label = '', duration, can_cancel }) {
        this.$el?.remove();
        this.id = id;
        this.$el = $(`
            <div class="progress">
                <div class="progress_top">
                    <span class="progress_label"></span>
                    <span class="progress_cancel">Cancel <kbd class="textui_key">X</kbd></span>
                </div>
                <div class="progress_track"><div class="progress_fill"></div></div>
            </div>
        `);

        this.$el.find('.progress_label').text(label);
        this.$el.find('.progress_cancel').toggle(can_cancel !== false);
        this.$el.find('.progress_fill').css('animation-duration', `${duration}ms`);
        this.$el.appendTo('#ui_main');
    }

    end({ id, completed }) {
        if (!this.$el || id !== this.id) return;

        const $el = this.$el;
        this.$el = null;
        $el.addClass(completed ? 'is_done' : 'is_cancelled');
        setTimeout(() => $el.remove(), 500);
    }
}

const progress = new Progress();

on('progress:start', (msg) => progress.start(msg));
on('progress:end', (msg) => progress.end(msg));