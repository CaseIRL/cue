/*
    Notes:
    Key prompts in the bottom right. Display only, it never takes focus.
    Each id is its own group, so two scripts can show prompts at once.
    Showing the same id again replaces its rows.
*/

import { apply_style } from '../utils/style.js';
import { on } from '../core/Router.js';

class TextUI {
    constructor() {
        this.groups = new Map();
        this.$el = $('<div class="textui"></div>').appendTo('#ui_main');
    }

    show({ id, items = [], style = {} }) {
        let group = this.groups.get(id);

        if (!group) {
            group = { $el: $('<div class="textui_group"></div>').appendTo(this.$el), vars: [] };
            this.groups.set(id, group);
        }

        const el = group.$el[0];
        group.vars.forEach((name) => el.style.removeProperty(name));
        group.vars = apply_style(el, style);

        group.$el.empty();

        Object.values(items).forEach((item) => {
            const $row = $('<div class="textui_row"><span class="textui_label"></span></div>');
            $row.toggleClass('is_disabled', item.disabled === true);
            $row.find('.textui_label').text(item.label || '');

            if (item.key) {
                const $wrap = $('<span class="textui_keywrap"><kbd class="textui_key"></kbd></span>');
                $wrap.attr('data-key', item.key).find('kbd').text(item.key);
                if (item.hold) $wrap.append('<svg class="textui_ring"><rect pathLength="100"/></svg>');
                $row.append($wrap);
            }

            group.$el.append($row);
        });
    }

    position(position) {
        this.$el.toggleClass('is_middle', position === 'middle');
    }

    hold({ id, key, duration }) {
        const $wrap = this.groups.get(id)?.$el.find('.textui_keywrap').filter((_, el) => el.dataset.key === String(key));
        if (!$wrap?.length) return;

        $wrap.removeClass('is_holding');
        if (!duration) return;

        $wrap[0].style.setProperty('--hold', `${duration}ms`);
        void $wrap[0].offsetWidth;
        $wrap.addClass('is_holding');
    }

    hide(id) {
        const ids = id ? [id] : [...this.groups.keys()];

        ids.forEach((key) => {
            this.groups.get(key)?.$el.remove();
            this.groups.delete(key);
        });
    }
}

const textui = new TextUI();

on('textui:show', (msg) => textui.show(msg));
on('textui:hide', (msg) => textui.hide(msg.id));
on('textui:hold', (msg) => textui.hold(msg));
on('textui:position', (msg) => textui.position(msg.position));