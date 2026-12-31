use super::*;
use std::os::fd::AsRawFd;

impl App {
    fn airplane(&self, on: bool) -> Result<()> {
        let wifi = out(&["nmcli", "radio", "wifi"]);
        let bt = out(&["bluetoothctl", "show"]);
        ensure!(
            !on || matches!(wifi.as_str(), "enabled" | "disabled") || bt.contains("Powered:"),
            "Rádios indisponíveis"
        );
        let states = json!({"wifi":wifi=="enabled","bt":bt.contains("Powered: yes")});
        if on {
            self.prefs("radios", &states)?;
        }
        let saved = self.cache("radios", load(&self.run.join("radio"), json!({})));
        let mut done: Vec<Vec<&str>> = vec![];
        for (k, mut cmd) in [
            ("wifi", vec!["nmcli", "radio", "wifi"]),
            ("bt", vec!["bluetoothctl", "power"]),
        ] {
            if saved[k] == true && states[k] == on {
                cmd.push(if on { "off" } else { "on" });
                if let Err(err) = call(&cmd) {
                    for mut c in done {
                        c.pop();
                        c.push(if on { "on" } else { "off" });
                        ok(&c);
                    }
                    return Err(err);
                }
                done.push(cmd);
            }
        }
        Ok(())
    }
    fn update_style(&self, a: &[&str]) -> Result<()> {
        let data = self.studio();
        let active = data["active"].clone();
        let mut slots = data["slots"].clone();
        let mut previous = data["previous"].clone();
        let next = match a {
            ["save", idx, raw] => {
                let i = idx.parse::<usize>()?;
                let v = serde_json::from_str(raw)?;
                ensure!(i < 3 && style(&v), "Estilo ou espaço inválido");
                slots[i] = v;
                active.clone()
            }
            ["apply", raw] => serde_json::from_str(raw)?,
            ["undo"] => previous.clone(),
            _ => bail!("studio apply JSON | save 0..2 JSON | undo"),
        };
        ensure!(style(&next), "Estilo inválido");
        if next != active {
            previous = active;
        }
        let mut raw = next;
        merge(&mut raw, json!({"slots":slots,"previous":previous}))?;
        self.prefs("appearance", &raw)
    }
    pub fn edit(&self, cmd: &str, a: &[&str]) -> Result<()> {
        let lock = fs::OpenOptions::new()
            .create(true)
            .truncate(false)
            .write(true)
            .open(self.run.join("mutex"))?;
        // O descritor fica aberto até o término da transação.
        ensure!(
            unsafe { libc::flock(lock.as_raw_fd(), libc::LOCK_EX) } == 0,
            "Falha no bloqueio"
        );
        let mut p = self.profile()?;
        let mut changes = vec![];
        let mut notes = self.cache("notes", json!({}));
        let pending = self.run.join("pending");
        let backup = a
            .first()
            .map(|q| self.expand(q))
            .unwrap_or_else(|| self.cfg.join("export.json"));
        let mode = self.mode(&p);
        match (cmd, a) {
            ("gamemode" | "auto", [action]) => return self.game(&p, action, cmd == "auto"),
            ("theme", ["export", path]) => {
                return save(
                    Path::new(path),
                    &read(&self.cfg.join("state.json"))?["colors"],
                )
            }
            ("theme", ["import", path]) => {
                let t = read(Path::new(path))?;
                let themes = self.src("themes")?;
                let base = themes["dark"].as_object().context("Tema")?;
                ensure!(t.as_object().is_some_and(|o|o.len()==base.len()&&base.keys().all(|k|color(&t[k]))),"Paleta inválida");
                self.prefs(mode, &t)?;
                p["accent"] = json!("");
                p["dynamic"] = json!(false);
                changes.push("theme");
            }
            ("theme", [v]) => {
                p["theme"] = json!(if *v == "toggle" {
                    if mode == "dark" {
                        "light"
                    } else {
                        "dark"
                    }
                } else {
                    *v
                });
                p["schedule"] = json!("manual");
                changes.push("theme");
            }
            ("backup", _) => {
                save(&backup, &p)?;
                println!("{}", backup.display());
                let _ = self.ipc(&["message", "Perfil exportado"]);
                return Ok(());
            }
            ("restore" | "reset", _) => {
                let mut next = self.src("defaults")?;
                if cmd == "restore" {
                    merge(&mut next, read(&backup)?)?;
                    self.validate(&next)?;
                    for k in "screen scale autostart browser files terminal airplane clipboard weather schedule nightLight idle sleep".split_whitespace(){next[k]=p[k].clone();}
                }
                self.prefs("before", &p)?;
                p = next;
                changes.push("*");
            }
            ("appearance", [bar, dock]) => {
                let mut v = self.studio()["active"].clone();
                v["bar"] = json!(bar.parse::<i64>()?);
                v["dock"] = json!(dock.parse::<i64>()?);
                self.update_style(&["apply", &v.to_string()])?;
            }
            ("effects", [k, v]) => {
                let mut fx = self.effects();
                match *k {
                    "preset" if *v == "custom" || speed(v).is_some() => {
                        fx["preset"] = json!(v);
                        changes.extend(["motion", "duration"]);
                    }
                    "gestures" if matches!(*v, "on" | "off") => fx["gestures"] = json!(*v == "on"),
                    _ => bail!("Opção de movimento inválida"),
                };
                self.prefs("effects", &fx)?;
            }
            ("studio", _) => self.update_style(a)?,
            ("set", [key, raw]) => {
                let k = *key;
                let old = p.clone();
                p[k] = serde_json::from_str(raw)?;
                self.validate(&p)?;
                changes.push(k);
                match k {
                    "dnd" if hypr() => {
                        ensure!(
                            !self.run.join("game").exists(),
                            "Desative o modo Gamer primeiro"
                        );
                        if dunst().is_some() {
                            call(&["dunstctl", "set-paused", &p[k].to_string()])?;
                        }
                    }
                    "theme" => p["schedule"] = json!("manual"),
                    "scale" | "screen" => {
                        ensure!(!pending.exists(), "Confirme ou aguarde a reversão");
                        let token = now().to_string();
                        save(
                            &pending,
                            &json!({"screen":old["screen"],"scale":old["scale"],"token":token}),
                        )?;
                        if let Err(e) = detached(&[
                            "bash",
                            "-c",
                            r#"sleep 15; exec "$1" rollback "$2""#,
                            "noctis",
                            &self.cli,
                            &token,
                        ]) {
                            fs::remove_file(&pending)?;
                            return Err(e);
                        }
                    }
                    "airplane" if p[k] != old[k] => self.airplane(p[k] == true)?,
                    "history" if p[k] == false => self.prefs("history", &json!([]))?,
                    _ => {}
                }
            }
            ("confirm", []) | ("rollback", [_]) => {
                if !pending.exists() {
                    return Ok(());
                }
                if cmd == "rollback" {
                    let v = read(&pending)?;
                    if v["token"] != a[0] {
                        return Ok(());
                    }
                    p["scale"] = v["scale"].clone();
                    p["screen"] = v["screen"].clone();
                    self.validate(&p)?;
                    changes.push("scale");
                }
                fs::remove_file(pending)?;
            }
            ("wall" | "shuffle", _) => {
                let walls = self.gallery(&p);
                ensure!(!walls.is_empty(), "Galeria vazia");
                let wall = if cmd == "wall" {
                    *a.first().context("Imagem ausente")?
                } else {
                    &walls[now() as usize % walls.len()]
                };
                ensure!(walls.iter().any(|w| w == wall), "Imagem fora da galeria");
                if let Some(screen) = a.get(1).filter(|x| !x.is_empty()) {
                    p["outputs"][*screen] = json!(wall);
                    changes.push("outputs");
                } else {
                    let k = if mode == "dark" {
                        "wallDark"
                    } else {
                        "wallLight"
                    };
                    p[k] = json!(wall);
                    p["outputs"] = json!({});
                    changes.push(k);
                }
            }
            ("pin", [x, y]) => {
                p["pinX"] = json!(x.parse::<i64>()?);
                p["pinY"] = json!(y.parse::<i64>()?);
                changes.extend(["pinX", "pinY"]);
            }
            ("recent", [app]) => {
                let mut list = vec![json!(app)];
                list.extend(
                    arr(&self.recent()?)
                        .iter()
                        .filter(|x| *x != *app)
                        .take(29)
                        .cloned(),
                );
                self.prefs("recent", &json!(list))?;
            }
            ("archive" | "clear", _) => {
                let mut list = arr(&self.cache("history", json!([]))).to_vec();
                if cmd == "archive" && p["history"] == true {
                    list.insert(
                        0,
                        serde_json::from_str(a.first().context("Aviso ausente")?)?,
                    );
                }
                if cmd == "clear" {
                    list.retain(|v| {
                        a.first()
                            .is_some_and(|k| v["stamp"].to_string().trim_matches('"') != *k)
                    });
                }
                list.truncate(100);
                self.prefs("history", &json!(list))?;
            }
            ("note", [k, v]) => {
                notes[*k] = if matches!(*k, "tasks" | "start") {
                    serde_json::from_str(v)?
                } else {
                    json!(v)
                };
                self.prefs("notes", &notes)?;
            }
            ("alarm", [v]) => {
                let t = Local::now();
                let when = if let Some((h, m)) = v.split_once(':') {
                    let target = t
                        .date_naive()
                        .and_hms_opt(h.parse()?, m.parse()?, 0)
                        .context("Hora inválida")?;
                    let date = if target <= t.naive_local() {
                        target + chrono::Duration::days(1)
                    } else {
                        target
                    };
                    date.and_local_timezone(Local)
                        .earliest()
                        .context("Hora inválida")?
                        .timestamp()
                } else {
                    let mins = v.parse::<i64>()?;
                    if mins <= 0 {
                        0
                    } else {
                        t.timestamp()
                            .checked_add(mins.checked_mul(60).context("Tempo inválido")?)
                            .context("Tempo inválido")?
                    }
                };
                notes["alarm"] = json!(when);
                self.prefs("notes", &notes)?;
            }
            ("tick", []) => {
                let date = today();
                if notes["notified"] != date
                    && !s(&notes[&date]).is_empty()
                    && ok(&["notify-send", "NOCTIS", s(&notes[&date])])
                {
                    notes["notified"] = json!(date);
                    self.prefs("notes", &notes)?;
                }
                if notes["alarm"]
                    .as_f64()
                    .is_some_and(|t| t > 0. && t <= Local::now().timestamp() as f64)
                {
                    ok(&["notify-send", "-u", "critical", "NOCTIS", "Tempo esgotado"]);
                    notes["alarm"] = json!(0);
                    self.prefs("notes", &notes)?;
                } else if self.cache("state", json!({}))["mode"] == mode {
                    return Ok(());
                }
                changes.push("theme");
            }
            ("generate", []) => {}
            _ => bail!("Comando ou argumentos inválidos: {cmd}"),
        }
        self.validate(&p)?;
        if !changes.is_empty() || !self.cfg.join("profile.json").exists() {
            self.prefs("profile", &p)?;
        }
        self.apply(&p, &changes)
    }
}
