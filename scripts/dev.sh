#!/usr/bin/env bash
# Editing session: helix here (left, focused), typst watch in its own terminal
# window (moved to Hyprland workspace 5 when running under Hyprland), sioyek
# alongside fitted to page width.
#
#   make dev
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

for tool in typst hx sioyek; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing '$tool'. Run inside 'nix develop' (sioyek may need to be installed)." >&2
    exit 1
  fi
done

# Detect Hyprland and capture this terminal's window address before anything
# else spawns. Any failure disables Hyprland window management cleanly.
HYPR_ACTIVE=0
HX_ADDR=""
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] &&
  command -v hyprctl >/dev/null 2>&1 &&
  command -v python3 >/dev/null 2>&1; then
  if HYPR_ACTIVE_JSON="$(hyprctl -j activewindow 2>/dev/null)"; then
    HYPR_ACTIVE=1
    HX_ADDR="$(python3 -c '
import json, sys
try:
    d = json.loads(sys.argv[1], strict=False)
    print(d.get("address", "") if isinstance(d, dict) else "")
except Exception:
    pass
' "$HYPR_ACTIVE_JSON" 2>/dev/null)" || HX_ADDR=""
  fi
fi

hypr_client_addrs() {
  python3 -c '
import json, subprocess, sys
res = subprocess.run(["hyprctl", "-j", "clients"], capture_output=True, text=True)
if res.returncode != 0:
    sys.exit(1)
clients = json.loads(res.stdout, strict=False)
if not isinstance(clients, list):
    sys.exit(1)
for c in clients:
    if isinstance(c, dict) and c.get("address"):
        print(c["address"])
' 2>/dev/null
}

# Hyprland 0.55+ Lua configs expect hl.dsp.* expressions in `hyprctl dispatch`;
# older/legacy configs expect `<dispatcher> <args>`. Try Lua first, then legacy.
hypr_dispatch() {
  local lua_expr="$1"
  shift
  local out
  out="$(hyprctl dispatch "$lua_expr" 2>/dev/null || true)"
  if [[ "$out" == "ok" ]]; then
    return 0
  fi
  hyprctl dispatch "$@" >/dev/null 2>&1 || true
}

# The reader needs a PDF to open; build once on a fresh checkout before the
# watcher takes over. sioyek reloads the file on its own afterwards.
if [[ ! -f thesis.pdf ]]; then
  typst compile main.typ thesis.pdf
fi

READER_PID=""
WATCH_PID=""
FIT_PID=""
SIOYEK_SOCK=""

