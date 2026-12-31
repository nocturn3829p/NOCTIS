use super::*;
pub fn notifications() -> bool {
    out(&[
        "busctl",
        "--user",
        "call",
        "org.freedesktop.DBus",
        "/org/freedesktop/DBus",
        "org.freedesktop.DBus",
        "NameHasOwner",
        "s",
        "org.freedesktop.Notifications",
    ]) == "b true"
}
pub fn socket() -> bool {
    env::var_os("XDG_RUNTIME_DIR")
        .zip(env::var_os("WAYLAND_DISPLAY"))
        .is_some_and(|(r, d)| {
            PathBuf::from(r)
                .join(d)
                .metadata()
                .is_ok_and(|m| m.file_type().is_socket())
        })
}
fn unit(name: &str, on: bool, cmd: &[&str]) -> bool {
    let service = format!("noctis-{name}");
    if !on {
        return ok(&["systemctl", "--user", "stop", &service]);
    }
    if ok(&["systemctl", "--user", "is-active", &service]) {
        return true;
    }
    ok(&[
        &[
            "systemd-run",
            "--user",
            "--collect",
            &format!("--unit={service}"),
            "--property=PartOf=graphical-session.target",
        ][..],
        cmd,
    ]
    .concat())
}
pub fn detached(args: &[&str]) -> Result<std::process::Child> {
    let mut c = Command::new(args[0]);
    c.args(&args[1..])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null());
    // Não manter a sessão ou os pipes do lançador abertos.
    unsafe {
        c.pre_exec(|| {
            if libc::setsid() < 0 {
                Err(std::io::Error::last_os_error())
            } else {
                Ok(())
            }
        });
    }
    Ok(c.spawn()?)
}
impl App {
    fn background(&self, p: &V) {
        unit(
            "night",
            p["nightLight"] == true,
            &["hyprsunset", "-t", "4200"],
        );
        unit(
            "clip",
            p["clipboard"] == true,
            &["wl-paste", "--type", "text", "--watch", "cliphist", "store"],
        );
        unit(
            "inhibit",
            p["idle"] == false || self.run.join("game").exists(),
            &[
                "systemd-inhibit",
                "--what=idle",
                "--who=NOCTIS",
                "--why=Apresentação",
                "sleep",
                "infinity",
            ],
        );
        if out(&["pgrep", "-x", "hypridle"]).is_empty()
            || ok(&["systemctl", "--user", "is-active", "noctis-idle"])
        {
            unit("idle", false, &[]);
            unit(
                "idle",
                true,
                &["hypridle", "-c", st(&self.cfg.join("hypridle.conf"))],
            );
        }
    }
    pub fn apply(&self, p: &V, changes: &[&str]) -> Result<()> {
        self.generate(p)?;
        let linked = |f: &str| {
            self.home
                .join(f)
                .canonicalize()
                .is_ok_and(|x| x == self.root.join(f))
        };
        if !hypr() || !linked(".config/hypr/hyprland.lua") {
            ensure!(
                changes != ["nightLight"],
                "Luz noturna requer Hyprland da NOCTIS"
            );
            return Ok(());
        }
        let changed = |keys: &str| {
            changes.contains(&"*") || keys.split_whitespace().any(|k| changes.contains(&k))
        };
        if changed("theme motion layout scale screen accent shadow opacity pointer keyboard gaps natural duration blur bindings cursor game schedule vrr dynamic wallDark wallLight icons contrast day night"){
 call(&["hyprctl","reload"])?;ok(&["hyprctl","setcursor",s(&self.cache("state",json!({}))["cursor"]),"24"]);
 if linked(".config/kitty/kitty.conf"){ok(&["pkill","-USR1","-u",&unsafe{libc::getuid()}.to_string(),"-x","kitty"]);}
 }
        if changed("game idle sleep clipboard") {
            self.background(p)
        } else if changed("nightLight") {
            let on = p["nightLight"] == true;
            unit("night", on, &["hyprsunset", "-t", "4200"]);
            pause(250);
            ensure!(
                ok(&["systemctl", "--user", "is-active", "noctis-night.service"]) == on,
                "Confira noctis-night.service"
            );
        }
        Ok(())
    }
    pub fn game(&self, p: &V, action: &str, auto: bool) -> Result<()> {
        let f = self.run.join("game");
        let prev = load(&f, json!({}));
        if auto && prev["manual"] == true {
            return Ok(());
        }
        let on = match action {
            "toggle" => !f.exists(),
            "on" => true,
            "off" => false,
            _ => bail!("on/off/toggle"),
        };
        if on == f.exists() {
            return Ok(());
        }
        if on {
            let old = if hypr() {
                out(&["powerprofilesctl", "get"])
            } else {
                String::new()
            };
            let change = !old.is_empty()
                && old != "performance"
                && power().0.iter().any(|k| k == "performance");
            let d = if hypr() { dunst() } else { None };
            save(
                &f,
                &json!({"manual":!auto,"energy":if change{&old}else{""},"dunst":d}),
            )?;
            if change && !ok(&["powerprofilesctl", "set", "performance"]) {
                let _ = self.ipc(&["message", "Gamer ativo sem perfil performance"]);
            }
            if d == Some(false) {
                ok(&["dunstctl", "set-paused", "true"]);
            }
        } else {
            if prev["dunst"] == false && dunst() == Some(true) {
                ok(&["dunstctl", "set-paused", "false"]);
            }
            if power().0.iter().any(|k| k == s(&prev["energy"])) {
                ok(&["powerprofilesctl", "set", s(&prev["energy"])]);
            }
            fs::remove_file(f)?;
        }
        self.apply(p, &["game"])
    }
    pub fn serve(&self) -> Result<()> {
        if !socket() {
            eprintln!("Sessão Wayland encerrada");
            return Ok(());
        }
        let mut c = Command::new("quickshell");
        c.args(["-n", "-p", &self.shell])
            .env_remove("NOCTIS_EXTERNAL_NOTIFICATIONS");
        if notifications() {
            c.env("NOCTIS_EXTERNAL_NOTIFICATIONS", "1");
        }
        if self.profile()?["software"] == true {
            c.env("QT_QUICK_BACKEND", "software");
        }
        Err(c.exec().into())
    }
    pub fn start(&self, login: bool) -> Result<()> {
        let keys:Vec<_>="WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_RUNTIME_DIR PATH XDG_CURRENT_DESKTOP DISPLAY XDG_SESSION_TYPE QT_QPA_PLATFORMTHEME XCURSOR_THEME XCURSOR_SIZE".split_whitespace().filter(|k|env::var(k).is_ok_and(|x|!x.is_empty())).collect();
        ensure!(socket() && hypr(), "Inicie dentro da sessão Hyprland");
        if ok(&["systemctl", "--user", "is-active", "noctis-shell.service"])
            || self.ipc(&["ping"]).is_ok()
        {
            return Ok(());
        }
        let pending = self.run.join("pending");
        if pending.exists() {
            call(&[&self.cli, "rollback", s(&read(&pending)?["token"])])?;
        }
        call(&[&["systemctl", "--user", "import-environment"][..], &keys].concat())?;
        if login {
            ok(&[
                &["dbus-update-activation-environment", "--systemd"][..],
                &keys,
            ]
            .concat());
            save(
                &self.run.join("hibernate"),
                &json!(out(&[
                    "busctl",
                    "call",
                    "org.freedesktop.login1",
                    "/org/freedesktop/login1",
                    "org.freedesktop.login1.Manager",
                    "CanHibernate"
                ])
                .contains("\"yes\"")),
            )?;
        }
        let p = self.profile()?;
        self.generate(&p)?;
        let mut cmd = vec![
            "systemd-run",
            "--user",
            "--collect",
            "--unit=noctis-shell",
            "--service-type=exec",
            "--property=PartOf=graphical-session.target",
            "--property=Restart=on-failure",
            "--property=RestartSec=2s",
            "--property=StartLimitIntervalSec=60s",
            "--property=StartLimitBurst=3",
        ];
        let vars: Vec<_> = keys.iter().map(|k| format!("--setenv={k}")).collect();
        cmd.extend(vars.iter().map(String::as_str));
        cmd.extend([self.cli.as_str(), "serve"]);
        call(&cmd)?;
        if login {
            if out(&["pgrep", "-f", "^/usr/lib/polkit-kde-authentication-agent-1"]).is_empty() {
                unit(
                    "agent",
                    true,
                    &["/usr/lib/polkit-kde-authentication-agent-1"],
                );
            }
            self.background(&p);
            for app in arr(&p["autostart"]) {
                if available(s(app)) {
                    let _ = detached(&[s(app)]);
                }
            }
        }
        Ok(())
    }
    pub fn record(&self) -> Result<()> {
        let f = self.run.join("record");
        if let Some(pid) = self.recording() {
            call(&["kill", "-INT", &pid.to_string()])?;
            fs::remove_file(f)?;
            return Ok(());
        }
        let dir = self.home.join("Videos");
        fs::create_dir_all(&dir)?;
        let mut c = detached(&[
            "wf-recorder",
            "-f",
            st(&dir.join(Local::now().format("NOCTIS-%Y%m%d-%H%M%S.mp4").to_string())),
        ])?;
        pause(350);
        ensure!(c.try_wait()?.is_none(), "Falha ao gravar");
        save(&f, &json!(c.id()))
    }
}
