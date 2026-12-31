// Cores independentes para contraste em Midnight e Dawn.
var standard = {bar:36, dock:32, corner:20, gap:8, tint:"auto"};
var colors = {
    iris:["#B49AFF","#7141BC"], ocean:["#82C8FF","#155B9C"],
    mint:["#72E1BE","#006D56"], rose:["#FF9FBE","#A92B5D"],
    amber:["#FFC574","#8B5100"]
};
function palette(base, key, mode) {
    if (!colors[key]) return base;
    return Object.assign({},base,{accent:colors[key][mode === "light" ? 1 : 0]});
}
function same(a,b) {
    return !!a && !!b && a.bar === b.bar && a.dock === b.dock &&
           a.corner === b.corner && a.gap === b.gap && a.tint === b.tint;
}
function change(style,key,value) {
    const next = Object.assign({},style);
    next[key] = value;
    return next;
}
