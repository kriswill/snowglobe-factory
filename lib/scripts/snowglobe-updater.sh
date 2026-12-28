#!/bin/sh

set -eu

SCRIPT_NAME="snowglobe-updater"

_msg() { printf "%s\n" "$1"; }

_errormsg() {
	_msg "Error: $1"
	exit 1
}

_warnmsg() {
	_msg "Warning: $1" || return 1
}

_is_on_path() { command -v "$1" >/dev/null 2>&1; }
_desktop_active() { [ "${XDG_SESSION_TYPE-}" ] || [ "${DISPLAY-}" ] || [ "${WAYLAND_DISPLAY-}" ]; }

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

_notify() {
	STATUS="$1"
	MSG="$2"

	if [ ! "${DONT_NOTIFY-}" ]; then
		_desktop_active || DONT_NOTIFY=1
		if [ ! "${DONT_NOTIFY-}" ] && ! _is_on_path "notify-send"; then
			_warnmsg "notify-send not on PATH. Desktop notifications will not be sent."
			DONT_NOTIFY=1
		fi

		if [ ! "${DONT_NOTIFY-}" ]; then
			if ! notify-send -a "$SCRIPT_NAME" "$STATUS" "$MSG"; then
				_warnmsg "Failed to send desktop notification with content: $MSG. Disabling notifications."
				DONT_NOTIFY=1
			fi
		fi
	fi

	case $STATUS in
	"Error") _errormsg "$MSG" ;;
	"Warning") _warnmsg "$MSG" || exit 1 ;;
	"Success") _msg "Success: $MSG" || exit 1 ;;
	*) _msg "$MSG" || exit 1 ;;
	esac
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

_notify "Notice" "Checking for snowglobe-factory updates. This can take some time."
if [ "$(whoami)" = "$FLAKE_OWNER" ]; then
	nix flake update snowglobe-factory
else
	$ELEVATION_PROGRAM nix flake update --flake "$FLAKE_DIR" snowglobe-factory
fi

_update_nixos() {
	if command -v "snowglobe-rebuild" >/dev/null 2>&1; then
		snowglobe-rebuild "$REBUILD_METHOD"
	else
		_notify "Notice" "Snowglobe-updater is awaiting input."
		$ELEVATION_PROGRAM nixos-rebuild "$REBUILD_METHOD"
	fi
	if [ "${REBUILD_METHOD}" = "boot" ]; then
		_notify "Success" "System will be updated when rebooted."
	fi
	if [ "${REBUILD_METHOD}" = "boot" ]; then
		[ ! -f "$RUNTIME_DIR/reboot_cookie" ] && touch "$RUNTIME_DIR/reboot_cookie"
		_notify "Success" "Your system will be updated when rebooted. Visit the updater console if you wish to reboot now."
		y_or_n "Reboot now" && systemctl reboot
		exit 0
	else
		[ -f "$RUNTIME_DIR/reboot_cookie" ] && rm "$RUNTIME_DIR/reboot_cookie"
		case "${REBUILD_METHOD-}" in
		"test") _notify "Success" "Your system is now running a new version until you reboot." ;;
		"switch") _notify "Success" "Your system is now running the new version." ;;
		*) exit 1 ;;
		esac
		exit 0
	fi
}

if ! cmp >/dev/null flake.lock "$RUNTIME_DIR/flake.lock.bak"; then
	_y_or_n "Snowglobe Factory updates availiable. Update now?" && _update_nixos
	exit 1
else
	if [ -f "$RUNTIME_DIR/reboot_cookie" ]; then
		_y_or_n "System update is pending reboot, reboot now?" && systemctl reboot
		exit 0
	fi
	nixos_version_flake="$(nix eval .\#nixosConfigurations."$(cat /etc/hostname)".config.system.build.toplevel.nixosLabel | tr -d '"')"
	nixos_version_host="$(nixos-version | cut -d' ' -f1)"
	if [ "$nixos_version_flake" != "$nixos_version_host" ]; then
		printf "flake: %s host: %s" "$nixos_version_flake" "$nixos_version_host"
		_y_or_n "A System update is available. Update now?" && _update_nixos
	else
		printf "\nYou are up to date.\n"
		_confirm "Press any key to close..."
	fi
fi
