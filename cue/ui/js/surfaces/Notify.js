/*
    Notes:
    Notifications, stacked top right. The same id with the same words counts up (x2).
    Action keys are read in Lua (notify.lua), this only draws them.
*/

import { render_icon } from '../utils/icon.js';
import { on } from '../core/Router.js';

const ICONS = {
    info: 'fa-solid fa-circle-info',
    success: 'fa-solid fa-circle-check',
    error: 'fa-solid fa-circle-xmark',
    warn: 'fa-solid fa-triangle-exclamation'
};
const MAX = 5;

class Notify {
    constructor() {
        this.live = new Map();
        this.$el = $('<div class="notify"></div>').appendTo('#ui_main');
    }

    send({ id, type, icon, title = '', text = '', duration, actions }) {
        const kind = ICONS[type] ? type : 'info';
        const list = Object.values(actions || {});
        const time = duration ?? (list.length ? 10000 : 4000);
        const signature = JSON.stringify([kind, title, text]);
        const old = this.live.get(id);
        const count = old?.signature === signature ? old.count + 1 : 1;

        const $el = $(`
            <div class="notify_item notify_${kind}">
                <span class="notify_icon"></span>
                <div>
                    <div class="notify_title"></div>
                    <div class="notify_text"></div>
                    <div class="notify_actions"></div>
                </div>
                <div class="notify_bar"></div>
            </div>
        `);

        render_icon($el.find('.notify_icon'), icon, ICONS[kind]);
        $el.find('.notify_title').text(title);
        $el.find('.notify_text').text(text);
        if (count > 1) $el.find(title ? '.notify_title' : '.notify_text').append($('<b></b>').text(` x${count}`));

        list.forEach((action) => {
            const $action = $('<span class="notify_action"><span class="textui_keywrap"><kbd class="textui_key"></kbd></span><span></span></span>');
            const $wrap = $action.find('.textui_keywrap').attr('data-key', action.key);
            $wrap.find('kbd').text(action.key);
            if (action.hold) $wrap.append('<svg class="textui_ring"><rect pathLength="100"/></svg>');
            $action.children().last().text(action.label || '');
            $el.find('.notify_actions').append($action);
        });

        if (old) {
            clearTimeout(old.timer);
            old.$el.replaceWith($el.addClass('is_repeat'));
        } else {
            this.$el.append($el);
        }

        if (time > 0) $el.find('.notify_bar').css('animation-duration', `${time}ms`);
        else $el.find('.notify_bar').hide();

        const timer = time > 0 ? setTimeout(() => this.clear(id), time) : null;
        this.live.set(id, { $el, timer, signature, count, left: time > 0 ? time : null, since: Date.now() });

        while (this.live.size > MAX) {
            const oldest = [...this.live].find(([key, entry]) => key !== id && entry.left !== null);
            if (!oldest) break;
            this.clear(oldest[0]);
        }
    }

    pause(id, paused) {
        const entry = this.live.get(id);
        if (!entry || entry.left === null || !!entry.paused === paused) return;

        entry.paused = paused;
        entry.$el.find('.notify_bar').css('animation-play-state', paused ? 'paused' : 'running');

        if (paused) {
            clearTimeout(entry.timer);
            entry.left -= Date.now() - entry.since;
        } else {
            entry.since = Date.now();
            entry.timer = setTimeout(() => this.clear(id), entry.left);
        }
    }

    hold({ id, key, duration }) {
        const $wrap = this.live.get(id)?.$el.find('.textui_keywrap').filter((_, el) => el.dataset.key === String(key));
        if (!$wrap?.length) return;

        this.pause(id, !!duration);
        $wrap.removeClass('is_holding');
        if (!duration) return;

        $wrap[0].style.setProperty('--hold', `${duration}ms`);
        void $wrap[0].offsetWidth; 
        $wrap.addClass('is_holding');
    }

    clear(id) {
        const ids = id ? [id] : [...this.live.keys()];

        ids.forEach((key) => {
            const entry = this.live.get(key);
            if (!entry) return;

            clearTimeout(entry.timer);
            this.live.delete(key);
            entry.$el.addClass('is_leaving');
            setTimeout(() => entry.$el.remove(), 200);
        });
    }
}

const notify = new Notify();

on('notify:send', (msg) => notify.send(msg));
on('notify:hold', (msg) => notify.hold(msg));
on('notify:clear', (msg) => notify.clear(msg.id));