cleanup() {
  trap - EXIT INT TERM
  [[ -n "$FIT_PID" ]] && kill "$FIT_PID" 2>/dev/null || true
  # The watcher terminal owns the typst process; closing it stops the watch.
  [[ -n "$WATCH_PID" ]] && kill "$WATCH_PID" 2>/dev/null || true
  [[ -n "$READER_PID" ]] && kill "$READER_PID" 2>/dev/null || true
  wait 2>/dev/null || true
  [[ -n "$SIOYEK_SOCK" ]] && rm -f "$SIOYEK_SOCK" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Snapshot existing Hyprland window addresses so we can reliably identify the
# newly opened watcher terminal even if it forks or ignores --class.
HYPR_ADDRS_BEFORE=""
if ((HYPR_ACTIVE)); then
  HYPR_ADDRS_BEFORE="$(hypr_client_addrs)" || HYPR_ACTIVE=0
fi

move_watcher_to_workspace_5() {
  local watch_pid="$1"
  local term_name="$2"
  ((HYPR_ACTIVE)) || return 0
  python3 - "$watch_pid" "$term_name" "$HYPR_ADDRS_BEFORE" 2>/dev/null <<'PY' || true
import json
import subprocess
import sys
import time

watch_pid = int(sys.argv[1])
term_name = sys.argv[2].lower()
existing_addrs = {line.strip() for line in sys.argv[3].splitlines() if line.strip()}


def hypr_dispatch(lua_expr, *legacy_args):
    res = subprocess.run(
        ["hyprctl", "dispatch", lua_expr],
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode == 0 and res.stdout.strip().lower() == "ok":
        return True
    res2 = subprocess.run(
        ["hyprctl", "dispatch", *legacy_args],
        capture_output=True,
        text=True,
        check=False,
    )
    return res2.returncode == 0 and res2.stdout.strip().lower() == "ok"


def find_watcher(clients):
    mapped = [c for c in clients if isinstance(c, dict) and c.get("mapped", True)]

    for c in mapped:
        if c.get("pid") == watch_pid:
            return c

    new_clients = [c for c in mapped if c.get("address") and c.get("address") not in existing_addrs]

    for c in new_clients:
        cls = (c.get("class") or "").lower()
        init_cls = (c.get("initialClass") or "").lower()
        title = (c.get("title") or "").lower()
        if cls == "typst-watch" or init_cls == "typst-watch" or "typst" in title:
            return c

    if term_name:
        for c in new_clients:
            cls = (c.get("class") or "").lower()
            init_cls = (c.get("initialClass") or "").lower()
            if term_name in cls or term_name in init_cls:
                return c

    if new_clients:
        return new_clients[-1]

    return None


deadline = time.monotonic() + 5.0
target_addr = None
while time.monotonic() < deadline:
    res = subprocess.run(["hyprctl", "-j", "clients"], capture_output=True, text=True)
    if res.returncode != 0:
        sys.exit(0)
    try:
        clients = json.loads(res.stdout, strict=False)
        if not isinstance(clients, list):
            sys.exit(0)
    except Exception:
        sys.exit(0)

    target = None
    if target_addr:
        target = next((c for c in clients if isinstance(c, dict) and c.get("address") == target_addr), None)
    if target is None:
        target = find_watcher(clients)

    if target is not None:
        addr = target.get("address")
        if addr:
            target_addr = addr
            ws_id = (target.get("workspace") or {}).get("id")
            if ws_id == 5:
                sys.exit(0)
            addr_sel = addr if addr.startswith("0x") else f"0x{addr}"
            moved = hypr_dispatch(
                f'hl.dsp.window.move({{ workspace = 5, silent = true, window = "address:{addr_sel}" }})',
                "movetoworkspacesilent",
                f"5,address:{addr_sel}",
            )
            if not moved:
                tpid = target.get("pid")
                if tpid:
                    hypr_dispatch(
                        f'hl.dsp.window.move({{ workspace = 5, silent = true, window = "pid:{tpid}" }})',
                        "movetoworkspacesilent",
                        f"5,pid:{tpid}",
                    )

    time.sleep(0.05)
PY
}

# typst watch in a terminal window of its own, titled so it is easy to spot in
# the Hyprland window list. Window class "typst-watch" is set for a window rule.
TERM_BIN="${TERMINAL:-alacritty}"
TERM_NAME="$(basename "$TERM_BIN")"
WATCH_IS_TERM=0
if command -v "$TERM_BIN" >/dev/null 2>&1; then
  case "$TERM_NAME" in
  kitty)
    "$TERM_BIN" --title "typst watch" --class typst-watch typst watch main.typ thesis.pdf &
    ;;
  foot)
    "$TERM_BIN" -T "typst watch" -a typst-watch -e typst watch main.typ thesis.pdf &
    ;;
  wezterm)
    "$TERM_BIN" start --always-new-process --class typst-watch -- typst watch main.typ thesis.pdf &
    ;;
  *)
    "$TERM_BIN" --title "typst watch" --class typst-watch -e typst watch main.typ thesis.pdf &
    ;;
  esac
  WATCH_PID=$!
  WATCH_IS_TERM=1
else
  # No terminal emulator: keep the watcher out of the way in a log file.
  LOG="$ROOT/.sync/typst-watch.log"
  mkdir -p "$ROOT/.sync"
  echo "No terminal emulator (\$TERMINAL=$TERM_BIN); logging to $LOG" >&2
  typst watch main.typ thesis.pdf >"$LOG" 2>&1 &
  WATCH_PID=$!
fi

if ((WATCH_IS_TERM)); then
  move_watcher_to_workspace_5 "$WATCH_PID" "$TERM_NAME"
fi

# Snapshot Hyprland windows right before sioyek starts and focus the hx
# terminal so sioyek tiles alongside it.
HYPR_ADDRS_PRE_SIOYEK=""
if ((HYPR_ACTIVE)); then
  if [[ -n "$HX_ADDR" ]]; then
    hypr_dispatch "hl.dsp.focus({ window = \"address:$HX_ADDR\" })" focuswindow "address:$HX_ADDR"
  fi
  HYPR_ADDRS_PRE_SIOYEK="$(hypr_client_addrs)" || HYPR_ACTIVE=0
fi

# Give this session's sioyek its own IPC instance so we can re-apply
# fit_to_page_width (the '=' keybinding) after the WM finishes tiling it.
SIOYEK_INSTANCE="szakdolgozat-$$"
SIOYEK_SOCK="${TMPDIR:-/tmp}"
SIOYEK_SOCK="${SIOYEK_SOCK%/}/$SIOYEK_INSTANCE"

