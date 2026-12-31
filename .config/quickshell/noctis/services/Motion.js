// Somente o cabeçalho recebe gestos. A distância é medida em pixels lógicos.
function gesture(page, dx, dy, enabled) {
    if (!enabled || !page) return "";
    const x = Math.abs(dx), y = Math.abs(dy);
    if (dy >= 64 && y > 1.5 * x) return "close";
    if (x < 54 || x <= 1.5 * y) return "";
    if (page === "control" && dx < 0) return "notifications";
    if (page === "notifications" && dx > 0) return "control";
    return "";
}

function timing(enabled, duration, reduced) {
    if (!enabled) return {fade:0, travel:0};
    if (reduced) return {fade:90, travel:0};
    const time = Math.min(300, Math.max(120, duration || 200));
    return {fade:time, travel:time};
}
