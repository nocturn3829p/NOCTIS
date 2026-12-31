<p align="center">
  <img src="assets/logo/noctis.svg" width="76" alt="NOCTIS crescent moon">
</p>

<h1 align="center">NOCTIS</h1>

<p align="center">
  A desktop shell for Arch Linux and Hyprland, built with Rust and Quickshell.
</p>

<p align="center">
  <strong>3.1.0-alpha.1</strong> · Linux x86_64 · Wayland · <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <a href="#installation">Install</a> ·
  <a href="#migrate-from-300">Migrate from 3.0.0</a> ·
  <a href="#shortcuts">Shortcuts</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#development">Development</a>
</p>

NOCTIS brings an adaptive bar, a window dock, an app launcher and a control center to Hyprland. Quickshell draws the interface in QML. A Rust executable manages the session, validates preferences and generates configuration files for Hyprland, Kitty, GTK and Qt.

> [!IMPORTANT]
> This is the first Rust alpha. The backend has passed isolated tests, including migration and rollback with simulated graphical tools. A complete Arch Linux session with the Rust backend still needs testing. Start with a VM or a separate user account. Check screen locking on your machine before relying on suspend.

| Midnight | Dawn |
|:---:|:---:|
| ![Midnight dark theme preview](docs/previas/midnight.png) | ![Dawn light theme preview](docs/previas/dawn.png) |

*These offscreen previews show the themes from an earlier QML build. The current layout may differ.*

## What you can do

- **Find apps and windows.** Open the launcher, type part of an app name or search open windows by title.
- **Customize the desktop.** Preview accent colors, change bar and dock sizes, save three styles and undo the last change.
- **Control your session.** Adjust audio, toggle night light, take screenshots and choose a power profile supported by your system.
- **Reduce distractions.** Use Game Mode to hide the dock, disable motion and silence notifications. Reduced motion is also available separately.
- **Monitor system activity.** The bar uses a lightweight set of readings. Opening the dashboard or pinning the system widget enables graphs and GPU queries.

## Installation

