use super::*;
const PANELS:&str="settings dashboard launcher notifications wallpaper control power overview switch clipboard shortcuts";
fn pipe(cmd: &[&str], bytes: &[u8]) -> Result<Vec<u8>> {
    let mut c = Command::new("timeout")
        .args(["-k", "2", "8"])
        .args(cmd)
        .stdin(Stdio::piped())
        .stdout(if cmd[0] == "wl-copy" {
            Stdio::null()
        } else {
            Stdio::piped()
        })
        .spawn()?;
    let sent = c.stdin.take().context("stdin")?.write_all(bytes);
    let result = c.wait_with_output()?;
    sent?;
    ensure!(result.status.success(), "Falha em {}", cmd[0]);
    Ok(result.stdout)
}
fn parse_version(r: Output) -> Result<()> {
    let clean = Regex::new(r"\x1b\[[0-9;]*m")?;
    let version = Regex::new(r"^\d+\.\d+\.\d+(?:[-+][\w.+-]+)?$")?;
    let mut detail = String::new();
    for bytes in [r.stdout, r.stderr] {
        let raw = string(&bytes);
        let data = clean.replace_all(&raw, "");
        detail += &data;
        if r.status.success() {
            let v: Vec<_> = data
                .lines()
                .map(|x| x.trim().trim_matches('"'))
                .filter(|x| version.is_match(x))
                .collect();
            if !v.is_empty() {
                ensure!(v == [VERSION], "versão recebida {}", v.join(", "));
                return Ok(());
            }
        }
    }
    bail!(
        "qs retornou {}. {}",
        r.status,
        detail.chars().take(260).collect::<String>()
    )
}
impl App {
    fn verify(&self) -> Result<()> {
        let ready = proc(
            &["qs", "ipc", "-p", &self.shell, "call", "noctis", "ready"],
            6,
        )
        .and_then(parse_version);
        let checks = [
            ("Socket Wayland", socket()),
            ("Hyprland", !out(&["hyprctl", "monitors"]).is_empty()),
            (
                "Serviço NOCTIS",
                out(&["systemctl", "--user", "is-active", "noctis-shell.service"]) == "active",
            ),
            (
                concat!("Interface ", env!("CARGO_PKG_VERSION")),
                ready.is_ok(),
            ),
            ("Áudio PipeWire", !out(&["wpctl", "status"]).is_empty()),
            ("Notificações", notifications()),
        ];
        for (name, valid) in checks {
            println!("[{}] {name}", if valid { "OK" } else { "FALHA" });
        }
        if let Err(e) = ready {
            println!("Consulta da interface: {e}");
        }
        ensure!(checks.iter().all(|(_, v)| *v), "Sessão incompleta");
        Ok(())
    }
    fn doctor(&self) -> Result<()> {
        let mut issues = vec![];
        let list = text(self.root.join("packages/core"));
        let mut cmd = vec!["pacman", "-T"];
        cmd.extend(list.split_whitespace());
        let r = proc(&cmd, 12)?;
        if !r.status.success() {
            issues.push(format!(
                "Dependências: {} {}",
                string(&r.stdout),
                string(&r.stderr)
            ));
        }
        for unit in [
            "NetworkManager",
            "bluetooth",
            "pipewire",
            "wireplumber",
            "xdg-desktop-portal-hyprland",
        ] {
            if unit == "bluetooth" && entries("/sys/class/bluetooth").next().is_none() {
                continue;
            }
            let mut cmd = vec!["systemctl"];
            if !matches!(unit, "NetworkManager" | "bluetooth") {
                cmd.push("--user")
            }
            cmd.extend(["is-active", unit]);
            if !ok(&cmd) {
                issues.push(format!("Serviço inativo: {unit}"));
            }
        }
        if !out(&["pacman", "-Q", "hyprland"]).starts_with("hyprland 0.57.") {
            issues.push("Hyprland fora da série validada".to_owned())
        }
        for name in ["mako", "swaync", "waybar", "hyprpaper"] {
            if !out(&["pgrep", "-x", name]).is_empty() {
                issues.push(format!("Possível conflito: {name}"))
            }
        }
        if !self.cfg.join("session.lua").exists() {
            issues.push("Perfil não gerado".into())
        } else if !ok(&[
            "Hyprland",
            "--verify-config",
            "-c",
            st(&self.root.join(".config/hypr/hyprland.lua")),
        ]) {
            issues.push("Lua inválido".into())
        }
        if self.ipc(&["ping"]).is_err() {
            issues.push("Noctis Shell sem resposta".into())
        }
        self.profile()?;
        ensure!(issues.is_empty(), "{}", issues.join("\n"));
        println!("NOCTIS OK");
        Ok(())
    }
    fn capture(&self, region: bool) -> Result<()> {
        pause(350);
        let pic = if region {
            let pick = Command::new("slurp").output()?;
            let spec = string(&pick.stdout);
            let err = string(&pick.stderr);
            if pick.status.code() == Some(1) && err.is_empty() {
                return Ok(());
            }
            ensure!(
                pick.status.success() && !spec.is_empty(),
                "Falha ao selecionar região {err}"
            );
            proc(&["grim", "-g", &spec, "-"], 20)?
        } else {
            proc(&["grim", "-"], 20)?
        };
        ensure!(
            pic.status.success() && pic.stdout.starts_with(b"\x89PNG\r\n\x1a\n"),
            "grim não retornou PNG {}",
            string(&pic.stderr)
        );
        let dir = self.home.join("Pictures");
        fs::create_dir_all(&dir)?;
        let path = dir.join(format!(
            "NOCTIS-{}-{}.png",
            Local::now().format("%Y%m%d-%H%M%S"),
            now()
        ));
        fs::File::create_new(&path)?.write_all(&pic.stdout)?;
        let msg = if pipe(&["wl-copy", "--type", "image/png"], &pic.stdout).is_ok() {
            "Captura salva e copiada"
        } else {
            "Captura salva, falha ao copiar"
        };
        if !self.qml {
            println!("{msg} {}", path.display())
        }
        let _ = proc(&["notify-send", "-a", "NOCTIS", msg, st(&path)], 3);
        Ok(())
    }
    pub fn dispatch(&self, cmd: &str, a: &[&str]) -> Result<()> {
        let first = || a.first().copied().context("Argumento ausente");
        if PANELS.split_whitespace().any(|x| x == cmd) {
            return self.ipc(&["show", cmd]);
        }
        let shortcut = match cmd {
            "louder" => "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+",
            "quieter" => "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-",
            "mute" => "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",
            "mic" => "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle",
            "lightUp" => "brightnessctl -c backlight -n 1 set 5%+",
            "lightDown" => "brightnessctl -c backlight -n 1 set 5%-",
            "color" => "hyprpicker -a",
            "logout" => "hyprctl dispatch hl.dsp.exit()",
            _ => "",
        };
        if !shortcut.is_empty() {
            return call(&shortcut.split_whitespace().collect::<Vec<_>>());
        }
        match cmd {
            "version" | "--version" => println!("NOCTIS {VERSION}"),
            "help" | "--help" => println!(
                "{}",
                HELP.replace("{VERSION}", VERSION)
                    .replace("{PANELS}", PANELS)
            ),
            "links" => return self.links(a),
            "verify" => return self.verify(),
            "doctor" => return self.doctor(),
            "update" => return exec(&[st(&self.root.join("update.sh"))]),
            "status" | "reload" => {
                self.ipc(&[if cmd == "status" { "ping" } else { "refresh" }])?;
                println!("OK");
            }
            "stop" | "restart" => {
                if !ok(&["systemctl", "--user", "stop", "noctis-shell.service"]) {
                    ok(&["qs", "kill", "-p", &self.shell]);
                }
                if cmd == "restart" {
                    pause(400);
                    return self.start(false);
                }
            }
            "start" | "session" => return self.start(cmd == "session"),
            "serve" => return self.serve(),
            "suspend" | "reboot" | "hibernate" | "poweroff" => return call(&["systemctl", cmd]),
            "play" | "pause" | "next" | "previous" => return call(&["playerctl", cmd]),
            "lock" => {
                if out(&["pgrep", "-x", "hyprlock"]).is_empty() {
                    return exec(&["hyprlock", "-c", st(&self.cfg.join("hyprlock.conf"))]);
                }
            }
            "lockinfo" => {
                let battery = entries("/sys/class/power_supply")
                    .find(|d| {
                        d.file_name()
                            .unwrap_or_default()
                            .to_string_lossy()
                            .starts_with("BAT")
                    })
                    .map(|d| format!("{}%   ·   ", text(d.join("capacity"))))
                    .unwrap_or_default();
                println!("{battery}{}", out(&["nmcli", "-g", "STATE", "general"]));
            }
            "capture" | "region" => return self.capture(cmd == "region"),
            "search" => return self.search(first()?, a.get(1).copied().unwrap_or("")),
            "copy" | "clip" => {
                let mut data = first()?.as_bytes().to_vec();
                if cmd == "clip" {
                    data = pipe(&["cliphist", "decode"], &data)?;
                }
                pipe(&["wl-copy"], &data)?;
            }
            "file" => return exec(&["xdg-open", first()?]),
            "brightness" => {
                let v = first()?.parse::<u8>()?;
                ensure!((1..=100).contains(&v), "Brilho inválido");
                return call(&["brightnessctl", "-c", "backlight", "set", &format!("{v}%")]);
            }
            "energy" => {
                let v = first()?;
                ensure!(
                    power().0.iter().any(|k| k == v),
                    "Perfil de energia indisponível"
                );
                return call(&["powerprofilesctl", "set", v]);
            }
            "wifi" => {
                let x = out(&["nmcli", "radio", "wifi"]);
                ensure!(
                    matches!(x.as_str(), "enabled" | "disabled"),
                    "NetworkManager indisponível"
                );
                return call(&[
                    "nmcli",
                    "radio",
                    "wifi",
                    if x == "enabled" { "off" } else { "on" },
                ]);
            }
            "bluetooth" => {
                let x = out(&["bluetoothctl", "show"]);
                ensure!(x.contains("Powered:"), "Bluetooth indisponível");
                return call(&[
                    "bluetoothctl",
                    "power",
                    if x.contains("Powered: yes") {
                        "off"
                    } else {
                        "on"
                    },
                ]);
            }
            "terminal" | "browser" | "files" => {
                let p = self.profile()?;
                let app = s(&p[cmd]);
                if available(app) {
                    return exec(&[app]);
                }
                ensure!(cmd != "terminal", "Terminal ausente {app}");
                return exec(&[
                    "xdg-open",
                    if cmd == "files" {
                        st(&self.home)
                    } else {
                        "https://archlinux.org"
                    },
                ]);
            }
            "info" | "updates" => {
                return exec(&[
                    "kitty",
                    "--hold",
                    if cmd == "info" {
                        "fastfetch"
                    } else {
                        "checkupdates"
                    },
                ])
            }
            "weather" => println!("{}", self.weather()?),
            _ => {
                fs::create_dir_all(&self.run)?;
                match cmd {
                    "metrics" => {
                        println!("{}", self.metrics(a.first().copied().unwrap_or("full"))?)
                    }
                    "record" => return self.record(),
                    _ => return self.edit(cmd, a),
                }
            }
        }
        Ok(())
    }
}

const HELP: &str = "NOCTIS {VERSION} · Rust
noctis start|stop|restart|reload|status|verify|doctor|update|backup|restore|version
noctis {PANELS}
noctis theme dark|light|toggle|export ARQUIVO|import ARQUIVO
noctis gamemode on|off|toggle
noctis set CHAVE JSON
noctis appearance BARRA ICONE
noctis studio apply JSON | save 0..2 JSON | undo
noctis effects preset quick|smooth|reduced|off|custom
noctis effects gestures on|off";
