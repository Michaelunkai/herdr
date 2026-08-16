# herdr · WSL2 installer

> One-shot install, build, and run of [herdr](https://github.com/herdrdev/herdr) on WSL2 Ubuntu — fixing the notorious `zig not found` build failure.

---

## What is herdr?

[**herdr**](https://herdr.dev) ("herd-er") is a terminal-based runtime your coding agents live on. Instead of terminals that die when you close a window, herdr is a **background server** that owns every terminal — and you attach to it like a multiplexer.

- **Always running** — close the laptop, drop the network, restart the machine; your agents keep working and sessions come back.
- **Agent-native** — spawn `claude`, `codex`, `opencode`, and more; the sidebar shows whether each agent is `working`, `blocked`, `done`, or `idle`.
- **Parallel by design** — run many agents side by side across split panes, tabs, and per-project workspaces.
- **One Rust binary** — no Electron, runs in whatever terminal you already use.

The upstream project: [herdrdev/herdr](https://github.com/herdrdev/herdr) · Docs: [herdr.dev/docs](https://herdr.dev/docs)

---

## Why this script exists

`herdr` vendors the terminal engine `libghostty-vt`, which is compiled with **Zig** during `cargo build --release`. The build script (`build.rs`) runs `zig build`, and on a stock WSL2 Ubuntu image **Zig is not installed** — so the build dies with:

```
error: failed to execute zig build for vendored libghostty-vt:
  Os { code: 2, kind: NotFound, message: "No such file or directory" }
```

...no matter how many times you retry `cargo build`. This script fixes that (and two more traps), then builds and launches herdr for you:

| Trap | Fix in this script |
|------|--------------------|
| Zig missing entirely | Downloads and installs **Zig 0.15.2** (the exact version herdr requires) |
| Zig 0.15.x needs `lib/zig` next to its binary | Installs the full extracted tree and symlinks `bin/zig` — copying the binary alone breaks with `unable to find zig installation directory` |
| 0.15.x+ tarball renamed to `zig-x86_64-linux-<ver>` | Uses the current ziglang.org naming, not the pre-0.14 `zig-linux-x86_64-<ver>` format |
| Rust toolchain missing | Installs via rustup (stable) |

---

## Files

```
herdr/
├── install-herdr-wsl.sh   # the one-shot installer/builder/launcher
└── README.md              # this file
```

---

## Requirements

- Windows with **WSL2** and an Ubuntu distribution (tested on Ubuntu 24.04 "noble")
- Internet access
- ~5 GB free disk (Rust toolchain + Zig + herdr release build)

---

## Usage

### 1. One-shot install, build & run

From inside your WSL2 Ubuntu terminal, run the script (it's on the Windows drive, reachable at `/mnt/f/...`):

```bash
bash /mnt/f/study/shells/multiplaxer/herdr/install-herdr-wsl.sh
```

Or from `~`:

```bash
bash /mnt/c/Users/micha/Documents/install-herdr-wsl.sh   # old location, if still there
```

That's it. The script will:

1. `apt-get` the base tools (`curl`, `xz-utils`, `build-essential`, `pkg-config`, ...)
2. Install Rust (if `cargo` is missing)
3. Install **Zig 0.15.2** to `~/.local/opt/` with a symlink at `~/.local/bin/zig` (and adds `~/.local/bin` to `~/.bashrc`)
4. Clone `herdr` into `~/herdr` (reuses an existing clone, so it resumes interrupted builds)
5. `cargo build --release` (idempotent — safe to re-run)
6. Launch herdr

### 2. Run it again later

```bash
herdr
```

Attaches to your existing background session. Everything you left running is still there.

---

## Using herdr

Once the TUI opens:

- **Click** panes, tabs, workspaces, and agents to focus them. Drag borders to resize. **Right-click** for context menus. Drag-select text to copy (no Ctrl+C needed).
- **Start an agent**: type `claude`, `codex`, `opencode`, etc. in a pane — herdr detects it and shows its status in the sidebar.
- **Keyboard** (tmux-style prefix, `ctrl+b` first):

  | Action | Keys |
  |--------|------|
  | Split right | `ctrl+b v` |
  | Split down | `ctrl+b -` |
  | New tab | `ctrl+b c` |
  | Next / previous tab | `ctrl+b n` / `ctrl+b p` |
  | Workspace navigation | `ctrl+b w` |
  | New workspace | `ctrl+b shift+n` |
  | Detach client | `ctrl+b q` |
  | Show all bindings | `ctrl+b ?` |
  | Copy mode | `ctrl+b [` |

- **Detach & survive**: press `ctrl+b q` or just close the terminal. Agents keep running. Run `herdr` again to reattach.
- **Stop everything**:

```bash
herdr server stop
```

---

## WSL2 tips

- **Keep agents alive across Windows restarts**: herdr's server runs in WSL; as long as WSL itself isn't shut down (`wsl --shutdown`), your agents persist. For full restart-survival, look into WSL's systemd/`wsl.conf` autostart or a `tmux`/`screen`-style wrapper.
- **Reattach over SSH**: herdr supports `--remote` workflows, so you can attach from another machine.
- **Local AI combo**: since your box already runs `llama.cpp`, you can leave a model server running in one herdr pane and have coding agents consume it from other panes.

---

## Troubleshooting

**"zig: command not found" after running the script once**
Source your shell again: `source ~/.bashrc`, or log out/in. The script already added `~/.local/bin` to your `PATH`.

**`unable to find zig installation directory '.../zig': FileNotFound`**
The Zig binary was installed without its `lib/` directory (e.g. you copied `zig` alone). Re-run this script — it detects a broken install via `zig env` and reinstalls the full tree.

**Build still fails after installing Zig**
Make sure `zig version` prints `0.15.2`. Newer Zig releases are not compatible with the vendored `libghostty-vt` (it pins `minimum_zig_version = "0.15.2"`). This script enforces that version.

**Cargo error mentioning `build.rs:80` / `build.rs:81`**
That's the Zig-related failure this script solves — running it again will use the now-correct Zig install.

---

## Reference

| | |
|---|---|
| Project | [herdrdev/herdr](https://github.com/herdrdev/herdr) |
| Website | [herdr.dev](https://herdr.dev) |
| Docs | [herdr.dev/docs](https://herdr.dev/docs) |
| Zig | [ziglang.org](https://ziglang.org/download/) — 0.15.2 |
