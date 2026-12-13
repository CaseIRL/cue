/*
    Notes:
    Rust style radial menu. Menus are a flat list keyed by id; an item opens another with submenu = 'id'.
    Hover by direction, click to pick. Centre click, right click or Escape goes back, then closes.
*/

import { send_nui_callback, remove_focus } from '../utils/nui.js';
import { render_icon } from '../utils/icon.js';
import { apply_style, merge_style } from '../utils/style.js';
import { on, on_escape } from '../core/Router.js';

const R = 248;
let current = null;

const point = (r, a) => `${r * Math.cos(a)} ${r * Math.sin(a)}`;

function wedge(start, end, inner, gap) {
    const o = gap / 2 / R;
    const i = gap / 2 / inner;
    const large = end - start > Math.PI ? 1 : 0;
    return `M ${point(R, start + o)} A ${R} ${R} 0 ${large} 1 ${point(R, end - o)}
            L ${point(inner, end - i)} A ${inner} ${inner} 0 ${large} 0 ${point(inner, start + i)} Z`;
}

class Radial {
    constructor(id, data) {
        const options = data.options || {};
        this.id = id;
        this.menus = data.menus || {};
        this.start = data.menu || 'main';
        this.history = [this.start];
        this.on_close = options.on_close || null;
        this.escape = options.escape !== false;
        this.style = merge_style({}, options.style || {});
        this.hover = -1;

        this.$el = $(`
            <div class="radial">
                <div class="radial_ring">
                    <svg viewBox="-250 -250 500 500"></svg>
                    <div class="radial_items"></div>
                    <div class="radial_hub">
                        <div class="radial_hub_icon"></div>
                        <div class="radial_title"></div>
                        <div class="radial_text"></div>
                        <div class="radial_hint"></div>
                    </div>
                </div>
            </div>
        `).appendTo('#ui_focus');

        apply_style(this.$el[0], this.style);

        this.$el.on('mousemove', (e) => this.set_hover(this.index_at(e)));
        this.$el.on('click', (e) => this.pick(this.index_at(e)));
        this.$el.on('contextmenu', (e) => {
            e.preventDefault();
            this.back();
        });

        this.render();
    }

    get menu() {
        return this.menus[this.history.at(-1)] || {};
    }

    get items() {
        return Object.values(this.menu.items || {});
    }

    css_number(name, fallback) {
        const n = parseFloat(getComputedStyle(this.$el[0]).getPropertyValue(name));
        return Number.isFinite(n) ? n : fallback;
    }

    render() {
        const items = this.items;
        const step = (Math.PI * 2) / Math.max(items.length, 1);
        const gap = items.length > 1 ? this.css_number('--radial-gap', 4) : 0;
        this.inner = R * this.css_number('--radial-inner', 0.5);

        const $items = this.$el.find('.radial_items').empty();
        let paths = '';

        items.forEach((item, n) => {
            const mid = n * step - Math.PI / 2;
            const sweep = items.length === 1 ? step - 0.001 : step;
            const off = item.disabled ? ' is_disabled' : '';
            paths += `<path class="radial_segment${off}" d="${wedge(mid - step / 2, mid - step / 2 + sweep, this.inner, gap)}"/>`;

            const r = (R + this.inner) / 2 / 500 * 100;
            const $item = $(`<div class="radial_item${off}"><div class="radial_icon"></div><span></span></div>`)
                .css({ left: `${50 + r * Math.cos(mid)}%`, top: `${50 + r * Math.sin(mid)}%` });

            render_icon($item.find('.radial_icon'), item.icon);
            $item.find('span').text(item.label || '');
            $items.append($item);
        });

        this.$el.find('svg').html(paths);
        this.hover = -1;
        this.render_hub();
    }

    index_at(e) {
        const box = this.$el.find('.radial_ring')[0].getBoundingClientRect();
        const x = e.clientX - box.left - box.width / 2;
        const y = e.clientY - box.top - box.height / 2;
        const count = this.items.length;

        if (!count || Math.hypot(x, y) < (this.inner / 500) * box.width) return -1;

        const step = (Math.PI * 2) / count;
        const angle = Math.atan2(y, x) + Math.PI / 2;
        return (Math.round(angle / step) + count) % count;
    }

    set_hover(index) {
        if (index === this.hover) return;
        this.hover = index;
        this.$el.find('.radial_segment').removeClass('is_hover').eq(index >= 0 ? index : this.items.length).addClass('is_hover');
        this.$el.find('.radial_item').removeClass('is_hover').eq(index >= 0 ? index : this.items.length).addClass('is_hover');
        this.render_hub();
    }

    render_hub() {
        const item = this.items[this.hover];
        const nested = this.history.length > 1;

        render_icon(this.$el.find('.radial_hub_icon'), item?.icon);
        this.$el.find('.radial_title').text(item ? item.label || '' : this.menu.title || '');
        this.$el.find('.radial_text').text(item?.description || '');
        this.$el.find('.radial_hint').text(item ? '' : nested ? 'Click to go back' : 'Click to close');
    }

    async pick(index) {
        if (index < 0) return this.back();

        const item = this.items[index];
        if (!item || item.disabled) return;

        if (item.submenu) {
            if (!this.menus[item.submenu]) return console.warn(`[radial] no menu "${item.submenu}"`);
            this.history.push(item.submenu);
            return this.render();
        }

        const payload = { ...item.data, id: this.id, item: item.id };
        if (item.should_close !== false) await this.close();
        if (item.action) send_nui_callback(item.action, payload);
    }

    back() {
        if (this.history.length > 1) {
            this.history.pop();
            this.render();
        } else {
            this.close();
        }
    }

    update(data) {
        Object.assign(this.menus, data.menus || {});
        if (data.options?.style) {
            this.style = merge_style(this.style, data.options.style);
            apply_style(this.$el[0], this.style);
        }
        if (data.menu) this.history = data.menu === this.start ? [this.start] : [this.start, data.menu];
        this.render();
    }

    destroy() {
        this.$el.remove();
        if (current === this) current = null;
    }

    async close(silent = false) {
        this.destroy();
        await remove_focus();
        if (!silent && this.on_close) send_nui_callback(this.on_close, { id: this.id });
    }
}

on('radial:open', (msg) => {
    current?.destroy();
    current = new Radial(msg.id, msg);
});

on('radial:update', (msg) => {
    if (current?.id === msg.id) current.update(msg);
});

on('radial:close', (msg) => {
    if (current?.id === msg.id) current.close(true);
});

on_escape(() => {
    if (!current?.escape) return false;
    current.back();
    return true;
});