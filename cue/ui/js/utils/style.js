/*
    Notes:
    Turns style tables into CSS variables.
    { panel = { width = '300px' } } becomes --panel-width: 300px
    { accent = '#8ab4f8' } becomes --accent: #8ab4f8
    Underscores become hyphens, so thumb_hover becomes thumb-hover.

    Example:
    cue.style({ accent = '#8ab4f8', scrollbar = { size = '8px' } })
*/

const is_plain_object = (v) => v && typeof v === 'object' && !Array.isArray(v);

const var_name = (...parts) => '--' + parts.map((p) => String(p).replace(/_/g, '-')).join('-');

export function merge_style(a = {}, b = {}) {
    const out = {};

    for (const src of [a, b]) {
        for (const [key, value] of Object.entries(src)) {
            if (is_plain_object(value)) {
                out[key] = { ...(is_plain_object(out[key]) ? out[key] : {}), ...value };
            } else {
                out[key] = value;
            }
        }
    }

    return out;
}

export function apply_style(el, style = {}) {
    const applied = [];

    for (const [key, value] of Object.entries(style)) {
        if (is_plain_object(value)) {
            for (const [name, inner] of Object.entries(value)) {
                const prop = var_name(key, name);
                el.style.setProperty(prop, inner);
                applied.push(prop);
            }
        } else {
            const prop = var_name(key);
            el.style.setProperty(prop, value);
            applied.push(prop);
        }
    }

    return applied;
}