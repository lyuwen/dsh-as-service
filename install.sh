#!/usr/bin/env bash
#
# Install dsh-web as a systemd user service.
#
# Resolves the real `dsh` binary path, renders dsh-web.service with it,
# installs it under ~/.config/systemd/user/, and enables + starts it.
#
# Usage:
#   ./install.sh            install, enable and start the service
#   ./install.sh --uninstall   stop, disable and remove the service
#
set -euo pipefail

SERVICE_NAME="dsh-web.service"
TEMPLATE="$(dirname "$(readlink -f "$0")")/dsh-web.service"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
UNIT_FILE="$UNIT_DIR/$SERVICE_NAME"

if [[ "${1:-}" == "--uninstall" ]]; then
	systemctl --user stop "$SERVICE_NAME" 2>/dev/null || true
	systemctl --user disable "$SERVICE_NAME" 2>/dev/null || true
	systemctl --user daemon-reload
	rm -f "$UNIT_FILE"
	echo "Removed $UNIT_FILE"
	exit 0
fi

# 1. Find the dsh binary.
DSH_BIN="$(command -v dsh || true)"
if [[ -z "$DSH_BIN" ]]; then
	# command -v can miss dsh in non-login shells (npm's global bin is often
	# not on PATH there). Fall back to common install locations.
	for candidate in \
		"${HOME}/.npm-global/bin/dsh" \
		"$(npm prefix -g 2>/dev/null)/bin/dsh" \
		"${HOME}/.local/bin/dsh" \
		"${HOME}/.local/share/pnpm/dsh" \
		"/usr/local/bin/dsh"; do
		if [[ -x "$candidate" ]]; then
			DSH_BIN="$candidate"
			echo "note: 'dsh' not on PATH; using $DSH_BIN" >&2
			break
		fi
	done
fi
if [[ -z "$DSH_BIN" ]]; then
	echo "error: 'dsh' not found. Install it first, e.g.:" >&2
	echo "  npm install -g @deepseek-ai/dsh" >&2
	exit 1
fi
echo "Using dsh at: $DSH_BIN"

# 2. Render the unit file with the real ExecStart path.
mkdir -p "$UNIT_DIR"
sed "s|^ExecStart=.*|ExecStart=$DSH_BIN web|" "$TEMPLATE" > "$UNIT_FILE"
echo "Wrote $UNIT_FILE"

# 3. Reload, enable and start.
systemctl --user daemon-reload
systemctl --user enable --now "$SERVICE_NAME"
systemctl --user --no-pager --lines=20 status "$SERVICE_NAME"

echo
echo "Done. Useful commands:"
echo "  systemctl --user status dsh-web"
echo "  systemctl --user restart dsh-web"
echo "  journalctl --user -u dsh-web -f"
echo
echo "Tip: to keep the service running after logout, run:"
echo "  loginctl enable-linger $USER"
