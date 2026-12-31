"""Testes da CLI Rust. Não usam a área de transferência ou capturas reais."""
import os,sys,subprocess,tempfile,unittest,json
from pathlib import Path
from unittest.mock import patch
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"lib"))
VERSION=(ROOT/'VERSION').read_text().strip()

class Regression(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home=Path(self.tmp.name)
        self.cfg=self.home/".config/noctis"
        self.cfg.mkdir(parents=True)
        self.tools=self.home/"bin"
        self.tools.mkdir()
        self.env=dict(HOME=str(self.home),XDG_RUNTIME_DIR=str(self.home),PATH=str(self.tools)+":/usr/bin",LANG="C.UTF-8")
    def tool(self,name,code):
        f=self.tools/name
        f.write_text("#!/bin/sh\nset -eu\n"+code+"\n")
        f.chmod(0o700)
    def cli(self,*args,ok=True):
        r=subprocess.run([ROOT/".local/bin/noctis","--qml",*args],env=self.env,text=True,capture_output=True,timeout=12)
        self.assertEqual(r.returncode==0,ok,r.stderr)
        return r
    def state(self):return json.loads((self.cfg/"state.json").read_text())
    def test_studio_upgrade(self):
        (self.cfg/"appearance.json").write_text('{"bar":39,"dock":31}')
        self.cli("generate")
        self.assertEqual(self.state()["studio"]["active"],dict(bar=39,dock=31,corner=20,gap=8,tint="auto"))
    def test_studio_save_preview(self):
        self.cli("set","software","true")
        old=(self.cfg/"profile.json").read_bytes()
        before=self.state()["studio"]["active"]
        for i,tint in enumerate(["mint","rose","iris"]):
            self.cli("studio","save",str(i),json.dumps(before|dict(tint=tint)))
        self.assertEqual(self.state()["studio"]["active"],before)
        self.assertEqual([x["tint"] for x in self.state()["studio"]["slots"]],["mint","rose","iris"])
        self.assertEqual((self.cfg/"profile.json").read_bytes(),old)
    def test_studio_restore(self):
        self.cli("generate")
        first=self.state()["studio"]["active"]
        next_style=dict(bar=46,dock=44,gap=12,corner=26,tint="ocean")
        self.cli("studio","apply",json.dumps(next_style))
        self.cli("studio","apply",json.dumps(next_style))
        self.cli("studio","undo")
        self.assertEqual(self.state()["studio"]["active"],first)
        self.cli("studio","undo")
        self.assertEqual(self.state()["studio"]["active"],next_style)
    def test_studio_reject(self):
        self.cli("appearance","38","28")
        path=self.cfg/"appearance.json"
        raw=path.read_bytes()
        base=self.state()["studio"]["active"]
        for bad in [{"gap":13},{"corner":7},{"tint":"x"},{"dock":False},{"bar":47},{"extra":0}]:
            self.cli("studio","apply",json.dumps(base|bad),ok=False)
        self.cli("studio","save","3",json.dumps(base),ok=False)
        self.cli("studio","apply","{}",ok=False)
        self.assertEqual(raw,path.read_bytes())
    def test_studio_resize(self):
        v=dict(bar=34,dock=24,gap=4,corner=8,tint="amber")
        self.cli("studio","save","0",json.dumps(v))
        self.cli("studio","apply",json.dumps(v))
        self.cli("appearance","40","36")
        data=self.state()["studio"]
        self.assertEqual(data["slots"][0],v)
        self.assertEqual(data["active"],v|dict(bar=40,dock=36))
    def test_studio_corruption(self):
        (self.cfg/"appearance.json").write_text('{"corner":-12,"slots":[1,null,{}],"previous":false}')
        self.cli("generate")
        self.assertEqual(self.state()["studio"]["slots"],[None,None,None])
        self.assertEqual(self.state()["studio"]["active"]["corner"],20)
        self.cli("studio","undo",ok=False)
    def test_pace_switch(self):
        self.cli("set","duration","181")
        self.cli("set","software","true")
        old=(self.cfg/"profile.json").read_bytes()
        for mode,expected in (("quick",140),("smooth",240),("custom",181)):
            self.cli("effects","preset",mode)
            self.assertEqual(self.state()["duration"],expected)
            self.assertTrue(self.state()["software"])
        self.assertEqual((self.cfg/"profile.json").read_bytes(),old)
    def test_pace_reduced(self):
        self.cli("effects","preset","reduced")
        self.assertTrue(self.state()["motion"])
        self.assertIn("motion=false",(self.cfg/"session.lua").read_text())
        self.cli("effects","preset","off")
        self.assertFalse(self.state()["motion"])
    def test_pace_game(self):
        self.cli("effects","preset","smooth")
        self.cli("gamemode","on")
        self.assertFalse(self.state()["motion"])
        self.cli("gamemode","off")
        self.assertEqual(self.state()["duration"],240)
        self.assertTrue(self.state()["motion"])
    def test_gesture_preference(self):
        self.cli("effects","gestures","off")
        self.cli("effects","preset","quick")
        self.cli("generate")
        self.assertEqual(self.state()["effects"],dict(preset="quick",gestures=False))
        self.cli("effects","gestures","on")
        self.assertTrue(self.state()["effects"]["gestures"])
    def test_pace_rejection(self):
        self.cli("effects","preset","off")
        f=self.cfg/"effects.json"
        raw=f.read_bytes()
        for key,value in [("gestures","x"),("preset","wrong"),("other","on")]:
            self.cli("effects",key,value,ok=False)
        self.assertEqual(f.read_bytes(),raw)
    def test_pace_recovery(self):
        for raw in ("", "null", '{"preset":[],"gestures":"off"}'):
            (self.cfg/"effects.json").write_text(raw)
            self.cli("generate")
            self.assertEqual(self.state()["effects"],dict(preset="custom",gestures=True))
    def test_generated_version(self):
        self.cli("generate")
        self.assertEqual(self.state()["version"],(ROOT/"VERSION").read_text().strip())
    def test_hibernate_fails_closed(self):
        run=self.home/"noctis"
        run.mkdir()
        for value in ("","{",'"false"',"1","true"):
            (run/"hibernate").write_text(value)
            self.cli("generate")
            self.assertIs(self.state()["hibernate"],value=="true")
    def test_session_verification(self):
        for name,out in dict(hyprctl="Monitor",systemctl="active",wpctl="PipeWire",busctl="b true",qs=VERSION).items():
            self.tool(name,"echo "+out)
        report=self.cli("verify",ok=False).stdout
        self.assertEqual(report.count("[OK]"),5)
        self.assertIn("[FALHA] Socket Wayland",report)
        self.tool("wpctl","exit 1")
        self.assertIn("[FALHA] Áudio",self.cli("verify",ok=False).stdout)
    # Saída do cliente IPC
    def test_verify_streams(self):
        for script in ('echo 3.1.0-alpha.1','echo 3.1.0-alpha.1 >&2','echo warning; echo \'"3.1.0-alpha.1"\'','printf "\\033[32m3.1.0-alpha.1\\033[0m"'):
            self.tool("qs",script)
            self.assertIn("[OK] Interface 3.1.0-alpha.1",self.cli("verify",ok=False).stdout)
    def test_verify_rejects_false_positive(self):
        for script in ('echo 3.1.0-alpha.1-beta.1','echo 3.1.0-alpha.1; exit 2','echo warning 3.1.0-alpha.1','echo 3.0.1; echo 3.1.0-alpha.1 >&2','exit 0'):
            self.tool("qs",script)
            log=self.cli("verify",ok=False).stdout
            self.assertIn("[FALHA] Interface",log)
            self.assertIn("Consulta da interface:",log)
    def test_verify_offline(self):
        self.assertIn("[FALHA] Socket Wayland",self.cli("verify",ok=False).stdout)
    def test_idle(self):
        (self.cfg/"profile.json").write_text("{")
        for cmd in ("powerprofilesctl","systemctl","nvidia-smi"):
            self.tool(cmd,'touch "$HOME/unexpected"')
        self.assertEqual(set(json.loads(self.cli("metrics","idle").stdout)),{"net","light","dunst"})
        self.assertFalse((self.home/"unexpected").exists())
        self.assertFalse((self.home/"noctis/sample").exists())
    def test_control(self):
        self.tool("powerprofilesctl",'echo "$1" >> "$HOME/log"; echo "* balanced:"; echo "  power-saver:"')
        self.tool("systemctl","echo active")
        state=json.loads(self.cli("metrics","control").stdout)
        self.assertEqual((self.home/"log").read_text().strip(),"list")
        self.assertEqual(state["profile"],"balanced")
        self.assertTrue(state["night"])
        self.assertNotIn("gpu",state)
        self.assertFalse((self.home/"noctis/graph").exists())
    def test_metrics_recovery(self):
        run=self.home/"noctis"
        run.mkdir()
        for raw in ("","[", "null","[0,1,2,3,{}]","[true, false, null]"):
            for name in ("sample","graph","record"):(run/name).write_text(raw)
            m=json.loads(self.cli("metrics").stdout)
            self.assertIsNone(m["cpu"])
            self.assertFalse(m["record"])
            self.assertEqual(len(json.loads((run/"sample").read_text())),5)
            self.assertEqual(json.loads((run/"graph").read_text()),m["graph"])
    def test_brightness(self):
        self.tool("brightnessctl",'echo "$@" > "$HOME/light"')
        self.cli("brightness","0",ok=False)
        self.cli("brightness","101",ok=False)
        self.assertFalse((self.home/"light").exists())
        self.cli("brightness","37")
        self.assertEqual((self.home/"light").read_text().strip(),"-c backlight set 37%")
    def test_no_rewrite(self):
        self.cli("generate")
        before=(self.cfg/"profile.json").stat().st_ino
        self.cli("set","size","14")
        self.assertEqual(before,(self.cfg/"profile.json").stat().st_ino)
    def test_unknown_scope(self):
        self.cli("metrics","invalid",ok=False)
    def test_sizes(self):
        self.cli("generate")
        self.assertEqual(self.state()["appearance"], dict(bar=36,dock=32))
        for bar,dock in [(34,24),(46,44),(36,32),(41,37)]:
            self.cli("appearance",str(bar),str(dock))
            self.cli("generate")
            self.assertEqual(self.state()["appearance"],dict(bar=bar,dock=dock))
    def test_limits(self):
        self.cli("appearance","44","40")
        for pair in [("33","24"),("47","25"),("42","45"),("34","23"),("oops","40")]:
            self.cli("appearance",*pair,ok=False)
        self.cli("generate")
        self.assertEqual(self.state()["appearance"],dict(bar=44,dock=40))
    def test_compatibility(self):
        self.cli("set","software","true")
        f=self.cfg/"profile.json"
        old=f.read_bytes()
        self.cli("appearance","34","24")
        self.assertEqual(f.read_bytes(),old)
        self.assertTrue(self.state()["software"])
    def test_size_recovery(self):
        for data in ["", "null", '{"bar":-20}', '{"dock":"30"}']:
            (self.cfg/"appearance.json").write_text(data)
            self.cli("generate")
            self.assertEqual(self.state()["appearance"],dict(bar=36,dock=32))
    def test_empty_recent(self):
        recent=self.cfg/"recent.json"
        recent.touch()
        self.cli("theme","light")
        self.assertEqual(json.loads(recent.read_text()),[])
        self.assertEqual(self.state()["mode"],"light")
        self.cli("gamemode","on")
        self.assertTrue(self.state()["game"])
    def test_malformed_recent(self):
        (self.cfg/"recent.json").write_text("{bad")
        self.cli("recent","kitty")
        self.assertEqual(self.state()["recent"],["kitty"])
        self.assertEqual(next(self.cfg.glob("recent.invalid-*")).read_text(),"{bad")
    def test_profile_preserved(self):
        f=self.cfg/"profile.json"
        f.write_text("{bad")
        self.cli("theme","light",ok=False)
        self.assertEqual(f.read_text(),"{bad")
    def test_vm_profiles(self):
        self.tool("powerprofilesctl",'case "$1" in list) printf "* balanced:\\n  PlatformDriver: placeholder\\n  power-saver:\\n";; set) echo "$2" >"$HOME/power";; esac')
        self.cli("energy","performance",ok=False)
        self.assertFalse((self.home/"power").exists())
        self.cli("energy","power-saver")
        self.assertEqual((self.home/"power").read_text().strip(),"power-saver")
    def test_real_profiles(self):
        self.tool("powerprofilesctl",'echo "   performance:";echo "* balanced:";echo "  power-saver:"')
        self.assertEqual(json.loads(self.cli("metrics","control").stdout)["profiles"],["performance","balanced","power-saver"])
    def test_dunst(self):
        self.env["HYPRLAND_INSTANCE_SIGNATURE"]="isolated"
        self.tool("pgrep","echo 87")
        self.tool("dunstctl",'if [ "$1" = is-paused ]; then cat "$HOME/mute" 2>/dev/null || echo false; else echo "$2" > "$HOME/mute"; fi')
        for val in ("true","false"):
            self.cli("set","dnd",val)
            self.assertEqual((self.home/"mute").read_text().strip(),val)
            self.assertEqual(self.state()["dnd"],json.loads(val))
    def test_game_restores_dunst(self):
        self.env["HYPRLAND_INSTANCE_SIGNATURE"]="isolated"
        self.tool("pgrep","echo 87")
        self.tool("dunstctl",'if [ "$1" = is-paused ]; then cat "$HOME/mute" 2>/dev/null || echo false; else echo "$2" > "$HOME/mute"; fi')
        self.tool("powerprofilesctl",'case "$1" in get) echo balanced;; list) echo "balanced:";; set) touch "$HOME/unexpected";; esac')
        self.cli("gamemode","on")
        self.assertEqual((self.home/"mute").read_text().strip(),"true")
        self.cli("gamemode","off")
        self.assertEqual((self.home/"mute").read_text().strip(),"false")
        self.assertFalse((self.home/"unexpected").exists())
    def tools_for_capture(self):
        self.tool("grim",r'''echo "$@" > "$HOME/args"
printf '\211PNG\r\n\032\nfixture' ''')
        self.tool("notify-send",'echo "$@" > "$HOME/notification"')
        self.tool("wl-copy",'cat > "$HOME/clipboard"')
    def test_slow_region(self):
        self.tools_for_capture()
        self.tool("slurp","sleep 2.3; echo '10,20 30x40'")
        self.cli("region")
        self.assertEqual((self.home/"args").read_text().strip(),"-g 10,20 30x40 -")
        png=next((self.home/"Pictures").glob("NOCTIS-*.png"))
        self.assertEqual(png.read_bytes(),(self.home/"clipboard").read_bytes())
        self.assertIn(png.name,(self.home/"notification").read_text())
    def test_cancel(self):
        self.tools_for_capture()
        self.tool("slurp","exit 1")
        self.cli("region")
        self.assertFalse((self.home/"args").exists())
    def test_slurp_error(self):
        self.tools_for_capture()
        self.tool("slurp","echo 'sem monitor' >&2; exit 1")
        self.assertIn("sem monitor",self.cli("region",ok=False).stderr)
        self.assertFalse((self.home/"args").exists())
    def test_clipboard_failure(self):
        self.tools_for_capture()
        self.tool("wl-copy","exit 1")
        self.cli("capture")
        self.assertTrue(list((self.home/"Pictures").glob("*.png")))
        self.assertIn("falha ao copiar",(self.home/"notification").read_text())
    def test_software_persisted(self):
        self.cli("set","software","true")
        self.cli("generate")
        self.assertTrue(self.state()["software"])
    def test_wayland_missing(self):
        self.env["WAYLAND_DISPLAY"]="absent"
        self.tool("quickshell",'touch "$HOME/unexpected"')
        self.cli("serve")
        self.assertFalse((self.home/"unexpected").exists())
if __name__=="__main__": unittest.main(verbosity=2)
