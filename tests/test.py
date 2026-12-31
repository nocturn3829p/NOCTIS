"""Integração em HOME isolado. Nenhuma chamada ao compositor ativo."""
import unittest,subprocess,sys,tempfile,os,json,shutil
from pathlib import Path
root=Path.cwd()
class Noctis(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(dir=root/".lab")
        self.home=Path(self.tmp.name)
        self.cfg=self.home/".config/noctis"
        self.env=dict(os.environ,HOME=str(self.home),XDG_RUNTIME_DIR=str(self.home),
                      XDG_CONFIG_HOME=str(self.home/".config"),XDG_STATE_HOME=str(self.home/".local/state"))
        self.env.pop("HYPRLAND_INSTANCE_SIGNATURE",None)
        self.env.pop("DBUS_SESSION_BUS_ADDRESS",None)
        self.env.pop("WAYLAND_DISPLAY",None)
        self.env["PATH"]="/usr/bin"
    def tearDown(self):self.tmp.cleanup()
    def execute(self,*args,ok=True):
        r=subprocess.run(args,env=self.env,capture_output=True,text=True,timeout=18)
        self.assertEqual(r.returncode==0,ok,r.stdout+r.stderr)
        return r.stdout
    def cli(self,*args,**kw):return self.execute(".local/bin/noctis",*args,**kw)
    def state(self):return json.loads((self.cfg/"state.json").read_text())
    def links(self,*args,**kw):return self.cli("links",*args,**kw)
    def tool(self,name,body):
        f=self.home/name
        f.write_text("#!/bin/sh\n"+body+"\n")
        f.chmod(0o700)
        self.env["PATH"]=str(self.home)+":/usr/bin"
    def test_radios(self):
        for cmd,tool,query,action in [("wifi","nmcli","enabled","radio wifi off"),("bluetooth","bluetoothctl","Powered: no","power on")]:
            self.tool(tool,f'echo "{query}"; echo "$@" > "$HOME/call"')
            self.cli(cmd)
            self.assertEqual((self.home/"call").read_text().strip(),action)
            self.tool(tool,'exit 1')
            self.cli(cmd,ok=False)
    def test_session(self):
        self.cli("start",ok=False)
        self.env.update(WAYLAND_DISPLAY="absent",HYPRLAND_INSTANCE_SIGNATURE="test")
        self.tool("systemd-run",'touch "$HOME/unexpected"')
        self.cli("session",ok=False)
        self.assertFalse((self.home/"unexpected").exists())
    def test_isolated_actions(self):
        for tool in ["systemctl","hyprctl","brightnessctl"]:
            self.tool(tool,'echo "$@" > "$HOME/call"')
        for cmd in ("suspend","reboot","poweroff","hibernate","logout"):
            self.cli(cmd)
            self.assertEqual((self.home/"call").read_text().strip(),"dispatch hl.dsp.exit()" if cmd=="logout" else cmd)
        self.cli("--qml","set","size","1000",ok=False)
    @unittest.skipUnless(Path("/etc/arch-release").exists(),"requer Arch")
    def test_installer_modes(self):
        # Only emulate package presence. Never invoke sudo or manipulate services.
        tools=self.home/"tools"
        tools.mkdir()
        for name,body in {"pacman":'if [ "$1" = -Q ]; then echo "hyprland 0.57.2"; fi',
                          "sudo":"exit 91","yay":"exit 1","paru":"exit 1","systemctl":"exit 1"}.items():
            path=tools/name
            path.write_text("#!/bin/sh\n"+body+"\n")
            path.chmod(0o700)
        self.env["PATH"]=str(tools)+":/usr/bin"
        for mode in ("--minimal","--full"):
            result=subprocess.run(["./install.sh",mode],input="light\ns\nn\n",text=True,capture_output=True,env=self.env,timeout=25)
            self.assertEqual(result.returncode,0,result.stdout+result.stderr)
            self.assertEqual(self.state()["mode"],"light")
            self.assertEqual((self.home/".config/gtk-4.0/gtk.css").is_symlink(),mode=="--full")
            self.links("remove")

    def test_calculator(self):
        self.assertEqual(self.cli("search","=","1,5 km em m").strip(),"1500")
        self.assertEqual(self.cli("search","=","open('abc')"),"")
    def test_validation(self):
        for k,v in [("size",40),("blur",-1),("accent","red"),("screen","a\nb"),("bindings",{"launcher":"SUPER + D"}),("bindings",{"moveup":"SHIFT + SUPER + 1"})]:
            self.cli("set",k,json.dumps(v),ok=False)
    def test_effects(self):
        self.env["HYPRLAND_INSTANCE_SIGNATURE"]="isolated"
        self.tool("hyprctl",'echo "$@" >> "$HOME/calls"')
        dst=self.home/".config/hypr/hyprland.lua"
        dst.parent.mkdir(parents=True)
        dst.symlink_to(root/".config/hypr/hyprland.lua")
        self.cli("theme","light")
        self.assertIn("reload",(self.home/"calls").read_text())
    def test_pins(self):
        self.cli("set","pins",'{"clock":[90,20],"weather":[50,310]}')
        self.cli("set","widgetSizes",'{"clock":520}')
        self.cli("set","pins",'{"alarm":[-1,0]}',ok=False)
        self.assertEqual(self.state()["pins"]["clock"],[90,20])
        self.assertEqual(self.state()["widgetSizes"]["clock"],520)
    def test_monitor_rollback(self):
        self.cli("generate")
        (self.home/"noctis/pending").write_text('{"scale":1.25,"screen":"DP-1","token":"abc"}')
        self.cli("rollback","wrong")
        self.assertEqual(self.state()["scale"],1)
        self.cli("rollback","abc")
        self.assertEqual(self.state()["scale"],1.25)
        self.assertFalse(self.state()["pending"])
    def test_schedule(self):
        import datetime
        h=datetime.datetime.now().hour
        self.cli("set","day",str(h))
        self.cli("set","night",str((h+3)%24))
        self.cli("set","schedule",'"clock"')
        self.assertEqual(self.state()["mode"],"light")
        self.cli("set","day",str((h+1)%24))
        self.assertEqual(self.state()["mode"],"dark")
    def test_theme(self):
        self.cli("theme","light")
        self.assertEqual(self.state()["colors"]["accent"],"#7254C7")
        self.cli("backup");self.cli("theme","toggle")
        self.assertEqual(self.state()["mode"],"dark")
        self.cli("restore")
        self.assertEqual(self.state()["mode"],"light")
        self.cli("set","size","500",ok=False)
        self.assertEqual(self.state()["size"],14)
        self.cli("theme","export",self.home/"colors.json")
        self.cli("theme","import",self.home/"colors.json")
    @unittest.skipUnless(Path("/usr/bin/matugen").is_file(),"matugen ausente")
    def test_dynamic(self):
        self.cli("set","dynamic","true")
        self.assertTrue((self.cfg/"palette.json").is_file())
        self.assertNotEqual(self.state()["colors"]["accent"],"#A78BFA")
    def test_data(self):
        self.cli("note","memo","lua");self.cli("note","tasks",'["ler"]')
        self.assertEqual(self.state()["notes"],dict(memo="lua",tasks=["ler"]))
        self.cli("recent","kitty");self.cli("recent","kitty")
        self.assertEqual(self.state()["recent"],["kitty"])
    @unittest.skipUnless(shutil.which("Hyprland") and Path("/usr/lib/qt6/bin/qmlformat").exists(),"requer Hyprland e qmlformat")
    def test_install(self):
        f=self.home/".config/hypr/hyprland.lua"
        f.parent.mkdir(parents=True);f.write_text("-- pessoal")
        args=["install","light","appearance",*(root/"packages/extra").read_text().split()]
        self.links(*args)
        self.assertTrue(f.is_symlink())
        self.cli("set","gaps","11")
        self.links(*args);self.links("update")
        self.assertEqual(self.state()["gaps"],11)
        for path in self.home.rglob("*"):
            if path.is_symlink():self.assertTrue(path.exists(),path)
        self.links("remove")
        self.assertFalse(f.is_symlink())
        self.assertEqual(f.read_text(),"-- pessoal")
        self.links("remove")
    def test_failure(self):
        f=self.home/".config/hypr/hyprland.lua"
        f.parent.mkdir(parents=True);f.write_text("-- original")
        self.links("install","invalid",ok=False)
        self.assertEqual(f.read_text(),"-- original")
        self.assertFalse((self.home/".local/bin/noctis").exists())
    @unittest.skipUnless(shutil.which("Hyprland") and Path("/usr/lib/qt6/bin/qmlformat").exists(),"requer Hyprland e qmlformat")
    def test_diverged(self):
        self.links("install")
        f=self.home/".config/kitty/kitty.conf"
        f.unlink();f.write_text("pessoal")
        self.links("remove")
        self.assertEqual(f.read_text(),"pessoal")
    def test_symlink_parent(self):
        (self.home/".config").symlink_to(self.home)
        self.links("install",ok=False)
        self.assertFalse((self.home/".local/bin/noctis").exists())
    def test_game(self):
        self.cli("set","opacity","0.79")
        before=self.state()["stored"]
        self.cli("gamemode","on")
        self.assertEqual(self.state()["blur"],0)
        self.cli("gamemode","off")
        self.assertEqual(self.state()["opacity"],.79)
        self.assertEqual(self.state()["stored"],before)
    def test_wall(self):
        self.cli("generate")
        self.assertEqual(len(self.state()["gallery"]),6)
        wall=self.state()["gallery"][0]
        self.cli("wall",wall,"DP-1")
        self.assertEqual(self.state()["outputs"]["DP-1"],wall)
if __name__=="__main__":unittest.main(verbosity=2)
