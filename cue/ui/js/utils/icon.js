/*
    Notes:
    Draws an icon. Supports:
    - Pasted inline SVG string '<svg ...>...</svg>' (including Lucide SVGs) or { svg: '<svg ...>...</svg>' }
    - Image path (png, jpg, svg, webp, gif, nui://) or { image: '...' }
    - FontAwesome classes, e.g. 'fa-solid fa-droplet' or { fa: 'fa-solid fa-droplet' }
    - Plain text / emoji fallback
*/

const IMAGE = /\.(png|jpe?g|svg|webp|gif)(\?.*)?$/i;
const FA_CLASS = /\b(fa-[a-z0-9-]+|fa[srltbdk])\b/i;

function normalize_icon(source, fallback) {
    if (typeof source === 'string') {
        return { icon: source };
    }
    if (source && typeof source === 'object') {
        return { ...source, icon: source.icon ?? fallback };
    }
    return { icon: fallback };
}

export function render_icon($el, source = {}, fallback = '') {
    $el.empty();

    const cfg = normalize_icon(source, fallback);
    const raw = typeof cfg.icon === 'string' ? cfg.icon.trim() : '';

    const svg_markup = cfg.svg || (raw.startsWith('<svg') ? raw : '');
    if (svg_markup) {
        const $svg = $(svg_markup.trim()).filter('svg');
        if ($svg.length) {
            $el.append($svg);
            return;
        }
    }

    const image = cfg.image || (/^nui:\/\//i.test(raw) || IMAGE.test(raw) ? raw : '');
    if (image) {
        $el.append($('<img draggable="false">').attr('src', image));
        return;
    }

    const fa_classes = cfg.fa || (FA_CLASS.test(raw) ? raw : '');
    if (fa_classes) {
        $el.append($('<i></i>').addClass(fa_classes));
        return;
    }

    $el.text(cfg.icon || fallback);
}