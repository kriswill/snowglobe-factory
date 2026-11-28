#!/bin/sh

set -eu

_y_or_n() {
	while true; do
		printf "%s [y/n]: " "$@"
		read -r yn
		case $yn in
		[Yy]) return 0 ;;
		[Nn]) return 1 ;;
		*) printf "Not a valid response\n" ;;
		esac
	done
}

_int_handler() {
	printf "Interrupted\n"
	stty "${DEFAULT_TTY_SETTINGS}"
	exit 1
}

_confirm() {
	printf "%s" "$1"
	stty -echo -icanon min 1 time 0
	dd bs=1 count=1 >/dev/null 2>&1
	stty "${DEFAULT_TTY_SETTINGS}"
	printf "\n"
}

DEFAULT_TTY_SETTINGS="$(stty -g)"
trap _int_handler INT

while [ "$#" -gt 0 ]; do
	case "${1-}" in
	"--flake")
		shift
		FLAKE_DIR="$1"
		;;
	"--elevation-program")
		shift
		ELEVATION_PROGRAM="$1"
		;;
	"--rebuild-method")
		shift
		REBUILD_METHOD="$1"
		;;
	esac
	shift
done

REBUILD_METHOD="${REBUILD_METHOD:-"boot"}"
if [ "${REBUILD_METHOD-}" != "switch" ] && [ "${REBUILD_METHOD-}" != "test" ] && [ "${REBUILD_METHOD-}" != "boot" ]; then
	printf "\nError: rebuild method must be one of test, switch, or boot.\n"
	exit 1
fi
ELEVATION_PROGRAM="${ELEVATION_PROGRAM:-"run0"}" export ELEVATION_PROGRAM
command -v "$ELEVATION_PROGRAM" >/dev/null 2>&1

XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-"/run/user/$(id -u)"}"
RUNTIME_DIR="${XDG_RUNTIME_DIR}/snowglobe-updater"
mkdir -p "$RUNTIME_DIR"

FLAKE_DIR="${FLAKE_DIR:-"/etc/nixos"}"

cd "$FLAKE_DIR"
cp -f "$(readlink -f flake.lock)" "$RUNTIME_DIR/flake.lock.bak"

FLAKE_OWNER="$(stat -c '%U' -L .)"
if [ "$(whoami)" = "$FLAKE_OWNER" ]; then
	nix flake update snowglobe-factory
else
	$ELEVATION_PROGRAM nix flake update --flake "$FLAKE_DIR" snowglobe-factory
fi

_update_nixos() {
	if command -v "snowglobe-rebuild" >/dev/null 2>&1; then
		snowglobe-rebuild "$REBUILD_METHOD"
	else
		$ELEVATION_PROGRAM nixos-rebuild "$REBUILD_METHOD"
	fi
	if [ "${REBUILD_METHOD}" = "boot" ]; then
		printf "\nSystem will be updated when rebooted.\n"
	fi
	if [ "${REBUILD_METHOD}" = "boot" ]; then
		[ ! -f "$RUNTIME_DIR/reboot_cookie" ] && touch "$RUNTIME_DIR/reboot_cookie"
	else
		[ -f "$RUNTIME_DIR/reboot_cookie" ] && rm "$RUNTIME_DIR/reboot_cookie"
	fi
	exit 0
}

printf "\nChecking for updates, this may take some time.\n\n"

if ! cmp >/dev/null flake.lock "$RUNTIME_DIR/flake.lock.bak"; then
	_y_or_n "Snowglobe Factory updates availiable. Update now?" && _update_nixos
	exit 1
else
	nixos_version_flake="$(nix eval .\#nixosConfigurations."$(cat /etc/hostname)".config.system.build.toplevel.nixosLabel | tr -d '"')"
	nixos_version_host="$(nixos-version | cut -d' ' -f1)"
	if [ "$nixos_version_flake" != "$nixos_version_host" ]; then
		printf "flake: %s host: %s" "$nixos_version_flake" "$nixos_version_host"
		_y_or_n "A System update is available. Update now?" && _update_nixos
	else
		if [ -f "$RUNTIME_DIR/reboot_cookie" ]; then
			_y_or_n "System update is pending reboot, reboot now?" && systemctl reboot
		else
			printf "\nYou are up to date.\n"
			_confirm "Press any key to close..."
		fi
	fi
fi
