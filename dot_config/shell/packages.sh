#!/usr/bin/env bash

alias rupdate='sudo darwin-rebuild switch --flake $HOME/.local/share/nix/darwin#mac'

mupdate() {
	mise self-update --quiet
	mise upgrade --bump
	mise cache prune
}

# flake の packages.<system>.* を dry-run し、ローカルビルドが必要なら非0を返す
_nupdate_check_cache() {
	local flake_dir="$1" system attrs attr out rc=0
	system="$(nix eval --impure --raw --expr builtins.currentSystem 2>/dev/null)" || return 0
	attrs="$(nix eval --json "path:$flake_dir#packages.$system" --apply builtins.attrNames 2>/dev/null | jq -r '.[]')" || return 0
	for attr in $attrs; do
		out="$(nix build --dry-run "path:$flake_dir#packages.$system.$attr" 2>&1)"
		if [[ "$out" == *"will be built"* ]]; then
			echo "❌ キャッシュなし: $attr" >&2
			echo "$out" | grep -E '^\s+/nix/store/.*\.drv' >&2
			rc=1
		fi
	done
	return "$rc"
}

nupdate() {
	header=""
	if [ "$(gh auth status --active --hostname github.com 2>/dev/null)" ]; then
		header=" NIX_CONFIG=\"access-tokens = github.com=$(gh auth token)\""
	fi

	while IFS=$'\t' read -r item original_url; do
		[ -z "$item" ] && continue

		flake_dir=""
		case "$original_url" in
		path:*)
			flake_dir="${original_url#path:}"
			;;
		*)
			if [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/nix/$item" ]; then
				flake_dir="${XDG_DATA_HOME:-$HOME/.local/share}/nix/$item"
			fi
			;;
		esac

		if [ -n "$flake_dir" ] && [ -f "$flake_dir/flake.nix" ]; then
			cp "$flake_dir/flake.lock" "$flake_dir/flake.lock.bak" 2>/dev/null
			eval "$header nix flake update --flake \"$flake_dir\""
			# 更新後の flake にバイナリキャッシュがない(ローカルビルドが走る)derivation があれば中断してロックを戻す
			if ! _nupdate_check_cache "$flake_dir"; then
				if [ -f "$flake_dir/flake.lock.bak" ]; then
					mv "$flake_dir/flake.lock.bak" "$flake_dir/flake.lock"
				fi
				echo "⚠️ $item: キャッシュなしのビルドが必要なため更新を中断し flake.lock を戻しました" >&2
				continue
			fi
			rm -f "$flake_dir/flake.lock.bak"
		fi
		eval "$header nix profile upgrade \"$item\""
	done < <(nix profile list --json | jq -r '(.elements // {}) | to_entries[] | "\(.key)\t\(.value.originalUrl // "")"')
}

is-arch() {
	[[ -f /etc/os-release ]] && grep -qi '^ID=arch' /etc/os-release
}

is-ubuntu() {
	[[ -f /etc/os-release ]] && grep -qi '^ID=ubuntu' /etc/os-release
}

install-rust-tools() {
	# shellcheck disable=SC1083,SC2207
	components=($(chezmoi execute-template '{{.dependencies.rustup | join " " }}'))
	if [ "${#components[@]}" -gt 0 ]; then
		rustup component add "${components[@]}"
	fi
}

install-uv-tools() {
	# shellcheck disable=SC1009,SC1072,SC1073,SC1083,SC2207
	tools=($(chezmoi execute-template '{{- .dependencies.pip | quoteList | join " " -}}'))

	for tool in "${tools[@]}"; do
		"$HOME/.local/bin/uv" tool install --upgrade "$tool"
	done

	"$HOME/.local/bin/uv" tool install --upgrade --from git+https://github.com/motty-mio2/dixp.git dixp
}

install-gh-extension() {
	# shellcheck disable=SC1083,SC2207
	extensions=($(chezmoi execute-template '{{- if hasKey .dependencies "gh_extension" }}{{ .dependencies.gh_extension | join " " }}{{ end -}}'))

	for ext in "${extensions[@]}"; do
		gh extension install "$ext" --force
	done
}

install-aur() {
	sudo pacman -Sy --noconfirm --needed base-devel git
	local aur_helper="${1:-yay}"

	if [ -e "/usr/bin/$aur_helper" ]; then
		echo "$aur_helper is already installed."
	else
		WORK_DIR=$(mktemp -d)
		if [ "$aur_helper" = "paru" ]; then
			git clone https://aur.archlinux.org/paru-bin.git "$WORK_DIR" --depth 1
		else
			git clone https://aur.archlinux.org/yay-bin.git "$WORK_DIR" --depth 1
		fi
		eval cd "$WORK_DIR" && makepkg --noconfirm -si
		rm -rf "$WORK_DIR"
	fi
}

install-aur-tools() {
	local aur_helper="${1:-yay}"
	# shellcheck disable=SC2016
	# shellcheck disable=SC2016,SC2207
	aur_pkgs=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.cli -}}{{- get $managers "aur" | printf "%s " -}}{{- end }}'))

	if [ "${#aur_pkgs[@]}" -gt 0 ]; then
		"$aur_helper" -Sy --noconfirm unarchiver "${aur_pkgs[@]}"
	else
		"$aur_helper" -Sy --noconfirm unarchiver
	fi
}

