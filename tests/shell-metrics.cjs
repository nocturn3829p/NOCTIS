// Executa as mesmas funções puras importadas pelo QML.
const vm = require('node:vm');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const m = {};
vm.runInNewContext(fs.readFileSync(__dirname + '/../.config/quickshell/noctis/modules/ShellMetrics.js', 'utf8'),m);
let cases = 0;
for (let width=256;width<=3840;width++) {
    for (const count of [1,5,10]) {
        for (const active of [1,Math.ceil(count/2),count]) {
            const plan=m.layout(width,count,active);
            const left=12+34+4+plan.step*plan.count+(plan.title ? 4+plan.title : 0);
            const tray=width>1200 ? Math.max(0,plan.side-326) : 0;
            const right=12+34*(2+(width>=360)+(width>800)+(width>850)+(width>900)+(width>960))+(width>660 ? 62 : 0)+tray;
            assert(plan.first<=active && plan.first+plan.count>active);
            assert(plan.first>=1 && plan.first+plan.count-1<=count);
            if (plan.clock) {
                assert(left<=plan.side && right<=plan.side,'grupos sobrepostos em '+width);
            } else {
                assert(left+right+2*plan.edge+8<=width);
            }
            cases++;
        }
    }
}
assert.deepEqual(Array.from(m.dockIds(['Firefox.desktop','kitty'],['firefox','Kitty',null,'','thunar','THUNAR'])),['Firefox.desktop','kitty','thunar']);
for(let icon=24;icon<=44;icon++) {
    const stride=icon+22;
    assert.equal(m.dropIndex(1,4,stride,stride),2);
    assert.equal(m.dropIndex(3,4,500,stride),3);
    assert.equal(m.dropIndex(1,4,-500,stride),0);
    assert.equal(m.dropIndex(2,4,2,stride),2);
    assert.equal(m.scrollOffset(0,-stride,1400,400),stride);
    assert.equal(m.scrollOffset(999,-stride,1400,400),1000);
    assert.equal(m.scrollOffset(0,stride,120,400),0);
}
console.log(cases,'combinações de barra, 21 tamanhos do dock e agrupamento OK');
const studio={};
vm.runInNewContext(fs.readFileSync(__dirname+'/../.config/quickshell/noctis/services/Style.js','utf8'),studio);
const original=studio.standard, draft=studio.change(original,'tint','mint');
assert(!studio.same(draft,original));
assert(studio.same(studio.change(draft,'tint','auto'),original));
const themes=JSON.parse(fs.readFileSync(__dirname+'/../.config/noctis/themes.json','utf8'));
for (const mode of ['dark','light']) {
    const base=themes[mode];
    assert.strictEqual(studio.palette(base,'auto',mode),base);
    for (const [name,colors] of Object.entries(studio.colors)) {
        const result=studio.palette(base,name,mode);
        assert.equal(result.accent,colors[mode==='light'?1:0]);
        assert.equal(result.bg,base.bg);
        assert.notEqual(result.accent,base.accent);
    }
}
console.log('Estúdio: prévia independente, cancelamento e paletas OK');
const motion={};
vm.runInNewContext(fs.readFileSync(__dirname+'/../.config/quickshell/noctis/services/Motion.js','utf8'),motion);
for (const page of ['control','notifications','power','settings','launcher']) {
    for (const dx of [-200,-54,-53,0,53,54,200]) {
        for (const dy of [-100,0,63,64,200]) {
            assert.equal(motion.gesture(page,dx,dy,false),'');
            const action = motion.gesture(page,dx,dy,true);
            if (dy===200) assert.equal(action,Math.abs(dx)===200 ? '' : 'close');
            if (dy===0 && Math.abs(dx)<54) assert.equal(action,'');
            if (!['control','notifications'].includes(page)) assert(['','close'].includes(action));
        }
    }
}
assert.equal(motion.gesture('control',-54,0,true),'notifications');
assert.equal(motion.gesture('notifications',54,0,true),'control');
assert.equal(motion.gesture('control',-70,70,true),'');
assert.equal(motion.gesture('control',0,64,true),'close');
for(let d=120;d<=300;d++){
    const normal=motion.timing(true,d,false), reduced=motion.timing(true,d,true), off=motion.timing(false,d,false);
    assert.equal(normal.travel,d);
    assert.equal(normal.fade,d);
    assert.equal(reduced.travel,0);
    assert.equal(reduced.fade,90);
    assert.equal(off.travel+off.fade,0);
}
console.log('Gestos e durações OK');
