#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"
source /etc/os-release

have() { command -v "$1" >/dev/null 2>&1; }
installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
step() { printf '\n\e[1;34m==> %s\e[0m\n' "$*"; }
# at <cmd> <version-flag> <expected prefix>: is the pinned version the one on PATH?
at() { [[ "$("$1" "$2" 2>/dev/null)" == "$3"* ]]; }

# pinned versions; bump here to upgrade machines that already ran this
TMUX_V=3.7c TS_V=0.27.2 LF_V=r42 BAT_V=0.27.0 DELTA_V=0.19.2

step "fish 4 repo"
case "$ID:$VERSION_ID" in
ubuntu:*)
    if ! grep -rqs 'fish-shell/release-4' /etc/apt/sources.list.d; then
        sudo add-apt-repository -y ppa:fish-shell/release-4
    fi
    ;;
debian:12 | debian:13)
    list=/etc/apt/sources.list.d/shells:fish:release:4.list
    if [ ! -f "$list" ]; then
        repo="shells:/fish:/release:/4/Debian_${VERSION_ID}"
        curl -fsSL "https://download.opensuse.org/repositories/$repo/Release.key" | gpg --dearmor | sudo tee /etc/apt/trusted.gpg.d/shells_fish_release_4.gpg >/dev/null
        echo "deb https://download.opensuse.org/repositories/$repo/ /" | sudo tee "$list" >/dev/null
    fi
    ;;
*)
    echo "Unsupported OS: $PRETTY_NAME" >&2
    exit 1
    ;;
esac

step "apt packages"
missing=()
for pkg in make stow foot-terminfo fish vim fd-find zoxide snapd clang sccache; do
    installed "$pkg" || missing+=("$pkg")
done
if [ ${#missing[@]} -gt 0 ]; then
    sudo apt update
    sudo apt install -y "${missing[@]}"
fi

# distro versions < 3.4 break swamp-mode
step "tmux"
if ! at tmux -V "tmux $TMUX_V"; then
    curl -fsSL "https://github.com/tmux/tmux-builds/releases/download/v$TMUX_V/tmux-$TMUX_V-linux-$(uname -m | sed s/aarch64/arm64/).tar.gz" |
        sudo tar -xz --no-same-owner -C /usr/local/bin tmux
    if installed tmux; then
        sudo apt remove -y tmux
    fi
    hash -r
fi

step "dotfiles (stow)"
# drop the distro's default fish config so ours can be linked
[ -L ~/.config/fish/config.fish ] || rm -rf ~/.config/fish
make stow-remote

# env (CARGO_HOME, GOBIN, PATH, RUSTC_WRAPPER, ...) from the freshly linked profile
set +u
source ~/.bash_profile
set -u
export PATH="/snap/bin:$PATH"

# built by older versions of this script; they'd shadow the release binaries on PATH
rm -f "$CARGO_HOME/bin/bat" "$CARGO_HOME/bin/tree-sitter" "$GOBIN/lf"

step "tree-sitter"
# no musl build; the gnu one runs on glibc < 2.39 (only weak 2.39 symbols, ld.so warns)
if ! at tree-sitter --version "tree-sitter $TS_V"; then
    ts=~/.local/bin/tree-sitter
    curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/v$TS_V/tree-sitter-linux-$(uname -m | sed 's/x86_64/x64/; s/aarch64/arm64/').gz" | gunzip >"$ts"
    chmod +x "$ts"
    "$ts" --version >/dev/null 2>&1 || {
        rm "$ts"
        printf '\e[1;31mtree-sitter %s cannot run here; skipped\e[0m\n' "$TS_V" >&2
    }
fi

step "neovim"
snap list nvim >/dev/null 2>&1 || sudo snap install nvim --classic

step "fzf"
fzf_dir=~/Documents/repos/fzf
[ -d "$fzf_dir" ] || git clone --depth 1 https://github.com/junegunn/fzf.git "$fzf_dir"
[ -x "$fzf_dir/bin/fzf" ] || "$fzf_dir/install" --bin
ln -sf "$fzf_dir/bin/fzf" "$HOME/.local/bin/fzf"

arch=$(dpkg --print-architecture)

step "lf"
at lf -version "$LF_V" || curl -fsSL "https://github.com/gokcehan/lf/releases/download/$LF_V/lf-linux-$arch.tar.gz" | tar -xz -C ~/.local/bin lf

# musl build: the gnu one needs glibc >= 2.39, and the musl .deb's arch (musl-linux-*) is rejected by dpkg
step "bat"
bat_dir="bat-v$BAT_V-$(uname -m)-unknown-linux-musl"
at bat --version "bat $BAT_V" || curl -fsSL "https://github.com/sharkdp/bat/releases/download/v$BAT_V/$bat_dir.tar.gz" |
    tar -xz -C ~/.local/bin --strip-components=1 "$bat_dir/bat"
hash -r
grep -qx swamp-dark <(bat --list-themes) || bat cache --build

step "delta"
# `installed` too, so a half-configured package from an interrupted run gets fixed
if ! { installed git-delta && at delta --version "delta $DELTA_V"; }; then
    deb="git-delta_${DELTA_V}_$arch.deb"
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/$deb" "https://github.com/dandavison/delta/releases/download/$DELTA_V/$deb"
    sudo apt install -y "$tmp/$deb"
    rm -rf "$tmp"
fi

step "uv"
curl -LsSf https://astral.sh/uv/install.sh | sh
uv tool install curl -LsSf https://astral.sh/uv/install.sh | sh

printf '\n\e[1;32m==> done\e[0m\n'