install-aur-dev-tools() {
	local aur_helper="${1:-yay}"
	# shellcheck disable=SC2016
	# shellcheck disable=SC2016,SC2207
	aur_dev_pkgs=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.dev -}}{{- get $managers "aur" | printf "%s " -}}{{- end }}'))

	if [ "${#aur_dev_pkgs[@]}" -gt 0 ]; then
		"$aur_helper" -Sy --noconfirm "${aur_dev_pkgs[@]}"
	else
		"$aur_helper" -Sy --noconfirm
	fi
}

install-aur-desktop-tools() {
	local aur_helper="${1:-yay}"
	# shellcheck disable=SC2016
	# shellcheck disable=SC2016,SC2207
	aur_desktop_pkgs=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.desktop -}}{{- get $managers "aur" | printf "%s " -}}{{- end }}'))

	if [ "${#aur_desktop_pkgs[@]}" -gt 0 ]; then
		"$aur_helper" -Sy --noconfirm "${aur_desktop_pkgs[@]}"
	else
		"$aur_helper" -Sy --noconfirm
	fi
}

install-aur-hyprland-tools() {
	local aur_helper="${1:-yay}"
	"$aur_helper" -Sy --noconfirm \
		hyprland waybar dunst \
		brightnessctl hyprpolkitagent ulauncher
}

install-ubuntu-ppa() {
	if ! is-ubuntu; then
		echo "This function is only for Ubuntu." >&2
		return 1
	fi

	sudo apt-get update
	sudo apt-get install -qy software-properties-common

	# shellcheck disable=SC2016,SC2207
	ppas=($(chezmoi execute-template '{{- if hasKey .dependencies "apt" }}{{ .dependencies.apt.ppa | join " " }}{{ end -}}'))
	for ppa in "${ppas[@]}"; do
		sudo add-apt-repository -y "$ppa"
	done
	sudo apt-get update
}

install-ubuntu-hyprland() {
	sudo apt-get update
	# shellcheck disable=SC2016
	# shellcheck disable=SC2016,SC2207
	hypr_pkgs=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.hyprland -}}{{- get $managers "apt" | printf "%s " -}}{{- end }}'))

	if [ "${#hypr_pkgs[@]}" -gt 0 ]; then
		sudo apt-get install -qy pavucontrol nemo "${hypr_pkgs[@]}"
	else
		sudo apt-get install -qy pavucontrol nemo
	fi
}

install-base-develop() {
	if type "pacman" >/dev/null 2>&1; then
		sudo pacman -S base-devel
	elif type "apt" >/dev/null 2>&1; then
		echo "Debian Mode"
		sudo apt install build-essential git python3-pip python3-venv
	elif type "dnf" >/dev/null 2>&1; then
		echo "RHEL Mode"
		sudo dnf -q -y groupinstall "Development Tools"
	elif type "zypper" >/dev/null 2>&1; then
		zypper install -t pattern devel_basis
	else
		echo "Unknown OS or Distribution"
	fi
}

install-debian-tools() {
	sudo apt-get update
	# shellcheck disable=SC2016,SC2207
	packages=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.cli -}}{{- get $managers "apt" | printf "%s " -}}{{- end }}'))

	if [ "${#packages[@]}" -gt 0 ]; then
		sudo apt-get install -qy "${packages[@]}"
	fi
}

install-debian-dev-tools() {
	sudo apt-get update
	# shellcheck disable=SC2016,SC2207
	deb_dev_pkgs=($(chezmoi execute-template '{{ range $name, $managers := .dependencies.dev -}}{{- get $managers "apt" | printf "%s " -}}{{- end }}'))

	if [ "${#deb_dev_pkgs[@]}" -gt 0 ]; then
		sudo apt-get install -qy build-essential libssl-dev libreadline-dev "${deb_dev_pkgs[@]}"
	else
		sudo apt-get install -qy build-essential libssl-dev libreadline-dev
	fi
}

install-ubuntu-desktop() {
	if ! is-ubuntu; then
		echo "This function is only for Ubuntu." >&2
		return 1
	fi

	sudo apt-get update
	sudo apt-get install -qy ca-certificates curl gpg

	echo "VSCode"
	curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | sudo gpg --yes --dearmor -o /etc/apt/trusted.gpg.d/microsoft.gpg
	echo \
		"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/trusted.gpg.d/microsoft.gpg] \
		https://packages.microsoft.com/repos/vscode stable main" |
		sudo tee /etc/apt/sources.list.d/vscode.list >/dev/null

	sudo apt-get update
	sudo apt-get install -qy code flatpak ghostty
}

install-nix() {
	if ! command -v nix &>/dev/null; then
		curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install

		# shellcheck source=/dev/null
		source "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh"
	else
		echo "Nix is already installed."
	fi
}

install-nix-tools() {
	nix profile add "$XDG_DATA_HOME/nix/cli/.#cli"
}

install-nix-dev-tools() {
	nix profile add "$XDG_DATA_HOME/nix/dev/.#dev"
}

install-nix-hyprland-tools() {
	nix profile add "$XDG_DATA_HOME/nix/hyprland/.#hyprland"
}

install-arch-desktop-dependency() {
	yay -Sy fcitx5-im fcitx5-configtool fcitx5-mozc visual-studio-code-bin
}

install-flatpak-apps() {
	flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
}
