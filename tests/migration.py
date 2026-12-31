"""Teste da troca de versão em HOME temporário com ferramentas gráficas simuladas."""
import json, os, subprocess, tempfile, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]

class Migration(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.h=Path(tmp.name)
        self.db=self.h/".local/state/noctis/links.json"
        self.cli=self.h/".local/bin/noctis"
        self.tools=self.h/"bin"
        self.tools.mkdir()
        self.env=dict(HOME=str(self.h),PATH=f"{self.tools}:/usr/bin",XDG_RUNTIME_DIR=str(self.h))
        self.stub("qmlformat",'echo "qmlformat 1.0"; test "$1" = --version')
        self.stub("qmlformat6",'echo "qmlformat 6.12.1"')
        for tool in ("Hyprland","systemd-detect-virt"):
            self.stub(tool,"exit 0")
    def stub(self,tool,code):
        path=self.tools/tool
        path.write_text("#!/bin/sh\n"+code+"\n")
        path.chmod(0o700)
    def links(self,*args,ok=True):
        r=subprocess.run([ROOT/".local/bin/noctis","links",*args],env=self.env,capture_output=True,text=True,timeout=20)
        self.assertEqual(r.returncode==0,ok,r.stderr)
    def old(self):
        self.oldroot=self.h/"NOCTIS"
        self.oldroot.mkdir()
        (self.oldroot/"VERSION").write_text("3.0.0")
        records={}
        for name in [".local/bin/noctis",".config/hypr/hyprland.lua",".config/hypr/modules/noctis-keys.lua",".config/quickshell/noctis",".config/kitty/kitty.conf",".config/noctis/noctis.png"]:
            src=self.oldroot/("assets/logo/noctis.png" if name.endswith(".png") else name)
            src.parent.mkdir(parents=True,exist_ok=True)
            if name==".local/bin/noctis":
                src.write_text('#!/bin/sh\nexit 0\n')
                src.chmod(0o700)
            elif name.endswith("/noctis"):src.mkdir()
            else:src.touch()
            dest=self.h/name
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.symlink_to(src)
            records[name]=dict(target=str(src),backup=None)
        self.db.parent.mkdir(parents=True)
        self.db.write_text(json.dumps(records))
        self.saved=records
        self.profile=self.h/".config/noctis/profile.json"
        self.profile.write_text('{"software":true,"keyboard":"us"}')
    def original(self):
        self.assertEqual(json.loads(self.db.read_text()),self.saved)
        self.assertEqual(self.cli.resolve(),self.oldroot/".local/bin/noctis")
        self.assertEqual(json.loads(self.profile.read_text()),dict(software=True,keyboard="us"))
    def test_reversible(self):
        self.old()
        self.links("migrate")
        self.assertEqual(self.cli.resolve(),ROOT/".local/bin/noctis")
        self.assertEqual(json.loads((self.profile.parent/"state.json").read_text())["keyboard"],"us")
        self.links("revert")
        self.original()
    def test_graphics_error(self):
        self.old()
        self.stub("Hyprland","exit 1")
        self.links("migrate",ok=False)
        self.original()
    def test_active_session(self):
        self.old()
        self.env["WAYLAND_DISPLAY"]="wayland-test"
        self.links("migrate",ok=False)
        self.original()
    def test_backup_and_remove(self):
        f=self.h/".config/kitty/kitty.conf"
        f.parent.mkdir(parents=True)
        f.write_text("original")
        self.links("install","light","appearance","fish")
        self.assertTrue(f.is_symlink())
        self.links("update")
        self.links("remove")
        self.assertFalse(f.is_symlink())
        self.assertEqual(f.read_text(),"original")
    def test_modified_link(self):
        self.old()
        f=self.h/".config/kitty/kitty.conf"
        f.unlink()
        f.write_text("preservar")
        self.links("migrate",ok=False)
        self.assertEqual(f.read_text(),"preservar")
        self.original()

if __name__=="__main__":unittest.main(verbosity=2)