Already running a registered NOCTIS 3.0.0 installation? Follow steps 1 and 2, then go to [migration](#migrate-from-300).

### 1. Check your system

| Component | Requirement |
| --- | --- |
| System | Arch Linux x86_64 with a systemd user session |
| Compositor | Hyprland **0.57.x** with Lua configuration |
| Shell | Quickshell 0.3.2 and Qt 6 are the reference versions |
| Source builds | Rust 1.85 or newer, Cargo and a C linker |

The installer checks for Hyprland 0.57.x and stops on other versions. Check the installed package and the version offered by your configured repositories before proceeding.

```bash
pacman -Q hyprland
pacman -Si hyprland
```

If Hyprland is missing, the first command will report it. If the repository offers a different series, check compatibility before installing. The installer can offer a full system upgrade when dependencies are missing.

### 2. Get the project and test it

Choose a permanent location. The examples use `~/NOCTIS-Rust` so an existing `~/NOCTIS` directory stays untouched.

```bash
git clone https://github.com/nocturn3829p/NOCTIS.git ~/NOCTIS-Rust
cd ~/NOCTIS-Rust
```

If you already extracted the Rust package there, skip the clone. If you prefer to build from source, run `./scripts/build.sh` before testing. The test script also builds automatically when the executable is missing.

```bash
./rust.sh testar
```

This runs the CLI against temporary copies of your preferences, exercises theme and layout changes, and checks a unit conversion. It leaves your installed links alone.

### 3. Review the installation plan

```bash
./install.sh --dry-run
```

Review every **BACKUP** entry and check for competing bars, notification daemons and autostart scripts. The dry run includes optional components so you can see all possible destinations.

> [!WARNING]
> Run the installer as your regular user. Back up your existing dotfiles first. NOCTIS creates symbolic links into this checkout, so keep the directory in place after installation. The installer expects standard paths under your home directory.

### 4. Install from a text console

Save your work, log out of Hyprland, switch to a TTY with **Ctrl + Alt + F3** and sign in as the same user. For a first install, start with the minimal option.

```bash
cd ~/NOCTIS-Rust
./install.sh --minimal
```

| Command | What it installs |
| --- | --- |
| `./install.sh --minimal` | Core desktop, Hyprland configuration and Kitty |
| `./install.sh` | Interactive selection of optional components |
| `./install.sh --full` | Core desktop, optional apps, extra dotfiles and GTK/Qt theme links |

The prompts are in Portuguese. Enter `dark` or `light` for the initial theme. At a `[s/N]` prompt, **s** means yes and **Enter** means no. Review the package transaction before approving it. The installer may also offer to enable NetworkManager and Bluetooth at boot.

See the [core packages](packages/core) and [optional packages](packages/extra). The minimal setup does not install Firefox or Thunar, the default browser and file manager. Install them separately or choose apps you already have in Settings.

### 5. Start Hyprland

Sign in to a Hyprland session. Hyprland starts NOCTIS through a systemd user service. You can close the terminal after checking the session.

```bash
noctis version
noctis verify
```

Expect `NOCTIS 3.1.0-alpha.1`. The verifier checks the Wayland socket, Hyprland, the user service, the version reported by the interface, PipeWire and notifications. Try **Super + Space** to open the launcher and **Super + A** to open the control center.

## Migrate from 3.0.0

Keep both project directories. Migration requires an existing 3.0.0 installation registered in `~/.local/state/noctis/links.json`. The two versions share your personal preferences.

1. Run `~/NOCTIS-Rust/rust.sh testar` and confirm it succeeds.
2. Log out of Hyprland and sign in on a TTY.
3. Run `~/NOCTIS-Rust/rust.sh ativar`. Save the printed backup location.
4. Sign in to Hyprland and run `noctis verify`.

To return to 3.0.0, log out and run the following from the TTY.

```bash
~/NOCTIS-Rust/rust.sh voltar
```

This restores the previous links and regenerates the desktop state with the old CLI. It keeps your current preferences. Preserve both checkouts and the installation records until you finish testing.

## Shortcuts

**Super** is usually the Windows key. Open **Super + H** to view or edit bindings.

| Shortcut | Action |
| --- | --- |
| Super + Space | Search applications |
| Super + Enter | Open the terminal |
| Super + E / Super + B | Open the file manager / browser |
| Super + A / Super + N | Control center / notifications |
| Super + D / Super + I | Dashboard / settings |
| Super + T / Super + W | Toggle theme / choose wallpaper |
| Super + G / Super + L | Toggle Game Mode / lock the session |
| Super + Tab / Alt + Tab | Workspace overview / window switcher |
| Super + 1 through 0 | Switch to workspace 1 through 10 |
| Print / Super + Shift + S | Capture the screen / select a region |
| Super + Shift + R | Start or stop recording |

Screenshots go to `~/Pictures` and recordings go to `~/Videos`. See [all default bindings](.config/noctis/keys.json).

### Launcher examples

| Input | Result |
| --- | --- |
| `kitty` | Find a matching application |
| `@ notes` | Find a window by title |
| `# report` | Search names in your home directory |
| `= 12 km to mi` | Convert kilometers to miles |
| `: moon` | Search emoji names |
| `/ opacity` | Find a setting |

The `>` prefix runs a Bash command when you select the result. Review the command before executing it.

## Preferences

The default language is Brazilian Portuguese and the default keyboard layout is Brazilian. To select English and a US keyboard, run these commands inside the NOCTIS session. Keep the inner double quotes because the CLI reads JSON values.

```bash
noctis set language '"en_US"'
noctis set keyboard '"us"'
```

Some labels and installer messages remain in Portuguese. You can also change the theme, motion and dock size from the terminal.

```bash
noctis theme dark
noctis effects preset reduced
noctis appearance 36 32
```

| Location | Contents |
| --- | --- |
| `~/.config/noctis/profile.json` | Personal settings and shortcut overrides |
| `~/.config/noctis/appearance.json` | Active style, previous style and saved slots |
| `~/.config/noctis/effects.json` | Motion and gesture preferences |
| `~/.config/noctis/state.json` | Generated state read by Quickshell |
| `~/.local/state/noctis/backups/` | Installation backups |

Use `noctis backup` to export the general profile. Back up the entire `~/.config/noctis/` directory separately to preserve styles, effects and other personal data.

**Privacy.** Clipboard history and notification history start disabled. Enabling weather or solar scheduling sends the configured coordinates to Open-Meteo.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The shell did not appear | Run `noctis status`, then `noctis restart` inside Hyprland. |
| The interface version fails verification | Sign out and back in. Run `noctis verify` and read the interface diagnostic. |
| A VM shows a black screen | From a TTY, run `~/.local/bin/noctis set software true`, then sign in again. Use `false` to restore automatic rendering. |
| Wi-Fi, Bluetooth, brightness or Performance is missing | Check which devices and power profiles the host exposes to the guest. |
| A screenshot seems missing | Check `~/Pictures`. A clipboard failure or silent mode can hide the notification. |

For a startup failure, inspect the configuration and service logs.

```bash
~/.local/bin/noctis doctor
Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"
journalctl --user -u noctis-shell.service -b -n 60 --no-pager
```

## Updates and removal

For a Git checkout, `./update.sh` requires a clean working tree, pulls fast-forward changes and rebuilds the executable with Cargo. If you installed a precompiled package, install the build tools before using this script. A checkout without a Git remote only rebuilds the files already present.

To remove a fresh installation, log out of Hyprland and run `~/NOCTIS-Rust/uninstall.sh` from a TTY. The uninstaller restores recorded originals where the links still match. It leaves installed packages and enabled system services in place. To return to 3.0.0 after migration, use [the rollback procedure](#migrate-from-300) instead.

## Development

The Rust modules live in [src](src), the QML shell in [.config/quickshell/noctis](.config/quickshell/noctis) and the Lua configuration in [.config/hypr](.config/hypr). Bash handles the installation entry points. Python is used for test tooling, package validation and optional artwork generation.

```bash
./scripts/build.sh
cargo test --locked
cargo clippy --locked --all-targets -- -D warnings
mkdir -p .lab
python3 tests/test.py
python3 tests/regression.py
python3 tests/migration.py
node tests/shell-metrics.cjs
```

The full `./tests/run.sh` suite also requires Arch Linux, Hyprland, Quickshell, Qt 6 development tools, Lua, Fish and Matugen.

## License

NOCTIS code and original artwork are available under the [MIT License](LICENSE). See [Rust dependency licenses](docs/LICENCAS-RUST.txt) for the bundled executable. External applications, fonts and icon themes retain their own licenses.
