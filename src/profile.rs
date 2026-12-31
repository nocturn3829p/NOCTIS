use super::*;
use std::collections::HashSet;
pub fn color(v: &V) -> bool {
    let x = s(v);
    x.len() == 7 && x.starts_with('#') && x[1..].bytes().all(|c| c.is_ascii_hexdigit())
}
pub fn arr(v: &V) -> &[V] {
    v.as_array().map(Vec::as_slice).unwrap_or_default()
}
pub fn today() -> String {
    Local::now().format("%F").to_string()
}
pub fn style(x: &V) -> bool {
    x.as_object().is_some_and(|o| o.len() == 5)
        && (34..=46).contains(&n(&x["bar"]))
        && (24..=44).contains(&n(&x["dock"]))
        && (8..=26).contains(&n(&x["corner"]))
        && (4..=12).contains(&n(&x["gap"]))
        && matches!(
            s(&x["tint"]),
            "auto" | "iris" | "ocean" | "mint" | "rose" | "amber"
        )
}
pub fn speed(x: &str) -> Option<i64> {
    match x {
        "quick" => Some(140),
        "smooth" => Some(240),
        "off" => Some(0),
        "reduced" => Some(90),
        _ => None,
    }
}
impl App {
    pub fn src(&self, k: &str) -> Result<V> {
        read(&self.root.join(format!(".config/noctis/{k}.json")))
    }
    pub fn cache(&self, k: &str, d: V) -> V {
        load(&self.cfg.join(format!("{k}.json")), d)
    }
    pub fn prefs(&self, k: &str, v: &V) -> Result<()> {
        save(&self.cfg.join(format!("{k}.json")), v)
    }
    pub fn profile(&self) -> Result<V> {
        let mut p = self.src("defaults")?;
        let path = self.cfg.join("profile.json");
        if path.exists() {
            merge(&mut p, read(&path)?)?;
        }
        self.validate(&p)?;
        Ok(p)
    }
    pub fn validate(&self, p: &V) -> Result<V> {
        let d = self.src("defaults")?;
        let opts = self.src("options")?;
        let ranges = self.src("ranges")?;
        let word = Regex::new(r"^[\w .-]+$")?;
        let app = Regex::new(r"^[a-zA-Z0-9_.-]+$")?;
        for (k, v) in p.as_object().context("Perfil inválido")? {
            let base = &d[k];
            ensure!(
                !base.is_null()
                    && std::mem::discriminant(v) == std::mem::discriminant(base)
                    && (!base.is_i64() || v.is_i64()),
                "Campo inválido {k}"
            );
            if let Some(r) = ranges[k].as_array() {
                ensure!(
                    (r[0].as_f64().unwrap_or_default()..=r[1].as_f64().unwrap_or_default())
                        .contains(&v.as_f64().unwrap_or(f64::NAN)),
                    "Limite {k}"
                );
            }
            if opts[k].is_array() {
                ensure!(arr(&opts[k]).contains(v), "Opção {k}");
            }
            ensure!(arr(v).iter().all(V::is_string), "Lista inválida {k}");
            if matches!(
                k.as_str(),
                "cursor" | "icons" | "font" | "terminal" | "browser" | "files" | "screen"
            ) {
                ensure!(
                    (k == "screen" && v == "") || word.is_match(s(v)),
                    "Nome inválido {k}"
                );
            }
        }
        ensure!(
            arr(&p["autostart"]).iter().all(|v| app.is_match(s(v))),
            "Programa inválido"
        );
        ensure!(p["accent"] == "" || color(&p["accent"]), "Cor inválida");
        let mut seen = HashSet::new();
        let widget = |k: &str| arr(&d["widgets"]).iter().any(|x| x == k);
        for x in arr(&p["widgets"]) {
            ensure!(widget(s(x)) && seen.insert(s(x)), "Widget inválido");
        }
        for key in ["outputs", "pins", "widgetSizes"] {
            for (k, v) in p[key].as_object().context("Mapa inválido")? {
                ensure!(
                    match key {
                        "outputs" => v.is_string(),
                        "pins" =>
                            widget(k)
                                && arr(v).len() == 2
                                && arr(v)
                                    .iter()
                                    .all(|x| x.as_u64().is_some_and(|a| a <= 16000)),
                        _ => widget(k) && (320..=900).contains(&n(v)),
                    },
                    "Campo inválido {key}"
                );
            }
        }
        let mut keys = self.src("keys")?;
        for i in 1..=10 {
            keys[format!("workspace{i}")] = json!(format!("SUPER + {}", i % 10));
            keys[format!("send{i}")] = json!(format!("SUPER + SHIFT + {}", i % 10));
        }
        for dir in ["left", "right", "up", "down"] {
            keys[format!("focus{dir}")] = json!(format!("SUPER + {dir}"));
            keys[format!("move{dir}")] = json!(format!("SUPER + SHIFT + {dir}"));
        }
        for (k, v) in p["bindings"].as_object().context("Atalhos")? {
            ensure!(!keys[k].is_null(), "Atalho desconhecido");
            keys[k] = v.clone();
        }
        let regex = Regex::new(r"^(?:(?:SUPER|ALT|CTRL|SHIFT) \+ )*[A-Za-z0-9_]+$")?;
        let mut used = HashSet::new();
        for v in keys.as_object().context("Atalhos")?.values() {
            let mut parts: Vec<_> = s(v).split(" + ").map(str::to_lowercase).collect();
            parts.sort();
            ensure!(
                regex.is_match(s(v)) && used.insert(parts),
                "Atalho inválido ou duplicado {v}"
            );
        }
        Ok(keys)
    }
    pub fn mode(&self, p: &V) -> &'static str {
        let day = n(&p["day"]);
        let w = self.cache("weather", json!({}));
        let t = Local::now().timestamp();
        let light = match s(&p["schedule"]) {
            "manual" => p["theme"] == "light",
            "sun" if w["date"] == today() && w["rise"].is_number() && w["set"].is_number() => {
                (n(&w["rise"])..n(&w["set"])).contains(&t)
            }
            _ => {
                (Local::now().hour() as i64 - day).rem_euclid(24)
                    < (n(&p["night"]) - day).rem_euclid(24)
            }
        };
        if light {
            "light"
        } else {
            "dark"
        }
    }
    pub fn expand(&self, path: &str) -> PathBuf {
        if let Some(q) = path.strip_prefix("~/") {
            self.home.join(q)
        } else {
            path.into()
        }
    }
    pub fn gallery(&self, p: &V) -> Vec<String> {
        let mut dirs = vec![self.root.join("assets/wallpapers")];
        if p["directory"] != "" {
            dirs.push(self.expand(s(&p["directory"])));
        }
        let mut v: Vec<_> = dirs
            .iter()
            .flat_map(entries)
            .filter(|x| {
                x.is_file()
                    && matches!(
                        x.extension()
                            .and_then(|a| a.to_str())
                            .unwrap_or("")
                            .to_lowercase()
                            .as_str(),
                        "png" | "jpg" | "jpeg" | "webp"
                    )
            })
            .map(|x| st(&x).to_owned())
            .collect();
        v.sort();
        v
    }
    pub fn studio(&self) -> V {
        let raw = self.cache("appearance", json!({}));
        let default = json!({"bar":36,"dock":32,"corner":20,"gap":8,"tint":"auto"});
        let mut a = default.clone();
        for k in ["bar", "dock", "corner", "gap", "tint"] {
            if let Some(v) = raw.get(k) {
                a[k] = v.clone();
            }
        }
        let safe = |v: &V| if style(v) { v.clone() } else { V::Null };
        json!({"active":if style(&a){a}else{default},"previous":safe(&raw["previous"]),"slots":(0..3).map(|i:usize|safe(&raw["slots"][i])).collect::<Vec<_>>()})
    }
    pub fn effects(&self) -> V {
        let x = self.cache("effects", json!({}));
        let m = s(&x["preset"]);
        json!({"preset":if speed(m).is_some(){m}else{"custom"},"gestures":x["gestures"].as_bool().unwrap_or(true)})
    }
    pub fn recent(&self) -> Result<V> {
        let f = self.cfg.join("recent.json");
        if !f.exists() {
            return Ok(json!([]));
        }
        if let Ok(v) = read(&f) {
            if v.is_array() && arr(&v).iter().all(V::is_string) {
                return Ok(v);
            }
        }
        if !f.is_symlink() {
            if fs::metadata(&f)?.len() > 0 {
                fs::copy(&f, self.cfg.join(format!("recent.invalid-{}", now())))?;
            }
            save(&f, &json!([]))?;
        }
        Ok(json!([]))
    }
}
