/*
    Notes:
    NPC conversation. Nodes are a flat list by id; an option moves on with next = 'id'.
    Click an option or press its number. Click or Space skips the typing.
    An option with no next ends the conversation unless should_close = false.
*/

import { send_nui_callback } from '../utils/nui.js';
import { on, on_escape } from '../core/Router.js';

class Dialogue {
    constructor({ id, name = '', role = '', nodes, start = 'start', escape }) {
        Object.assign(this, { id, nodes, escape });
        this.$el = $(`
            <div class="dialogue">
                <div class="dialogue_box">
                    <div class="dialogue_name"></div>
                    <div class="dialogue_text"></div>
                    <div class="dialogue_options"></div>
                </div>
            </div>
        `).appendTo('#ui_focus');

        this.$el.find('.dialogue_name').text(name).append($('<span></span>').text(role));
        this.$el.on('click', () => this.skip());

        this.on_key = (e) => {
            if (e.repeat) return;
            if (e.key === ' ') return this.skip();
            if (!this.typing) this.pick(Number(e.key) - 1);
        };
        window.addEventListener('keydown', this.on_key);

        this.go(start);
    }

    go(node_id) {
        const node = this.nodes[node_id];
        if (!node) return this.close();

        this.options = Object.values(node.options || {});
        if (!this.options.length) this.options = [{ label: 'Leave' }];

        const text = node.text || '';
        const $text = this.$el.find('.dialogue_text').text('');
        const $options = this.$el.find('.dialogue_options').empty();
        let length = 0;

        this.skip = () => {
            if (!this.typing) return;
            clearInterval(this.typing);
            this.typing = null;
            $text.text(text);

            this.options.forEach((option, n) => {
                const $option = $('<button type="button" class="dialogue_option"><kbd class="textui_key"></kbd><span></span></button>');
                $option.find('kbd').text(n + 1);
                $option.find('span').text(option.label || '');
                $option.prop('disabled', option.disabled === true);
                $option.on('click', (e) => {
                    e.stopPropagation();
                    this.pick(n);
                });
                $options.append($option);
            });
        };

        clearInterval(this.typing);
        this.typing = setInterval(() => {
            $text.text(text.slice(0, ++length));
            if (length >= text.length) this.skip();
        }, 22);
    }

    async pick(index) {
        const option = this.options[index];
        if (!option || option.disabled) return;

        const payload = { ...option.data, id: this.id, option: option.id };

        // end first, so the action can safely open another UI
        if (!option.next && option.should_close !== false) await this.close();
        if (option.action) send_nui_callback(option.action, payload);
        if (option.next) this.go(option.next);
    }

    destroy() {
        clearInterval(this.typing);
        window.removeEventListener('keydown', this.on_key);
        this.$el.remove();
        if (current === this) current = null;
    }

    close() {
        this.destroy();
        return send_nui_callback('dialogue_result', { id: this.id });
    }
}

let current = null;

on('dialogue:open', (msg) => {
    current?.destroy();
    current = new Dialogue(msg);
});

on('dialogue:close', () => current?.destroy());

on_escape(() => {
    if (!current || current.escape === false) return false;
    current.close();
    return true;
});