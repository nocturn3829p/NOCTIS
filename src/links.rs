use super::*;
use std::{collections::BTreeMap, os::fd::AsRawFd};
type Links = BTreeMap<String, PathBuf>;
const CLI: &str = ".local/bin/noctis";
fn exists(f: &Path) -> bool {
    f.exists() || f.is_symlink()
}
fn owned(f: &Path, t: &Path) -> bool {
    f.read_link().is_ok_and(|x| x == t)
}
fn safe(home: &Path, p: &Path) -> Result<()> {
    ensure!(
        p.starts_with(home)
            && p.components()
                .all(|c| !matches!(c, std::path::Component::ParentDir)),
        "Caminho inválido"
    );
    for d in p.ancestors().take_while(|d| *d != home) {
        ensure!(!d.is_symlink(), "Diretório redirecionado {}", d.display());
    }
    Ok(())
}
fn replace_link(path: &Path, dest: &Path) -> Result<()> {
    let tmp = path.with_file_name(format!(".noctis-link-{}", now()));
    symlink(dest, &tmp)?;
    if let Err(e) = fs::rename(&tmp, path) {
        let _ = fs::remove_file(tmp);
        return Err(e.into());
    }
    Ok(())
}
fn backup_dir(src: &Path, dest: &Path) -> Result<()> {
    let r = Command::new("cp")
        .arg("-a")
        .arg("--")
        .arg(src)
        .arg(dest)
        .status()?;
    ensure!(r.success(), "Cópia de segurança falhou");
    Ok(())
}
impl App {
    fn plan(&self, opts: &[&str]) -> Links {
        let mut links = Links::new();
        for key in [
            CLI,
            ".config/hypr/hyprland.lua",
            ".config/hypr/modules/noctis-keys.lua",
            ".config/quickshell/noctis",
            ".config/kitty/kitty.conf",
        ] {
            links.insert(key.into(), self.root.join(key));
        }
        for (k, v) in [
            ("fish", "fish/config.fish"),
            ("starship", "starship.toml"),
            ("fastfetch", "fastfetch/config.jsonc"),
            ("neovim", "nvim/init.lua"),
            ("btop", "btop/btop.conf"),
            ("cava", "cava/config"),
            ("yazi", "yazi/theme.toml"),
        ] {
            if opts.contains(&k) {
                let key = format!(".config/{v}");
                links.insert(key.clone(), self.root.join(key));
            }
        }
        links.insert(
            ".config/noctis/noctis.png".into(),
            self.root.join("assets/logo/noctis.png"),
        );
        if opts.contains(&"appearance") {
            for d in ["gtk-3.0", "gtk-4.0"] {
                for f in ["gtk.css", "settings.ini"] {
                    links.insert(format!(".config/{d}/{f}"), self.cfg.join(f));
                }
            }
            links.insert(
                ".config/qt6ct/qt6ct.conf".into(),
                self.cfg.join("qt6ct.conf"),
            );
        }
        links
    }
    fn restore_links(&self, db: &mut V) -> Result<()> {
        let map = db.as_object_mut().context("Registro inválido")?;
        for k in map.keys().cloned().collect::<Vec<_>>() {
            let row = &map[&k];
            let f = self.home.join(&k);
            let b = Path::new(s(&row["backup"]));
            if owned(&f, Path::new(s(&row["target"]))) {
                if !row["backup"].is_null() {
                    ensure!(exists(b), "Backup ausente {}", b.display());
                }
                fs::remove_file(&f)?;
            }
            if exists(&f) {
                eprintln!("Mantido por divergência {}", f.display());
                continue;
            }
            if !row["backup"].is_null() {
                fs::rename(b, &f)?;
            }
            map.remove(&k);
        }
        Ok(())
    }
    fn check_links(&self, db: &V) -> Result<()> {
        for (k, row) in db.as_object().context("Registro inválido")? {
            let path = self.home.join(k);
            ensure!(
                path.exists() && owned(&path, Path::new(s(&row["target"]))),
                "Link divergente {k}"
            );
        }
        // Arch installs the Qt 5 formatter under the unversioned name.
        let formatter = [
            "/usr/lib/qt6/bin/qmlformat",
            "qmlformat6",
            "qmlformat-qt6",
            "qmlformat",
        ]
        .into_iter()
        .find(|cmd| {
            let Ok(r) = proc(&[cmd, "--version"], 5) else {
                return false;
            };
            r.status.success()
                && [r.stdout, r.stderr].iter().any(|b| {
                    string(b)
                        .split_whitespace()
                        .any(|part| part.starts_with("6."))
                })
        })
        .context("qmlformat do Qt 6 ausente. Confira o pacote qt6-declarative.")?;
        let mut dirs = vec![self.root.join(".config/quickshell/noctis")];
        while let Some(dir) = dirs.pop() {
            for f in entries(dir) {
                if f.is_dir() && !f.is_symlink() {
                    dirs.push(f)
                } else if f.extension().is_some_and(|x| x == "qml") {
                    call(&[formatter, st(&f)])?;
                }
            }
        }
        call(&[
            "Hyprland",
            "--verify-config",
            "-c",
            st(&self.home.join(".config/hypr/hyprland.lua")),
        ])
    }
    pub fn links(&self, args: &[&str]) -> Result<()> {
        ensure!(unsafe { libc::geteuid() } != 0, "Use uma conta comum");
        let action = *args.first().context("Indique uma operação")?;
        let theme = args.get(1).copied().unwrap_or("dark");
        let mut links = self.plan(args.get(2..).unwrap_or_default());
        if action == "plan" {
            for (k, t) in links {
                let f = self.home.join(k);
                println!(
                    "{} {}",
                    if owned(&f, &t) {
                        "OK"
                    } else if exists(&f) {
                        "BACKUP"
                    } else {
                        "NOVO"
                    },
                    f.display()
                );
            }
            return Ok(());
        }
        ensure!(
            matches!(
                action,
                "install" | "remove" | "update" | "migrate" | "revert"
            ),
            "Operação inválida"
        );
        let state = self.home.join(".local/state/noctis");
        safe(&self.home, &state)?;
        safe(&self.home, &self.cfg)?;
        fs::create_dir_all(&state)?;
        let lock = fs::OpenOptions::new()
            .create(true)
            .write(true)
            .truncate(false)
            .open(state.join("lock"))?;
        ensure!(
            unsafe { libc::flock(lock.as_raw_fd(), libc::LOCK_EX) } == 0,
            "Instalação em andamento"
        );
        let registry = state.join("links.json");
        let mut db = if exists(&registry) {
            read(&registry)?
        } else {
            json!({})
        };
        let allowed = self.plan(&[
            "appearance",
            "fish",
            "starship",
            "fastfetch",
            "neovim",
            "btop",
            "cava",
            "yazi",
        ]);
        for (k, row) in db.as_object().context("Registro inválido")? {
            ensure!(
                allowed.contains_key(k) && row["target"].is_string(),
                "Entrada inválida {k}"
            );
            safe(&self.home, self.home.join(k).parent().context("Destino")?)?;
            if !row["backup"].is_null() {
                let b = Path::new(s(&row["backup"]));
                ensure!(
                    b.starts_with(state.join("backups")) && b.ends_with(k),
                    "Backup inválido"
                );
                safe(&self.home, b.parent().context("Backup")?)?;
            }
        }
        let empty = db == json!({});
        let stamp = Local::now().format("%Y%m%d-%H%M%S-%f").to_string();
        let marker = state.join("rust-previous.json");
        let switching = matches!(action, "migrate" | "revert");
        if !empty && action != "migrate" {
            ensure!(
                db[CLI]["target"] == st(Path::new(&self.cli)),
                "Use a pasta que instalou o NOCTIS"
            );
        }
        if action == "remove" {
            if empty {
                return Ok(());
            }
            self.restore_links(&mut db)?;
            save(&registry, &db)?;
            if db == json!({}) && self.cfg.exists() {
                fs::rename(&self.cfg, state.join(format!("perfil-{stamp}")))?;
            }
            return Ok(());
        }
        if action != "install" {
            ensure!(!empty, "Instalação registrada ausente");
            links.clear();
        }
        ensure!(matches!(theme, "dark" | "light"), "Tema inválido");
        ensure!(
            !exists(&self.cfg) || !empty,
            "Perfil existente sem registro"
        );
        ensure!(empty || db.get(CLI).is_some(), "Registro incompleto");
        let before = db.clone();
        if switching {
            ensure!(
                env::var_os("HYPRLAND_INSTANCE_SIGNATURE").is_none()
                    && env::var_os("WAYLAND_DISPLAY").is_none(),
                "Saia do Hyprland e use um TTY"
            );
        }
        if action == "migrate" {
            ensure!(!exists(&marker), "Migração já registrada");
            let old = Path::new(s(&db[CLI]["target"]))
                .ancestors()
                .nth(3)
                .context("Origem")?;
            ensure!(
                old != self.root && text(old.join("VERSION")) == "3.0.0",
                "Esperado NOCTIS 3.0.0 em outra pasta"
            );
            for (k, row) in db.as_object().context("Registro")? {
                let target = &allowed[k];
                let expected = if let Ok(rel) = target.strip_prefix(&self.root) {
                    old.join(rel)
                } else {
                    target.clone()
                };
                ensure!(
                    s(&row["target"]) == st(&expected),
                    "Destino anterior divergente {k}"
                );
                links.insert(k.clone(), target.clone());
            }
        }
        if action == "revert" {
            let old = read(&marker)?;
            ensure!(old["new"] == db, "Registro alterado desde a migração");
            for k in db.as_object().context("Registro")?.keys() {
                let p = PathBuf::from(s(&old["old"][k]["target"]));
                ensure!(p.is_absolute() && p.exists(), "Origem anterior ausente {k}");
                links.insert(k.clone(), p);
            }
        }
        for (k, row) in db.as_object().context("Registro")? {
            ensure!(
                owned(&self.home.join(k), Path::new(s(&row["target"]))),
                "Link alterado {k}"
            );
            if !switching {
                links.insert(k.clone(), s(&row["target"]).into());
            }
        }
        for k in links.keys() {
            safe(&self.home, self.home.join(k).parent().context("Destino")?)?;
        }
        let folder = state.join("backups").join(stamp);
        safe(&self.home, &folder)?;
        fs::create_dir_all(&folder)?;
        let existed = self.cfg.exists();
        if existed {
            backup_dir(&self.cfg, &folder.join("profile"))?;
        }
        let mut journal = json!({});
        let mut swapped = Vec::new();
        let result = (|| -> Result<()> {
            if !existed {
                let guest = out(&["systemd-detect-virt", "--vm"]);
                self.prefs(
                    "profile",
                    &json!({"theme":theme,"software":matches!(guest.as_str(),"qemu"|"kvm")}),
                )?;
            }
            let cli = &links[CLI];
            ensure!(cli.is_file(), "Executável ausente");
            let r = Command::new(cli)
                .arg("generate")
                .env_remove("HYPRLAND_INSTANCE_SIGNATURE")
                .status()?;
            ensure!(r.success(), "Falha ao gerar perfil");
            for (k, t) in &links {
                let dest = self.home.join(k);
                if let Some(row) = db.get_mut(k) {
                    if switching && !owned(&dest, t) {
                        replace_link(&dest, t)?;
                        swapped.push(k.clone());
                        row["target"] = json!(t);
                    }
                    continue;
                }
                fs::create_dir_all(dest.parent().context("Destino")?)?;
                let backup = if exists(&dest) {
                    let b = folder.join(k);
                    fs::create_dir_all(b.parent().context("Backup")?)?;
                    fs::rename(&dest, &b)?;
                    Some(b)
                } else {
                    None
                };
                journal[k] = json!({"target":t,"backup":backup});
                save(&folder.join("journal.json"), &journal)?;
                symlink(t, dest)?;
            }
            merge(&mut db, journal.clone())?;
            self.check_links(&db)?;
            if action == "migrate" {
                save(&marker, &json!({"old":before,"new":db}))?;
            }
            save(&registry, &db)
        })();
        if let Err(error) = result {
            for k in swapped.iter().rev() {
                replace_link(&self.home.join(k), Path::new(s(&before[k]["target"])))?;
            }
            self.restore_links(&mut journal)?;
            if self.cfg.exists() {
                fs::rename(&self.cfg, folder.join("failed"))?;
            }
            if existed {
                backup_dir(&folder.join("profile"), &self.cfg)?;
            }
            if action == "migrate" && marker.exists() {
                fs::remove_file(marker)?;
            }
            return Err(error);
        }
        if action == "revert" {
            fs::remove_file(marker)?;
        }
        println!("Backup em {}", folder.display());
        Ok(())
    }
}
