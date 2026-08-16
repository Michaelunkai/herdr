#!/usr/bin/env bash
# herdr install + build + run for WSL2 Ubuntu (mega liner)
# Fixes: build.rs:80 panic -> Zig 0.15.2 not installed
set -euo pipefail

ZIG_VER="0.15.2"
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)  ZIG_ARCH="x86_64" ;;
  aarch64) ZIG_ARCH="aarch64" ;;
  *) echo "unsupported arch: $ARCH"; exit 1 ;;
esac

SUDO=""
[ "$(id -u)" -eq 0 ] || SUDO="sudo"

$SUDO apt-get update
$SUDO apt-get install -y --no-install-recommends \
  curl xz-utils build-essential pkg-config ca-certificates git

# 1. Rust toolchain (if missing)
if ! command -v cargo >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
fi
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# 2. Zig 0.15.2 (exact version herdr requires)
# NOTE: zig 0.15.x needs lib/zig next to its real binary, so install the
# whole extracted dir and symlink -- never copy the binary alone.
ZIG_TGZ="zig-$ZIG_ARCH-linux-$ZIG_VER"
needs_zig=0
if ! command -v zig >/dev/null 2>&1; then
  needs_zig=1
elif ! zig version 2>/dev/null | grep -q "^$ZIG_VER"; then
  needs_zig=1
elif ! zig env >/dev/null 2>&1; then
  echo "existing zig is broken (missing lib dir) -- reinstalling"
  rm -f "$HOME/.local/bin/zig"
  needs_zig=1
fi
if [ "$needs_zig" -eq 1 ]; then
  TMPD="$(mktemp -d)"
  curl -fsSL -o "$TMPD/zig.tar.xz" \
    "https://ziglang.org/download/$ZIG_VER/$ZIG_TGZ.tar.xz"
  tar -C "$TMPD" -xf "$TMPD/zig.tar.xz"
  mkdir -p "$HOME/.local/opt" "$HOME/.local/bin"
  rm -rf "$HOME/.local/opt/$ZIG_TGZ"
  mv "$TMPD/$ZIG_TGZ" "$HOME/.local/opt/"
  rm -rf "$TMPD"
  if [ -x "$HOME/.local/opt/$ZIG_TGZ/bin/zig" ]; then
    ln -sf "$HOME/.local/opt/$ZIG_TGZ/bin/zig" "$HOME/.local/bin/zig"
  else
    ln -sf "$HOME/.local/opt/$ZIG_TGZ/zig" "$HOME/.local/bin/zig"
  fi
  export PATH="$HOME/.local/bin:$PATH"
  grep -q '.local/bin' "$HOME/.bashrc" 2>/dev/null || \
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
fi
zig version
zig env >/dev/null && echo "zig lib dir OK"

# 3. Build herdr
[ -d "$HOME/herdr" ] || git clone https://github.com/herdrdev/herdr "$HOME/herdr"
cd "$HOME/herdr"
cargo build --release

# 4. Run
echo
echo "Build OK -> starting herdr (ctrl+b q detaches, 'herdr' reattaches)"
exec ./target/release/herdr
