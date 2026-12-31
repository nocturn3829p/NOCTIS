"""Harness offscreen. Substitui apenas superfícies dependentes de Wayland."""
from pathlib import Path
import shutil,subprocess,os,re
if Path.home().resolve() != (Path.cwd()/".lab/home").resolve() or os.getenv("HYPRLAND_INSTANCE_SIGNATURE"):
    raise RuntimeError("Execute tests/run.sh para isolar HOME e sessão")
p=Path(".lab/ui")
shutil.copytree(".config/quickshell/noctis",p,dirs_exist_ok=True)
for f in [p/"shell.qml",*(p/"modules").glob("*.qml")]:
    s=f.read_text()
    if "PanelWindow" not in s:continue
    s=re.sub(r'(?m)^ *(?:mask:|WlrLayershell\.|anchors\.bottom: true|margins\.|exclusionMode:|exclusiveZone:).*$',"",s)
    s=re.sub(r'(?m)^ *(?:anchors|margins) \{[^{}]*\}',"",s)
    s=s.replace("screen: display.modelData","property var virtualScreen: display.modelData").replace("monitorFor(screen)","monitorFor(Quickshell.screens[0])")
    s=s.replace("PanelWindow", "Window").replace("implicitWidth:","width:").replace("implicitHeight:","height:").replace("Behavior on implicitHeight","Behavior on height")
    s=s.replace("id: panel","id: panel; width:1440;height:900").replace("id: desk","id: desk;width:1440;height:900").replace("id: win","id: win;width:1440")
    if f.name=="shell.qml":
        s=s.replace("id: sheet", 'id: sheet; Timer{interval:470;property string targetPage:N.page;onTargetPageChanged:restart();onTriggered:{let name=N.page;if(name && panel.visible)sheet.grabToImage(r=>r.saveToFile("'+str(Path.cwd()/".lab")+'/"+name+".png"))}}')
    f.write_text(s)
# No power command may leave the test window, even on a confirmation regression.
power=p/"modules/Power.qml"
source=power.read_text()
assert "N.run(modelData[0])" in source
power.write_text(source.replace("N.run(modelData[0])",'console.log("POWER_REQUEST", modelData[0])'))
f=p/"shell.qml"
f.write_text(f.read_text().replace("ShellRoot {",'''ShellRoot {
 Timer{
  property var pages:["dashboard","launcher","overview","switch","wallpaper","notifications","control","shortcuts","settings","power","clipboard"]
  interval:650;running:!!N.p.colors;repeat:true
  onTriggered:{if(!pages.length){console.log("UI_END");Qt.quit();return}
   const page=pages.shift();console.log("UI",page);N.open(page)}
 }
'''))
env=dict(os.environ,QT_QPA_PLATFORM="offscreen",QT_QUICK_BACKEND="software",NO_COLOR="1")
r=subprocess.run(["timeout","12","qs","-p",str(p)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
Path(".lab/log").write_text(r.stdout)
print("\n".join(l for l in r.stdout.splitlines() if "qml:" in l or "scene:" in l or "caused by" in l))
assert "UI_END" in r.stdout and "failed to load" not in r.stdout.lower()

assert "WARN scene" not in r.stdout and "TypeError" not in r.stdout

# Inject mouse events into the window, never call clicked() directly.
f.write_text(f.read_text().replace("import QtQuick","import QtQuick\nimport QtTest")
    .replace("onTargetPageChanged:restart()", "onTargetPageChanged:stop()")
    .replace("running:!!N.p.colors;repeat:true","running:false;repeat:true")
    .replace("id: panel;",'''id: panel;
    TestEvent { id: events }
    Timer {
        interval: 250
        running: !!N.p.colors
        repeat: true
        property int step: 0
        property var sizes: [[1024,768],[1280,720],[1280,800],[1366,768],[1600,900],[1920,1080],[1920,1200],[2560,1440],[3440,1440],[3840,2160]]
        property int sample: 0
        property var pressedButton
        function button(item, label) {
            if (item.clicked && (item.text === label || item.symbol === label)) return item;
            for (let child of item.children) {
                const result = button(child,label);
                if (result) return result;
            }
            return null;
        }
        function click(label) {
            const b=button(sheet,label);
            events.mouseClick(b,b.width/2,b.height/2,Qt.LeftButton,Qt.NoModifier,1);
        }
        function check(ok) {
            if (!ok) { console.error("Failed step",step,sample,sheet.width,sheet.height,panel.width,panel.height); Qt.quit(); }
        }
        onTriggered: {
            switch(step++) {
            case 0: N.open("control"); break;
            case 1:
                pressedButton=button(sheet,"Midnight");
                events.mousePress(pressedButton,32,22,Qt.LeftButton,Qt.NoModifier,1);
                break;
            case 2:
                N.stats={record:true,light:-1};
                check(pressedButton && pressedButton.down);
                events.mouseRelease(pressedButton,32,22,Qt.LeftButton,Qt.NoModifier,1);
                break;
            case 4: check(N.p.mode==="light"); click("Dawn"); break;
            case 6: check(N.p.mode==="dark"); click("Silêncio"); break;
            case 8: check(N.p.dnd); click("Silêncio"); break;
            case 10: check(!N.p.dnd); click("Avançado"); break;
            case 11:
                check(body.item.extra);
                interval=40;
                if (sample>0) {
                    check(sheet.height>0 && sheet.height<=(panel.height-N.barHeight)*.85+.01);
                    check(sheet.x>=0 && sheet.x+sheet.width<=panel.width && sheet.y+sheet.height<=panel.height);
                    check(body.item.contentHeight>0);
                }
                if (sample<50) {
                    const pair=sizes[Math.floor(sample/5)];
                    const scale=[1,1.25,1.5,1.75,2][sample%5];
                    panel.width=Math.floor(pair[0]/scale);
                    panel.height=Math.floor(pair[1]/scale);
                    sample++; step--; break;
                }
                interval=250;
                panel.width=1024; panel.height=384;
                break;
            case 12:
                check(body.item.contentHeight>body.height);
                click("settings");
                break;
            case 13: check(N.page==="settings"); N.open("control"); break;
            case 14: click("power_settings_new"); break;
            case 15: check(N.page==="power"); click("Reiniciar"); break;
            case 16: check(body.item.pending==="reboot"); click("Cancelar"); break;
            case 17: check(!N.page); N.save("size",1000); break;
            case 19: check(N.feedback.includes("size")); break;
            case 20: N.open("control"); break;
            case 21:
                panel.width=320;
                panel.height=800;
                break;
            case 22:
                check(body.item.countAcross===2);
                check(button(sheet,"Capturar").enabled);
                click("Personalizar");
                break;
            case 23:
                check(N.page==="settings");
                console.log("INTERACTIONS_OK"); Qt.quit(); break;
            }
        }
    }
    ''' ))
r=subprocess.run(["timeout","18","qs","-p",str(p)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
Path(".lab/clicks.log").write_text(r.stdout)
assert "POWER_REQUEST" not in r.stdout and "INTERACTIONS_OK" in r.stdout and "Failed step" not in r.stdout and "WARN scene" not in r.stdout,r.stdout
print("INTERACTIONS_OK")
