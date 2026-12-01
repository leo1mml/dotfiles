#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
OS_NAME="$(uname -s)"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

DRY_RUN=0
INSTALL_DEPS=0
WITH_SYSTEM=0

usage() {
	cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Safely symlink dotfiles for macOS or Linux and optionally install dependencies.

Options:
  -d, --deps      Install core CLI/Neovim dependencies via the system package manager
  -s, --system    Also link system-level files on Linux (e.g. /etc/logid.cfg via sudo)
  -n, --dry-run   Show what would be done without modifying anything
  -h, --help      Show this help message
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
		-d|--deps)
			INSTALL_DEPS=1
			;;
		-s|--system)
			WITH_SYSTEM=1
			;;
		-n|--dry-run)
			DRY_RUN=1
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $1" >&2
			usage >&2
			exit 1
			;;
	esac
	shift
done

run_cmd() {
	if [ "$DRY_RUN" -eq 1 ]; then
		printf '[dry-run] %s\n' "$*"
	else
		"$@"
	fi
}

link_item() {
	local src="$1"
	local dest="$2"
	local use_sudo="${3:-0}"

	if [ ! -e "$src" ] && [ ! -L "$src" ]; then
		printf 'skip  %s (source missing)\n' "$src"
		return 0
	fi

	if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
		printf 'ok    %s -> %s\n' "$dest" "$src"
		return 0
	fi

	local prefix=()
	if [ "$use_sudo" -eq 1 ]; then
		prefix=(sudo)
	fi

	if [ -L "$dest" ]; then
		printf 'relink %s (replacing old symlink)\n' "$dest"
		run_cmd "${prefix[@]}" rm -f "$dest"
	elif [ -e "$dest" ]; then
		local backup="${dest}.bak.${TIMESTAMP}"
		printf 'backup %s -> %s\n' "$dest" "$backup"
		run_cmd "${prefix[@]}" mv "$dest" "$backup"
	fi

	run_cmd "${prefix[@]}" mkdir -p "$(dirname "$dest")"
	run_cmd "${prefix[@]}" ln -s "$src" "$dest"
	printf 'link  %s -> %s\n' "$dest" "$src"
}

install_deps() {
	echo ""
	echo "==> Installing dependencies for $OS_NAME..."

	case "$OS_NAME" in
		Darwin)
			if ! command -v brew >/dev/null 2>&1; then
				echo "Error: Homebrew is not installed. Install it from https://brew.sh and re-run." >&2
				return 1
			fi
			run_cmd brew install neovim git ripgrep fd tree-sitter-cli starship tmux go node
			;;
		Linux)
			if command -v paru >/dev/null 2>&1; then
				run_cmd paru -S --needed neovim git ripgrep fd tree-sitter tree-sitter-cli base-devel go nodejs npm starship tmux
			elif command -v yay >/dev/null 2>&1; then
				run_cmd yay -S --needed neovim git ripgrep fd tree-sitter tree-sitter-cli base-devel go nodejs npm starship tmux
			elif command -v pacman >/dev/null 2>&1; then
				run_cmd sudo pacman -S --needed neovim git ripgrep fd tree-sitter tree-sitter-cli base-devel go nodejs npm starship tmux
			elif command -v apt-get >/dev/null 2>&1; then
				run_cmd sudo apt-get update
				run_cmd sudo apt-get install -y neovim git ripgrep fd-find build-essential curl unzip tmux golang-go nodejs npm
				if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
					run_cmd mkdir -p "$HOME/.local/bin"
					run_cmd ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"
					echo "note  linked fdfind -> $HOME/.local/bin/fd (ensure ~/.local/bin is in PATH)"
				fi
				echo "note  if apt lacks recent tree-sitter-cli or starship, install them via cargo/homebrew/official script."
			elif command -v dnf >/dev/null 2>&1; then
				run_cmd sudo dnf install -y neovim git ripgrep fd-find gcc gcc-c++ make golang nodejs npm tmux
			else
				echo "Warning: No supported package manager (brew/paru/yay/pacman/apt-get/dnf) found." >&2
				return 1
			fi
			;;
		*)
			echo "Warning: Unsupported OS '$OS_NAME' for automatic package installation." >&2
			return 1
			;;
	esac
}

check_tools() {
	echo ""
	echo "==> Checking Neovim & CLI tooling..."
	local required=(nvim git rg fd tree-sitter)
	local optional=(cc node go starship tmux)
	local missing_req=()
	local missing_opt=()

	for tool in "${required[@]}"; do
		if ! command -v "$tool" >/dev/null 2>&1; then
			missing_req+=("$tool")
		fi
	done

	for tool in "${optional[@]}"; do
		if ! command -v "$tool" >/dev/null 2>&1; then
			missing_opt+=("$tool")
		fi
	done

	if [ "${#missing_req[@]}" -eq 0 ]; then
		echo "ok    all core tools found (${required[*]})"
	else
		echo "warn  missing recommended tools: ${missing_req[*]}"
		echo "      run '$(basename "$0") --deps' to install packages for $OS_NAME."
	fi

	if [ "${#missing_opt[@]}" -gt 0 ]; then
		echo "info  optional tools not found: ${missing_opt[*]}"
	fi
}

echo "==> Setting up dotfiles from $DOTFILES_DIR ($OS_NAME)"

# Shared user configs
link_item "$DOTFILES_DIR/nvim" "$CONFIG_DIR/nvim"
link_item "$DOTFILES_DIR/yazi" "$CONFIG_DIR/yazi"
link_item "$DOTFILES_DIR/starship.toml" "$CONFIG_DIR/starship.toml"
link_item "$DOTFILES_DIR/kitty" "$CONFIG_DIR/kitty"
link_item "$DOTFILES_DIR/alacritty" "$CONFIG_DIR/alacritty"
link_item "$DOTFILES_DIR/zellij" "$CONFIG_DIR/zellij"
link_item "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf"

# OS-specific configs
case "$OS_NAME" in
	Darwin)
		link_item "$DOTFILES_DIR/.zshrc-mac" "$HOME/.zshrc"
		link_item "$DOTFILES_DIR/aerospace" "$CONFIG_DIR/aerospace"
		;;
	Linux)
		link_item "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
		link_item "$DOTFILES_DIR/wofi" "$CONFIG_DIR/wofi"
		link_item "$DOTFILES_DIR/waybar" "$CONFIG_DIR/waybar"
		link_item "$DOTFILES_DIR/wpaperd" "$CONFIG_DIR/wpaperd"
		if [ "$WITH_SYSTEM" -eq 1 ]; then
			link_item "$DOTFILES_DIR/logid.cfg" "/etc/logid.cfg" 1
		fi
		;;
	*)
		echo "Warning: Unrecognized OS '$OS_NAME'; skipped OS-specific links." >&2
		;;
esac

if [ "$INSTALL_DEPS" -eq 1 ]; then
	install_deps
fi

check_tools
echo ""
echo "Done."