sioyek --instance-name "$SIOYEK_INSTANCE" --execute-command fit_to_page_width thesis.pdf >/dev/null 2>&1 &
READER_PID=$!

setup_sioyek_window() {
  # Under Hyprland, wait for sioyek to map, put the hx terminal on the left if
  # needed, and return focus to the hx terminal before re-fitting sioyek.
  if ((HYPR_ACTIVE)); then
    python3 - "$READER_PID" "$HX_ADDR" "$HYPR_ADDRS_PRE_SIOYEK" 2>/dev/null <<'PY' || true
import json
import subprocess
import sys
import time

reader_pid = int(sys.argv[1])
hx_addr = sys.argv[2]
existing_addrs = {line.strip() for line in sys.argv[3].splitlines() if line.strip()}


def hypr_dispatch(lua_expr, *legacy_args):
    res = subprocess.run(
        ["hyprctl", "dispatch", lua_expr],
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode == 0 and res.stdout.strip().lower() == "ok":
        return True
    res2 = subprocess.run(
        ["hyprctl", "dispatch", *legacy_args],
        capture_output=True,
        text=True,
        check=False,
    )
    return res2.returncode == 0 and res2.stdout.strip().lower() == "ok"


deadline = time.monotonic() + 3.0
while time.monotonic() < deadline:
    res = subprocess.run(["hyprctl", "-j", "clients"], capture_output=True, text=True)
    if res.returncode != 0:
        sys.exit(0)
    try:
        clients = json.loads(res.stdout, strict=False)
        if not isinstance(clients, list):
            sys.exit(0)
    except Exception:
        sys.exit(0)

    mapped = [c for c in clients if isinstance(c, dict) and c.get("mapped", True)]

    sioyek_win = None
    for c in mapped:
        if c.get("pid") == reader_pid:
            sioyek_win = c
            break

    if sioyek_win is None:
        for c in mapped:
            addr = c.get("address")
            cls = (c.get("class") or "").lower()
            init_cls = (c.get("initialClass") or "").lower()
            if addr and addr not in existing_addrs and ("sioyek" in cls or "sioyek" in init_cls):
                sioyek_win = c
                break

    if sioyek_win is not None:
        if hx_addr:
            hx_win = next(
                (c for c in clients if isinstance(c, dict) and c.get("address") == hx_addr),
                None,
            )
            if hx_win is not None:
                hx_sel = hx_addr if hx_addr.startswith("0x") else f"0x{hx_addr}"
                hypr_dispatch(
                    f'hl.dsp.focus({{ window = "address:{hx_sel}" }})',
                    "focuswindow",
                    f"address:{hx_sel}",
                )
                hx_ws = (hx_win.get("workspace") or {}).get("id")
                sioyek_ws = (sioyek_win.get("workspace") or {}).get("id")
                hx_at = hx_win.get("at")
                sioyek_at = sioyek_win.get("at")
                if (
                    hx_ws is not None
                    and hx_ws == sioyek_ws
                    and not hx_win.get("floating")
                    and not sioyek_win.get("floating")
                    and isinstance(hx_at, list)
                    and isinstance(sioyek_at, list)
                    and len(hx_at) >= 1
                    and len(sioyek_at) >= 1
                    and hx_at[0] > sioyek_at[0]
                ):
                    hypr_dispatch(
                        'hl.dsp.window.swap({ direction = "left" })',
                        "swapwindow",
                        "l",
                    )
                    hypr_dispatch(
                        f'hl.dsp.focus({{ window = "address:{hx_sel}" }})',
                        "focuswindow",
                        f"address:{hx_sel}",
                    )
        sys.exit(0)

    time.sleep(0.05)
PY
  fi

  # Wait for the IPC socket so --execute-command never spawns a second window.
  local i
  for ((i = 0; i < 100; i++)); do
    kill -0 "$READER_PID" 2>/dev/null || return 0
    [[ -S "$SIOYEK_SOCK" ]] && break
    sleep 0.05
  done
  [[ -S "$SIOYEK_SOCK" ]] || return 0

  sleep 0.3
  kill -0 "$READER_PID" 2>/dev/null || return 0
  [[ -S "$SIOYEK_SOCK" ]] || return 0
  sioyek --instance-name "$SIOYEK_INSTANCE" --nofocus --execute-command fit_to_page_width >/dev/null 2>&1 || true
}
setup_sioyek_window &
FIT_PID=$!

hx thesis.typ
