/*
    Notes:
    Spinning dial. Press the shown key while the needle is in the zone.
    Takes keyboard focus (no cursor), so timing is judged against what is on screen.
*/

import { send_nui_callback } from '../utils/nui.js';
import { on, on_escape } from '../core/Router.js';

const R = 100;
const point = (deg) => `${R * Math.sin(deg * Math.PI / 180)} ${-R * Math.cos(deg * Math.PI / 180)}`;

class SkillCheck {
    constructor({ id, keys, rounds = 3, speed = 1600, zone = 45, mistakes = 0, random = true }) {
        const list = Object.values(keys || {}).map((k) => String(k).toUpperCase());
        Object.assign(this, { id, rounds, speed, zone, mistakes, random });
        this.keys = list.length ? list : ['E'];
        this.hits = 0;
        this.done = false;

        this.$el = $(`
            <div class="skillcheck">
                <div class="skillcheck_dial">
                    <svg viewBox="-120 -120 240 240">
                        <circle class="skillcheck_track" r="${R}"/>
                        <path class="skillcheck_zone"/>
                        <line class="skillcheck_needle" y1="-84" y2="-116"/>
                    </svg>
                    <kbd class="textui_key"></kbd>
                </div>
                <div class="skillcheck_dots">${'<i></i>'.repeat(rounds)}</div>
            </div>
        `).appendTo('#ui_focus');

        this.on_key = (e) => {
            if (e.repeat || this.done || e.key === 'Escape') return;
            const key = e.key === ' ' ? 'SPACE' : e.key.toUpperCase();
            const angle = this.angle();
            const inside = angle >= this.from - 4 && angle <= this.from + this.zone + 4;
            inside && key === this.key ? this.hit() : this.miss();
        };
        window.addEventListener('keydown', this.on_key);

        this.next();
        this.tick();
    }

    angle() {
        return (performance.now() - this.started) / this.speed * 360;
    }

    next() {
        this.key = this.keys[this.random ? Math.floor(Math.random() * this.keys.length) : this.hits % this.keys.length];
        this.from = 100 + Math.random() * Math.max(0, 240 - this.zone);
        this.started = performance.now();
        this.$el.find('kbd').text(this.key);
        this.$el.find('.skillcheck_zone').attr('d', `M ${point(this.from)} A ${R} ${R} 0 ${this.zone > 180 ? 1 : 0} 1 ${point(this.from + this.zone)}`);
    }

    tick() {
        if (this.done) return;
        if (this.angle() > this.from + this.zone + 4) this.miss();
        if (this.done) return;
        this.$el.find('.skillcheck_needle').attr('transform', `rotate(${this.angle()})`);
        this.frame = requestAnimationFrame(() => this.tick());
    }

    hit() {
        this.$el.find('.skillcheck_dots i').eq(this.hits).addClass('is_hit');
        this.hits++;
        this.hits >= this.rounds ? this.finish(true) : this.next();
    }

    miss() {
        if (this.mistakes-- <= 0) return this.finish(false);
        this.next();
    }

    stop() {
        this.done = true;
        cancelAnimationFrame(this.frame);
        window.removeEventListener('keydown', this.on_key);
    }

    finish(success) {
        this.stop();
        this.$el.addClass(success ? 'is_success' : 'is_fail');
        setTimeout(() => this.$el.remove(), 500);
        send_nui_callback('skillcheck_result', { id: this.id, success });
    }
}

let current = null;

on('skillcheck:start', (msg) => {
    if (current && !current.done) return;
    current = new SkillCheck(msg);
});

on('skillcheck:cancel', () => {
    current?.stop();
    current?.$el.remove();
});

on_escape(() => {
    if (!current || current.done) return false;
    current.finish(false);
    return true;
});