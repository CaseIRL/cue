/*
    Notes:
    The card drawn on an in-world DUI: header, progress bars, values and keys.
    Runs on its own page (ui/dui/dui.html), not through the router.
*/

import { apply_style } from '../utils/style.js';

export class Dui {
    constructor(options = {}) {
        this.header = options.header || 'Header Missing';
        this.icon = options.icon || null;
        this.image = options.image || null;
        this.keys = Object.values(options.keys || {});
        this.progressbars = Object.values(options.additional?.progressbars || {});
        this.values = Object.values(options.additional?.values || {});
        this.style = options.style || {};

        this.build();
    }

    build() {
        this.$el = $('<div class="card"></div>');
        apply_style(this.$el[0], this.style);

        this.build_header();
        this.build_bars();
        this.build_values();
        this.build_keys();

        $('#dui').empty().append(this.$el);
    }

    build_header() {
        const $head = $('<div class="head"></div>');
        if (this.icon) $head.append($('<i></i>').addClass(this.icon));
        else if (this.image) $head.append($('<img>').attr('src', this.image));
        this.$el.append($head.append($('<span></span>').text(this.header)));
    }

    build_bars() {
        if (!this.progressbars.length) return;
        const $bars = $('<div class="bars"></div>');

        this.progressbars.forEach((bar) => {
            const value = Math.max(0, Math.min(100, Number(bar.value) || 0));
            const $bar = $('<div class="bar"><div class="bar_top"><span></span><b></b></div><div class="track"><div class="fill"></div></div></div>');
            $bar.find('span').text(bar.label);
            $bar.find('b').text(`${value}%`);
            $bar.find('.fill').css('width', `${value}%`);
            $bars.append($bar);
        });

        this.$el.append($bars);
    }

    build_values() {
        if (!this.values.length) return;
        const $values = $('<div class="values"></div>');

        this.values.forEach((v) => {
            const $value = $('<div class="value"><b></b><span></span></div>');
            $value.find('b').text(`${v.label}: `);
            $value.find('span').text(v.value);
            $values.append($value);
        });

        this.$el.append($values);
    }

    build_keys() {
        if (!this.keys.length) return;
        const $keys = $('<div class="keys"></div>');

        this.keys.forEach((k) => {
            const $key = $('<div class="key"><span class="keywrap"><kbd></kbd></span><span class="label"></span></div>');
            $key.find('kbd').text(k.key);
            $key.find('.label').text(k.label);
            $key.find('.keywrap').attr('data-key', k.key);
            if (k.hold) $key.find('.keywrap').append('<svg class="ring"><rect pathLength="100"/></svg>');
            $keys.append($key);
        });

        this.$el.append($keys);
    }

    static hold({ key, duration }) {
        const $wrap = $('#dui .keywrap').filter((_, el) => el.dataset.key === String(key));
        if (!$wrap.length) return;

        $wrap.removeClass('is_holding');
        if (!duration) return;

        $wrap[0].style.setProperty('--hold', `${duration}ms`);
        void $wrap[0].offsetWidth;
        $wrap.addClass('is_holding');
    }

    static close() {
        $('#dui').empty();
    }
}