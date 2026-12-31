// Medidas em pixels lógicos. A bandeja só recebe a largura restante.
function layout(width, count, active) {
    const edge = width >= 620 ? 10 : 4;
    const clock = width >= 1100 ? 198 : width >= 520 ? 102 : 0;
    const side = Math.floor((width - clock) / 2) - edge - 8;
    const left = clock ? side : width - edge * 2 - (width >= 360 ? 122 : 88);
    const step = width >= 780 ? 24 : width >= 600 ? 19 : 15;
    const visible = Math.min(count, Math.max(1, Math.floor((left - 54) / step)));
    const first = Math.max(1, Math.min(count - visible + 1, active - Math.floor(visible / 2)));
    const title = Math.min(282, left - 54 - visible * step);
    return {edge:edge, clock:clock, side:side, step:step, count:visible,
            first:first, title:title >= 105 ? title : 0};
}

function appKey(name) {
    return String(name || "").trim().replace(/\.desktop$/i, "").toLowerCase();
}

function dockIds(favorites, classes) {
    const seen = new Set();
    const result = [];
    for (const id of favorites.concat(classes)) {
        const key = appKey(id);
        if (!key || seen.has(key)) continue;
        seen.add(key);
        result.push(id);
    }
    return result;
}

function scrollOffset(offset, delta, content, viewport) {
    return Math.min(Math.max(0, content - viewport), Math.max(0, offset - delta));
}

function dropIndex(index, size, distance, stride) {
    return Math.max(0, Math.min(size - 1, index + Math.round(distance / stride)));
}
