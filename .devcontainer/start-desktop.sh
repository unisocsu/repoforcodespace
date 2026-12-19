#!/usr/bin/env bash
set -Eeuo pipefail

DISPLAY_NUM=":1"
VNC_PORT="5901"
WEB_PORT="6080"
LOG_DIR="${HOME}/.cache/codespace-desktop"
mkdir -p "$LOG_DIR"
STARTUP_LOG="$LOG_DIR/startup.log"
exec >>"$STARTUP_LOG" 2>&1

echo "===== Desktop startup: $(date -Is) ====="

# Ensure Chrome Remote Desktop launches the intended Hebrew XFCE session.
cat > "${HOME}/.chrome-remote-desktop-session" <<'EOF'
#!/bin/sh
export LANG=he_IL.UTF-8
export LANGUAGE=he_IL:en
exec /etc/X11/Xsession /usr/bin/xfce4-session
EOF
chmod +x "${HOME}/.chrome-remote-desktop-session"

# Start D-Bus first. Codespaces does not run systemd, so use the init scripts.
if command -v service >/dev/null 2>&1; then
  sudo service dbus start || true

  # Wait briefly for the system bus socket before starting the CRD host.
  for _ in $(seq 1 15); do
    if [ -S /run/dbus/system_bus_socket ]; then
      break
    fi
    sleep 1
  done

  if [ -x /etc/init.d/chrome-remote-desktop ]; then
    if pgrep -af '/opt/google/chrome-remote-desktop/(user-session|chrome-remote-desktop-host)' >/dev/null 2>&1; then
      echo "Chrome Remote Desktop host already has processes; not starting a duplicate."
    else
      sudo service chrome-remote-desktop start || {
        echo "Initial Chrome Remote Desktop start failed; trying restart."
        sudo service chrome-remote-desktop restart || true
      }
    fi
  else
    echo "Chrome Remote Desktop init script not found."
  fi
fi

# Keep the optional noVNC desktop available as before.
if ! pgrep -f "Xvfb ${DISPLAY_NUM}" >/dev/null 2>&1; then
  nohup Xvfb "$DISPLAY_NUM" -screen 0 1440x900x24 -ac +extension GLX +render -noreset \
    >"$LOG_DIR/xvfb.log" 2>&1 &
fi

for _ in $(seq 1 30); do
  if xdpyinfo -display "$DISPLAY_NUM" >/dev/null 2>&1; then break; fi
  sleep 1
done

if ! pgrep -f "xfce4-session" >/dev/null 2>&1; then
  DISPLAY="$DISPLAY_NUM" nohup dbus-launch --exit-with-session startxfce4 \
    >"$LOG_DIR/xfce.log" 2>&1 &
fi

if ! pgrep -f "x11vnc.*$VNC_PORT" >/dev/null 2>&1; then
  nohup x11vnc -display "$DISPLAY_NUM" -localhost -forever -shared -rfbport "$VNC_PORT" \
    >"$LOG_DIR/x11vnc.log" 2>&1 &
fi

if ! pgrep -f "websockify.*$WEB_PORT" >/dev/null 2>&1; then
  nohup websockify --web=/usr/share/novnc "0.0.0.0:$WEB_PORT" "localhost:$VNC_PORT" \
    >"$LOG_DIR/websockify.log" 2>&1 &
fi

echo "Desktop startup commands completed: $(date -Is)"
echo "Chrome Remote Desktop processes:"
pgrep -af 'chrome-remote-desktop|Xorg|xfce4-session' || true
echo "Open forwarded port $WEB_PORT for noVNC if needed."
