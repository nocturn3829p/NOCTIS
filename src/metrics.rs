use super::*;
pub fn power() -> (Vec<String>, String) {
    let mut names = Vec::new();
    let mut cur = String::new();
    for l in out(&["powerprofilesctl", "list"]).lines() {
        let name = l.trim().trim_start_matches('*').trim();
        if matches!(name, "balanced:" | "power-saver:" | "performance:") {
            let k = name.trim_end_matches(':');
            names.push(k.to_owned());
            if l.contains('*') {
                cur = k.into();
            }
        }
    }
    if cur.is_empty() && !names.is_empty() {
        let q = out(&["powerprofilesctl", "get"]);
        if names.contains(&q) {
            cur = q;
        }
    }
    (names, cur)
}
pub fn dunst() -> Option<bool> {
    if !available("dunstctl")
        || out(&[
            "pgrep",
            "-u",
            &unsafe { libc::getuid() }.to_string(),
            "-x",
            "dunst",
        ])
        .is_empty()
    {
        return None;
    }
    out(&["dunstctl", "is-paused"]).parse().ok()
}
fn num(path: PathBuf) -> Option<u64> {
    text(path).parse().ok()
}
fn gpus() -> String {
    let mut g = vec![];
    for card in entries("/sys/class/drm") {
        let name = card.file_name().unwrap_or_default().to_string_lossy();
        if !name.starts_with("card") || name.contains('-') {
            continue;
        }
        let dev = card.join("device");
        let vendor = match text(dev.join("vendor")).as_str() {
            "0x10de" => "NVIDIA",
            "0x1002" => "AMD",
            "0x8086" => "Intel",
            _ => continue,
        };
        let status = text(dev.join("power/runtime_status"));
        let mut data = vendor.to_owned();
        if status != "active" {
            data += &format!(" {status}");
        } else if vendor == "NVIDIA" {
            if hypr() {
                if let Ok(p) = dev.canonicalize() {
                    data += " ";
                    data += &out(&[
                        "nvidia-smi",
                        "-i",
                        &p.file_name().unwrap_or_default().to_string_lossy(),
                        "--query-gpu=utilization.gpu,temperature.gpu,memory.used",
                        "--format=csv,noheader",
                    ]);
                }
            }
        } else {
            if let Some(v) = num(dev.join("gpu_busy_percent")) {
                data += &format!(" {v}%");
            }
            if let Some(v) = entries(dev.join("hwmon")).find_map(|p| num(p.join("temp1_input"))) {
                data += &format!(" {} °C", v / 1000);
            }
            if let Some(v) = num(dev.join("mem_info_vram_used")) {
                data += &format!(" {} MiB", v / 1048576);
            }
        }
        g.push(data);
    }
    g.join(" · ")
}
impl App {
    pub fn recording(&self) -> Option<u32> {
        let pid = u32::try_from(read(&self.run.join("record")).ok()?.as_u64()?).ok()?;
        (pid > 1
            && Path::new(&format!("/proc/{pid}/exe"))
                .read_link()
                .ok()?
                .ends_with("wf-recorder"))
        .then_some(pid)
    }
    pub fn metrics(&self, scope: &str) -> Result<V> {
        ensure!(
            matches!(scope, "idle" | "control" | "full"),
            "Modo de telemetria inválido"
        );
        let net = entries("/sys/class/net")
            .find(|p| !p.ends_with("lo") && text(p.join("operstate")) == "up")
            .map(|p| {
                p.file_name()
                    .unwrap_or_default()
                    .to_string_lossy()
                    .into_owned()
            })
            .unwrap_or_default();
        let light = entries("/sys/class/backlight")
            .find_map(|p| {
                let v = num(p.join("brightness"))?;
                let limit = num(p.join("max_brightness"))?;
                (limit > 0 && v <= limit).then(|| (v as f64 * 100. / limit as f64).round() as i64)
            })
            .unwrap_or(-1);
        let mut state = json!({"net":net,"light":light,"dunst":dunst()});
        if scope == "idle" {
            return Ok(state);
        }
        let (names, active) = power();
        merge(
            &mut state,
            json!({"profiles":names,"profile":active,"record":self.recording().is_some(),"night":out(&["systemctl","--user","is-active","noctis-night.service"])=="active"}),
        )?;
        if scope == "control" {
            return Ok(state);
        }
        let cpu: Vec<f64> = text("/proc/stat")
            .lines()
            .next()
            .unwrap_or("")
            .split_whitespace()
            .skip(1)
            .take(8)
            .filter_map(|x| x.parse().ok())
            .collect();
        ensure!(cpu.len() >= 5, "/proc/stat inválido");
        let uptime: f64 = text("/proc/uptime")
            .split_whitespace()
            .next()
            .context("uptime")?
            .parse()?;
        let mut sample = [uptime, cpu.iter().sum(), cpu[3] + cpu[4], 0., 0.];
        for l in text("/proc/net/dev")
            .lines()
            .skip(2)
            .filter(|l| !l.contains("lo:"))
        {
            let mut a = l.split_whitespace();
            sample[3] += a
                .nth(1)
                .and_then(|x| x.parse::<f64>().ok())
                .unwrap_or_default();
            sample[4] += a
                .nth(7)
                .and_then(|x| x.parse::<f64>().ok())
                .unwrap_or_default();
        }
        let f = self.run.join("sample");
        let last: [f64; 5] = fs::read(&f)
            .ok()
            .and_then(|d| serde_json::from_slice::<[f64; 5]>(&d).ok())
            .filter(|v| v[0] < uptime && v.iter().all(|n| (0.0..1e30).contains(n)))
            .unwrap_or(sample);
        save(&f, &json!(sample))?;
        let dt = (uptime - last[0]).max(0.01);
        let total = sample[1] - last[1];
        let idle = sample[2] - last[2];
        let usage = (total > 0. && idle >= 0. && idle <= total)
            .then(|| (100. * (1. - idle / total)).round() as u64);
        let f = self.run.join("graph");
        let mut points: Vec<_> = arr(&load(&f, json!([])))
            .iter()
            .filter_map(V::as_u64)
            .filter(|v| *v <= 100)
            .chain(usage)
            .collect();
        points.drain(..points.len().saturating_sub(48));
        save(&f, &json!(points))?;
        let mem = text("/proc/meminfo");
        let kb = |key: &str| {
            mem.lines()
                .find_map(|l| {
                    l.strip_prefix(key)?
                        .split_whitespace()
                        .next()?
                        .parse::<f64>()
                        .ok()
                })
                .unwrap_or_default()
        };
        let disk = out(&["df", "-B1", "--output=avail", st(&self.home)])
            .split_whitespace()
            .last()
            .and_then(|x| x.parse::<f64>().ok())
            .map(|v| (v / 1073741824.).round());
        let temp = entries("/sys/class/hwmon")
            .filter(|p| {
                matches!(
                    text(p.join("name")).as_str(),
                    "coretemp" | "k10temp" | "zenpower"
                )
            })
            .flat_map(entries)
            .filter(|p| {
                p.file_name().is_some_and(|x| {
                    x.to_string_lossy().starts_with("temp")
                        && x.to_string_lossy().ends_with("_input")
                })
            })
            .filter_map(num)
            .max()
            .map(|v| v / 1000);
        let rate = |i: usize| ((sample[i] - last[i]).max(0.) / dt / 1024.).round();
        merge(
            &mut state,
            json!({"cpu":usage,"temp":temp,"gpu":gpus(),"graph":points,"ram":((kb("MemTotal:")-kb("MemAvailable:"))/1048576.*10.).round()/10.,"swap":((kb("SwapTotal:")-kb("SwapFree:"))/1048576.*100.).round()/100.,"disk":disk,"up":(uptime/60.)as u64,"rx":rate(3),"tx":rate(4)}),
        )?;
        Ok(state)
    }
    pub fn weather(&self) -> Result<V> {
        let p = self.profile()?;
        if p["weather"] != true && p["schedule"] != "sun" {
            return Ok(json!({}));
        }
        let loc = json!([p["latitude"], p["longitude"]]);
        let mut old = self.cache("weather", json!({}));
        if old["loc"] != loc {
            old = json!({})
        }
        let t = Local::now().timestamp();
        if old["updated"]
            .as_f64()
            .is_some_and(|v| t as f64 - v < 1750.)
        {
            return Ok(old);
        }
        let url=format!("https://api.open-meteo.com/v1/forecast?latitude={}&longitude={}&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto&timeformat=unixtime&forecast_days=4",loc[0],loc[1]);
        let result = proc(&["curl", "-q", "-fsS", "--max-time", "8", &url], 10)
            .ok()
            .filter(|r| r.status.success())
            .and_then(|r| serde_json::from_slice::<V>(&r.stdout).ok())
            .unwrap_or_default();
        let d = &result["daily"];
        if !d["sunrise"][0].is_i64() || !d["sunset"][0].is_i64() || !result["current"].is_object() {
            return Ok(old);
        }
        let data = json!({"loc":loc,"date":today(),"updated":t,"rise":d["sunrise"][0],"set":d["sunset"][0],"current":result["current"],"daily":d});
        self.prefs("weather", &data)?;
        Ok(data)
    }
}
