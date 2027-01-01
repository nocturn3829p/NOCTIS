use anyhow::{bail, ensure, Context, Result};
use chrono::{Local, Timelike};
use regex::Regex;
use serde_json::{json, Value as V};
use std::{
    env, fs,
    io::Write,
    os::unix::{
        fs::{symlink, FileTypeExt, PermissionsExt},
        process::CommandExt,
    },
    path::{Path, PathBuf},
    process::{Command, Output, Stdio},
    thread::sleep,
    time::Duration,
};
mod actions;
mod edit;
mod links;
mod metrics;
mod profile;
mod render;
mod search;
mod session;
use metrics::*;
use profile::*;
use session::*;
const VERSION: &str = env!("CARGO_PKG_VERSION");
struct App {
    root: PathBuf,
    home: PathBuf,
    cfg: PathBuf,
    run: PathBuf,
    shell: String,
    cli: String,
    qml: bool,
}
fn now() -> i64 {
    Local::now().timestamp_nanos_opt().unwrap_or_default()
}
fn s(v: &V) -> &str {
    v.as_str().unwrap_or("")
}
fn n(v: &V) -> i64 {
    v.as_i64().unwrap_or_default()
}
fn st(p: &Path) -> &str {
    p.to_str().unwrap_or_default()
}
fn read(p: &Path) -> Result<V> {
    serde_json::from_slice(&fs::read(p).with_context(|| p.display().to_string())?)
        .with_context(|| p.display().to_string())
}
fn load(p: &Path, d: V) -> V {
    read(p)
        .ok()
        .filter(|v| std::mem::discriminant(v) == std::mem::discriminant(&d))
        .unwrap_or(d)
}
fn save(p: &Path, v: &V) -> Result<()> {
    write(p, &serde_json::to_string_pretty(v)?)
}
fn write(p: &Path, data: &str) -> Result<()> {
    let dir = p.parent().context("Destino inválido")?;
    fs::create_dir_all(dir)?;
    if !p.is_symlink() && p.is_file() && fs::read(p)? == data.as_bytes() {
        return Ok(());
    }
    let tmp = dir.join(format!(".noctis-{}-{}", std::process::id(), now()));
    let mut f = fs::File::create_new(&tmp)?;
    let result = f
        .write_all(data.as_bytes())
        .and_then(|_| fs::rename(&tmp, p));
    if result.is_err() {
        let _ = fs::remove_file(tmp);
    }
    Ok(result?)
}
fn merge(a: &mut V, b: V) -> Result<()> {
    a.as_object_mut()
        .context("Objeto esperado")?
        .extend(b.as_object().context("JSON inválido")?.clone());
    Ok(())
}
fn entries(p: impl AsRef<Path>) -> impl Iterator<Item = PathBuf> {
    fs::read_dir(p)
        .into_iter()
        .flatten()
        .flatten()
        .map(|e| e.path())
}
fn text(p: impl AsRef<Path>) -> String {
    fs::read_to_string(p).unwrap_or_default().trim().to_owned()
}
fn available(name: &str) -> bool {
    !name.is_empty()
        && env::split_paths(&env::var_os("PATH").unwrap_or_default()).any(|p| {
            p.join(name).metadata().is_ok_and(|metadata| {
                metadata.is_file() && metadata.permissions().mode() & 0o111 != 0
            })
        })
}
fn proc(cmd: &[&str], secs: u32) -> Result<Output> {
    let mut c = Command::new("timeout");
    c.args(["-k", "2", &secs.to_string()]).args(cmd);
    Ok(c.output()?)
}
fn string(x: &[u8]) -> String {
    String::from_utf8_lossy(x).trim().into()
}
fn out(cmd: &[&str]) -> String {
    let mut c = vec!["env", "LC_ALL=C"];
    c.extend(cmd);
    proc(&c, 2)
        .ok()
        .filter(|x| x.status.success())
        .map(|x| string(&x.stdout))
        .unwrap_or_default()
}
fn call(cmd: &[&str]) -> Result<()> {
    let r = proc(cmd, 12)?;
    ensure!(
        r.status.success(),
        "{} ({}): {}",
        cmd[0],
        r.status,
        string(&r.stderr)
    );
    Ok(())
}
fn ok(cmd: &[&str]) -> bool {
    call(cmd).is_ok()
}
fn exec(cmd: &[&str]) -> Result<()> {
    Err(Command::new(cmd[0]).args(&cmd[1..]).exec().into())
}
fn pause(ms: u64) {
    sleep(Duration::from_millis(ms))
}
fn hypr() -> bool {
    env::var("HYPRLAND_INSTANCE_SIGNATURE").is_ok_and(|x| !x.is_empty())
}
impl App {
    fn new(qml: bool) -> Result<Self> {
        let root = env::current_exe()?
            .ancestors()
            .nth(3)
            .context("Raiz ausente")?
            .to_owned();
        ensure!(
            root.join(".config/noctis/defaults.json").is_file(),
            "Compile dentro da pasta NOCTIS"
        );
        let home = PathBuf::from(env::var("HOME")?);
        let cfg = home.join(".config/noctis");
        let run = env::var_os("XDG_RUNTIME_DIR")
            .map(PathBuf::from)
            .unwrap_or(cfg.clone())
            .join("noctis");
        Ok(Self {
            cli: st(&root.join(".local/bin/noctis")).into(),
            shell: st(&root.join(".config/quickshell/noctis")).into(),
            root,
            home,
            cfg,
            run,
            qml,
        })
    }
    fn ipc(&self, args: &[&str]) -> Result<()> {
        let mut c = vec!["qs", "ipc", "-p", &self.shell, "call", "noctis"];
        c.extend(args);
        call(&c)
    }
}
fn main() -> Result<()> {
    // Configurações e capturas são privadas por padrão.
    unsafe {
        libc::umask(0o077);
    }
    let args: Vec<_> = env::args().skip(1).collect();
    let mut a: Vec<_> = args.iter().map(String::as_str).collect();
    let qml = a.first() == Some(&"--qml");
    if qml {
        a.remove(0);
    }
    let app = App::new(qml)?;
    let cmd = if a.is_empty() { "help" } else { a.remove(0) };
    if let Err(e) = app.dispatch(cmd, &a) {
        eprintln!("NOCTIS: {e:#}");
        if !qml && hypr() && cmd != "verify" {
            let _ = app.ipc(&["message", &e.to_string()]);
        }
        std::process::exit(1)
    }
    Ok(())
}
