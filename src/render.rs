use super::*;
impl App {
    pub fn generate(&self, p: &V) -> Result<()> {
        let keys = self.validate(p)?;
        let studio = self.studio();
        let fx = self.effects();
        let game = self.run.join("game").exists();
        let m = self.mode(p);
        let dark = m == "dark";
        let themes = self.src("themes")?;
        let mut t = themes[m].clone();
        for (k, v) in self.cache(m, json!({})).as_object().context("Tema")? {
            if color(v) && t.get(k).is_some() {
                t[k] = v.clone();
            }
        }
        let mut wall = s(&p[if dark { "wallDark" } else { "wallLight" }]).to_owned();
        if wall.is_empty() {
            wall = st(&self.root.join("assets/wallpapers").join(if dark {
                "Eclipse.png"
            } else {
                "Aurora.png"
            }))
            .into();
        }
        if p["dynamic"] == true && Path::new(&wall).is_file() {
            let key = json!([
                wall,
                fs::metadata(&wall)?
                    .modified()?
                    .duration_since(std::time::UNIX_EPOCH)?
                    .as_nanos() as u64
            ]);
            let mut cache = self.cache("palette", json!({}));
            if cache["key"] != key {
                if let Ok(r) = proc(
                    &[
                        "matugen",
                        "image",
                        &wall,
                        "--dry-run",
                        "--prefer",
                        "saturation",
                        "-j",
                        "hex",
                    ],
                    20,
                ) {
                    let v: V = serde_json::from_slice(&r.stdout).unwrap_or_default();
                    if r.status.success() && v["colors"].is_object() {
                        cache = json!({"key":key,"colors":v["colors"]});
                        self.prefs("palette", &cache)?;
                    }
                }
            }
            if cache["key"] == key {
                for (k, token) in [
                    ("accent", "primary"),
                    ("blue", "secondary"),
                    ("bg", "background"),
                    ("card", "surface_container"),
                    ("edge", "outline_variant"),
                    ("fg", "on_surface"),
                ] {
                    let c = &cache["colors"][token][m]["color"];
                    if color(c) {
                        t[k] = c.clone();
                    }
                }
            }
        }
        if p["accent"] != "" {
            t["accent"] = p["accent"].clone();
        }
        if p["contrast"] == true {
            t["muted"] = t["fg"].clone();
            t["fg"] = json!(if dark { "#FFFFFF" } else { "#000000" });
        }
        ensure!(
            t.as_object().context("Tema inválido")?.values().all(color),
            "Cor inválida"
        );
        let mut state = p.clone();
        let mode = s(&fx["preset"]);
        if let Some(ms) = speed(mode) {
            state["motion"] = json!(ms != 0);
            if ms >= 120 {
                state["duration"] = json!(ms)
            }
        }
        if game {
            merge(
                &mut state,
                json!({"blur":0,"shadow":false,"motion":false,"opacity":1,"dnd":true,"dock":false,"idle":false}),
            )?;
        }
        if ![
            PathBuf::from("/usr/share/icons"),
            self.home.join(".icons"),
            self.home.join(".local/share/icons"),
        ]
        .iter()
        .any(|p| p.join(s(&state["cursor"])).is_dir())
        {
            state["cursor"] = json!("Adwaita");
        }
        let mut lua = String::from("return {\n");
        for k in "gaps layout keyboard pointer natural motion duration opacity shadow cursor blur screen scale".split_whitespace(){let v=if k=="motion"&&mode=="reduced"{json!(false)}else{state[k].clone()};lua+=&format!("{k}={v},\n");}
        lua += &format!("vrr={},\n", game && p["vrr"] == true);
        for k in ["accent", "edge"] {
            lua += &format!("{k}=\"rgb({})\",\n", s(&t[k]).trim_start_matches('#'));
        }
        lua += "keys={\n";
        for (k, v) in keys.as_object().context("Atalhos")? {
            lua += &format!("[\"{k}\"]={v},\n");
        }
        lua += "}}";
        write(&self.cfg.join("session.lua"), &lua)?;
        merge(
            &mut state,
            json!({
                "version": VERSION,
                "effects": fx,
                "appearance": {"bar": studio["active"]["bar"],
                "dock": studio["active"]["dock"]},
                "studio": studio,
                "preview": themes,
                "colors": t,
                "game": game,
                "mode": m,
                "wall": wall,
                "keys": keys,
                "root": self.root,
                "pending": self.run.join("pending").exists(),
                "hibernate": load(&self.run.join("hibernate"),json!(false)),
                "gallery": self.gallery(p),
                "ranges": self.src("ranges")?,
                "options": self.src("options")?,
                "defaults": self.src("defaults")?,
                "stored": p,
                "notes": self.cache("notes", json!({})),
                "archive": self.cache("history",json!([])),
                "recent": self.recent()?
            }),
        )?;
        self.prefs("state", &state)?;
        let mut face = self.home.join(".face");
        if !face.is_file() {
            face = self.root.join("assets/logo/noctis.png");
        }
        for (name, dest) in [("lock.png", PathBuf::from(wall)), ("avatar.png", face)] {
            let f = self.cfg.join(name);
            if f.is_symlink() {
                if f.read_link()? == dest {
                    continue;
                }
                fs::remove_file(&f)?;
            }
            if !f.exists() {
                symlink(dest, f)?;
            }
        }
        let c = |k: &str| s(&t[k]);
        let w = |file: &str, data: &str| write(&self.cfg.join(file), data);
        let mut kitty = String::new();
        for (i, k) in "bg error ok warn blue accent blue fg muted error ok warn blue accent blue fg"
            .split_whitespace()
            .enumerate()
        {
            kitty += &format!("color{i} {}\n", c(k));
        }
        for (a, k) in [
            ("foreground", "fg"),
            ("background", "bg"),
            ("cursor", "accent"),
            ("selection_background", "accent"),
            ("selection_foreground", "bg"),
        ] {
            kitty += &format!("{a} {}\n", c(k));
        }
        w("kitty.conf", &kitty)?;
        let colors = t.as_object().context("Paleta")?;
        w(
            "colors.lua",
            &format!(
                "return {{{}}}",
                colors
                    .iter()
                    .map(|(k, v)| format!("{k}={v}"))
                    .collect::<Vec<_>>()
                    .join(",")
            ),
        )?;
        let gtk="theme_bg_color theme_fg_color theme_base_color theme_text_color theme_selected_bg_color theme_selected_fg_color accent_color accent_bg_color accent_fg_color window_bg_color window_fg_color";
        w(
            "gtk.css",
            &gtk.split_whitespace()
                .zip("bg fg card fg accent bg accent accent bg bg fg".split_whitespace())
                .map(|(name, k)| format!("@define-color {name} {};", c(k)))
                .collect::<Vec<_>>()
                .join("\n"),
        )?;
        for file in ["hyprlock.conf", "hypridle.conf"] {
            let mut data = fs::read_to_string(self.root.join(".config/hypr").join(file))?
                .replace("@wall@", st(&self.cfg.join("lock.png")))
                .replace("@avatar@", st(&self.cfg.join("avatar.png")));
            for (k, v) in colors {
                data = data.replace(
                    &format!("@{k}@"),
                    &format!("rgb({})", s(v).trim_start_matches('#')),
                );
            }
            if file == "hypridle.conf" {
                if state["idle"] == false {
                    data = data.split("listener {").next().unwrap_or("").into();
                } else if n(&state["sleep"]) > 0 {
                    data += &format!(
                        "\nlistener {{\n timeout = {}\n on-timeout = systemctl suspend\n}}\n",
                        (n(&state["sleep"]) * 60).max(360)
                    );
                }
            }
            w(file, &data)?;
        }
        let icons = s(&state["icons"]);
        w("settings.ini",&format!("[Settings]\ngtk-theme-name=Adwaita{}\ngtk-icon-theme-name={icons}\ngtk-cursor-theme-name={}\ngtk-font-name={} 10\ngtk-application-prefer-dark-theme={}\n",if dark{"-dark"}else{""},s(&state["cursor"]),s(&state["font"]),dark as u8))?;
        let pal="fg card high high edge muted fg fg fg bg base edge accent bg blue accent card fg base fg muted accent".split_whitespace().map(|k|format!("#ff{}",c(k).trim_start_matches('#'))).collect::<Vec<_>>().join(", ");
        w("qt.conf",&format!("[ColorScheme]\nactive_colors={pal}\ndisabled_colors={pal}\ninactive_colors={pal}\n"))?;
        w("qt6ct.conf",&format!("[Appearance]\ncolor_scheme_path={}/qt.conf\ncustom_palette=true\nicon_theme={icons}\nstyle=Fusion\n",self.cfg.display()))
    }
}
