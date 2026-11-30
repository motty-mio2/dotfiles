#!/usr/bin/env bash
set -euo pipefail

# check-nix-dryrun.sh:
# Extract Nix packages from .chezmoidata/dependencies.toml using chezmoi template,
# and check whether binary caches exist via `nix build --dry-run`.

FLAKE_INPUTS=""
VERBOSE=false
QUIET=false
SPECIFIED_PKGS=()

usage() {
	cat <<EOF
Usage: $(basename "$0") [OPTIONS] [PACKAGE...]

Check whether Nix packages have binary caches available using nix build --dry-run.

Options:
  -f, --flake-inputs <path>  Use inputs from flake (passes --inputs-from <path> to nix)
  -v, --verbose              Print detailed derivation outputs
  -q, --quiet                Suppress progress output
  -h, --help                 Show this help message

If PACKAGE arguments are specified, only those packages are checked.
Otherwise, all packages defined with a 'nix' manager in chezmoi dependencies are checked.
EOF
	exit 0
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-f | --flake-inputs)
		FLAKE_INPUTS="$2"
		shift 2
		;;
	-v | --verbose)
		VERBOSE=true
		shift
		;;
	-q | --quiet)
		QUIET=true
		shift
		;;
	-h | --help)
		usage
		;;
	-*)
		echo "Unknown option: $1" >&2
		exit 1
		;;
	*)
		SPECIFIED_PKGS+=("$1")
		shift
		;;
	esac
done

# Check prerequisites
if ! command -v nix >/dev/null 2>&1; then
	echo "Error: nix is not installed or not in PATH." >&2
	exit 1
fi

if [[ ${#SPECIFIED_PKGS[@]} -eq 0 ]] && ! command -v chezmoi >/dev/null 2>&1; then
	echo "Error: chezmoi is required to extract package list from templates." >&2
	exit 1
fi

# Determine packages to check
PKGS=()
if [[ ${#SPECIFIED_PKGS[@]} -gt 0 ]]; then
	PKGS=("${SPECIFIED_PKGS[@]}")
else
	# shellcheck disable=SC2016
	TEMPLATE='{{ range $section, $deps := .dependencies -}}{{- if kindIs "map" $deps -}}{{- range $name, $m := $deps -}}{{- if kindIs "map" $m -}}{{- if hasKey $m "nix" -}}{{- get $m "nix" | printf "%s\n" -}}{{- end -}}{{- end -}}{{- end -}}{{- end -}}{{- end }}'
	while IFS= read -r line; do
		[[ -n "$line" ]] && PKGS+=("$line")
	done < <(chezmoi execute-template "$TEMPLATE" | sort -u)
fi

TOTAL=${#PKGS[@]}
if [[ $TOTAL -eq 0 ]]; then
	echo "No packages found to check."
	exit 0
fi

if [[ "$QUIET" = false ]]; then
	echo "Checking $TOTAL Nix package(s) via dry-run..."
fi

NEEDS_BUILD_PKGS=()
declare -A DRVS_BY_PKG
ERROR_PKGS=()
declare -A ERROR_MSG_BY_PKG
CACHED_COUNT=0

NIX_EXTRA_ARGS=()
if [[ -n "$FLAKE_INPUTS" ]]; then
	NIX_EXTRA_ARGS+=(--inputs-from "$FLAKE_INPUTS")
fi

INDEX=0
for pkg in "${PKGS[@]}"; do
	INDEX=$((INDEX + 1))
	if [[ "$QUIET" = false ]]; then
		printf "[%d/%d] Checking %s...\n" "$INDEX" "$TOTAL" "$pkg"
	fi

	output=""
	status=0
	output=$(nix build --dry-run "${NIX_EXTRA_ARGS[@]}" "nixpkgs#${pkg}" 2>&1) || status=$?

	if [[ $status -ne 0 ]]; then
		ERROR_PKGS+=("$pkg")
		ERROR_MSG_BY_PKG["$pkg"]="$output"
	elif [[ "$output" == *"will be built:"* ]]; then
		NEEDS_BUILD_PKGS+=("$pkg")
		DRVS_BY_PKG["$pkg"]="$output"
	else
		CACHED_COUNT=$((CACHED_COUNT + 1))
	fi
done

echo ""
echo "=== Nix Dry-Run Summary ==="
echo "Total checked : $TOTAL"
echo "Cached (OK)   : $CACHED_COUNT"
echo "Needs build   : ${#NEEDS_BUILD_PKGS[@]}"
echo "Errors        : ${#ERROR_PKGS[@]}"

EXIT_CODE=0

if [[ ${#NEEDS_BUILD_PKGS[@]} -gt 0 ]]; then
	EXIT_CODE=1
	echo ""
	echo ":: The following packages have no binary cache and require local build:"
	for pkg in "${NEEDS_BUILD_PKGS[@]}"; do
		echo "  - $pkg"
		if [[ "$VERBOSE" = true ]]; then
			# shellcheck disable=SC2001
			echo "${DRVS_BY_PKG[$pkg]}" | sed 's/^/      /'
		fi
	done
fi

if [[ ${#ERROR_PKGS[@]} -gt 0 ]]; then
	EXIT_CODE=1
	echo ""
	echo ":: The following packages failed evaluation or dry-run:"
	for pkg in "${ERROR_PKGS[@]}"; do
		echo "  - $pkg"
		if [[ "$VERBOSE" = true ]]; then
			# shellcheck disable=SC2001
			echo "${ERROR_MSG_BY_PKG[$pkg]}" | sed 's/^/      /'
		fi
	done
fi

exit "$EXIT_CODE"
