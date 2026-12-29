#!/bin/bash
set -u

export HOME=/home/container
export USER=container
export XDG_CONFIG_HOME=/home/container/.config
export XDG_CACHE_HOME=/home/container/.cache
export TZ="${TZ:-Europe/Berlin}"
export DISPLAY=:99

RESOLUTION="${RESOLUTION:-1280x720}"
PUBLIC_PORT="${PORT:-${SERVER_PORT:-6080}}"
VNC_PORT=5901
AUTO_START_APP="${AUTO_START_APP:-1}"
PUBLIC_HOST="${PUBLIC_HOST:-vps.local}"
NOVNC_SSL_ONLY="${NOVNC_SSL_ONLY:-1}"
AUTO_START_MAP_WATCHER="${AUTO_START_MAP_WATCHER:-1}"
MAP_WATCHER_SCRIPT="$HOME/map-watcher.js"
MAP_WATCHER_STOP_FLAG="$HOME/map-watcher.stop"
MAP_WATCHER_LOG="$HOME/map-watcher.log"

PORTABLE_DIR="$HOME/ThaiAsiaApp-Portable"
APP_DIR="$PORTABLE_DIR/ThaiAsiaApp-linux-x64"
APP_BIN="$APP_DIR/ThaiAsiaApp"
OLD_SANDBOX_ROOT="$HOME/rootfs/root"
OLD_PORTABLE_DIR="$OLD_SANDBOX_ROOT/ThaiAsiaApp-Portable"
OLD_CONFIG_DIR="$OLD_SANDBOX_ROOT/.config/ThaiAsiaAllinOne"
CONFIG_DIR="$XDG_CONFIG_HOME/ThaiAsiaAllinOne"
ZIP_PATH="$HOME/thaiasia-vps.zip"

STOP_FLAG="$PORTABLE_DIR/app.stop"
WD_STOP_FLAG="$APP_DIR/watchdog-state/watchdog.stop"
UPDATE_LOCK="$APP_DIR/watchdog-state/update.lock"
HEARTBEAT_FILE="$CONFIG_DIR/app.heartbeat"
LOG_FILE="$PORTABLE_DIR/app-run.log"

VNC_DIR="$HOME/.vnc"
VNC_PASS_FILE="$VNC_DIR/passwd"
VNC_PASS_TXT="$HOME/vnc-password.txt"
NOVNC_CERT="$VNC_DIR/novnc.pem"
XAUTH_FILE="$VNC_DIR/Xauthority"
export XAUTHORITY="$XAUTH_FILE"

XVNC_PID=""
OPENBOX_PID=""
PCMANFM_PID=""
WEBSOCKIFY_PID=""
DBUS_PID=""
MAP_WATCHER_PID=""
MAP_WATCHER_NEXT_START_AT=0
SHUTTING_DOWN=0

mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$VNC_DIR"
chmod 700 "$VNC_DIR"

echo "================================================================"
echo "[ThaiAsia Docker] Bat dau khoi dong (TZ=$TZ, RES=$RESOLUTION, PORT=$PUBLIC_PORT)"
echo "================================================================"

# 1. Ke thua du lieu mot lan tu Sandbox PRoot cu (giu nguyen ban goc de co duong lui)
if [ ! -x "$APP_BIN" ]; then
  if [ -x "$OLD_PORTABLE_DIR/ThaiAsiaApp-linux-x64/ThaiAsiaApp" ]; then
    echo "[ThaiAsia Docker] Tim thay ban ThaiAsiaApp-Portable cu trong rootfs, dang sao chep..."
    mkdir -p "$PORTABLE_DIR"
    cp -a "$OLD_PORTABLE_DIR/." "$PORTABLE_DIR/"
    chmod +x "$APP_BIN" 2>/dev/null || true
    echo "[ThaiAsia Docker] Da sao chep xong ThaiAsiaApp-Portable."
  elif [ -f "$ZIP_PATH" ]; then
    echo "[ThaiAsia Docker] Tim thay thaiasia-vps.zip, dang giai nen va dong goi Electron 45..."
    mkdir -p "$HOME/thaiasia-app" "$PORTABLE_DIR"
    unzip -o "$ZIP_PATH" -d "$HOME/thaiasia-app" >/dev/null
    (
      cd "$HOME/thaiasia-app" || exit 1
      npm install
      npx electron-packager . ThaiAsiaApp --platform=linux --arch=x64 --out="$PORTABLE_DIR" --overwrite --ignore="^/(cloud-run\.log|dist|dist-linux)"
    ) || echo "[ThaiAsia Docker] CANH BAO: Dong goi tu zip that bai, vui long kiem tra log."
  else
    echo "[ThaiAsia Docker] CHUA CO ThaiAsiaApp tai $APP_BIN"
    echo "[ThaiAsia Docker] Hay dat thaiasia-vps.zip vao /home/container roi khoi dong lai, hoac kiem tra thu muc cu."
  fi
fi

if [ ! -d "$CONFIG_DIR" ] && [ -d "$OLD_CONFIG_DIR" ]; then
  echo "[ThaiAsia Docker] Dang sao chep du lieu dang nhap cu (ThaiAsiaAllinOne)..."
  mkdir -p "$CONFIG_DIR"
  cp -a "$OLD_CONFIG_DIR/." "$CONFIG_DIR/"
  echo "[ThaiAsia Docker] Da sao chep xong du lieu dang nhap."
fi

# 2. Tao 2 script tien ich Mo-App.sh / Tat-App.sh ben trong /home/container
cat << 'EOF' > "$HOME/Mo-App.sh"
#!/bin/bash
PORTABLE_DIR="/home/container/ThaiAsiaApp-Portable"
APP_DIR="$PORTABLE_DIR/ThaiAsiaApp-linux-x64"
rm -f "$PORTABLE_DIR/app.stop" "$APP_DIR/watchdog-state/watchdog.stop"
echo "Da mo co chay lai ThaiAsiaApp. Vong lap giam sat se tu bat app trong vai giay."
EOF

cat << 'EOF' > "$HOME/Tat-App.sh"
#!/bin/bash
PORTABLE_DIR="/home/container/ThaiAsiaApp-Portable"
APP_DIR="$PORTABLE_DIR/ThaiAsiaApp-linux-x64"
mkdir -p "$APP_DIR/watchdog-state"
touch "$PORTABLE_DIR/app.stop" "$APP_DIR/watchdog-state/watchdog.stop"
pkill -TERM -f "$APP_DIR/ThaiAsiaApp" 2>/dev/null || true
for i in $(seq 1 10); do
  pgrep -f "$APP_DIR/ThaiAsiaApp" >/dev/null 2>&1 || break
  sleep 1
done
pkill -9 -f "$APP_DIR/ThaiAsiaApp" 2>/dev/null || true
echo "Da tat han ThaiAsiaApp (khong tu bat lai cho toi khi chay ~/Mo-App.sh)."
EOF

chmod 755 "$HOME/Mo-App.sh" "$HOME/Tat-App.sh"

setup_desktop() {
  mkdir -p "$HOME/Desktop" \
           "$XDG_CONFIG_HOME/libfm" \
           "$XDG_CONFIG_HOME/pcmanfm/default" \
           "$XDG_CONFIG_HOME/openbox"

  cat << 'EOF' > "$XDG_CONFIG_HOME/libfm/libfm.conf"
[config]
quick_exec=1
EOF

  cat << 'EOF' > "$XDG_CONFIG_HOME/pcmanfm/default/desktop-items-0.conf"
[*]
wallpaper_mode=color
desktop_bg=#1e293b
desktop_fg=#ffffff
desktop_shadow=#000000
desktop_font=Sans 10
show_wm_menu=1
show_documents=0
show_trash=0
show_mounts=0
EOF

  cat << 'EOF' > "$HOME/Desktop/Mo-ThaiAsia-App.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Mo ThaiAsia App
Comment=Bat ThaiAsia App
Exec=/home/container/Mo-App.sh
Icon=media-playback-start
Terminal=false
EOF

  cat << 'EOF' > "$HOME/Desktop/Tat-ThaiAsia-App.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Tat ThaiAsia App
Comment=Tat han ThaiAsia App
Exec=/home/container/Tat-App.sh
Icon=process-stop
Terminal=false
EOF

  chmod 755 "$HOME/Desktop/Mo-ThaiAsia-App.desktop" "$HOME/Desktop/Tat-ThaiAsia-App.desktop"

  if [ ! -f "$XDG_CONFIG_HOME/openbox/menu.xml" ]; then
    cat << 'EOF' > "$XDG_CONFIG_HOME/openbox/menu.xml"
<?xml version="1.0" encoding="UTF-8"?>
<openbox_menu xmlns="http://openbox.org/3.4/menu">
  <menu id="root-menu" label="ThaiAsia VPS">
    <item label="Mo ThaiAsia App">
      <action name="Execute"><execute>/home/container/Mo-App.sh</execute></action>
    </item>
    <item label="Tat ThaiAsia App">
      <action name="Execute"><execute>/home/container/Tat-App.sh</execute></action>
    </item>
    <separator />
    <item label="Terminal (xterm)">
      <action name="Execute"><execute>xterm</execute></action>
    </item>
  </menu>
</openbox_menu>
EOF
  fi
}

setup_desktop

# 3. Thiet lap mat khau VNC an toan (khong bao gio mo VNC khong mat khau)
apply_vnc_password() {
  local pw="$1"
  if [ "${#pw}" -lt 8 ]; then
    echo "LOI: Mat khau VNC phai co it nhat 8 ky tu!"
    return 1
  fi
  local passwd_cmd=""
  if command -v tigervncpasswd >/dev/null 2>&1; then
    passwd_cmd="tigervncpasswd"
  elif command -v vncpasswd >/dev/null 2>&1; then
    passwd_cmd="vncpasswd"
  else
    echo "LOI: Khong tim thay lenh tigervncpasswd hoac vncpasswd trong Docker Image!"
    return 1
  fi
  if ! printf '%s\n' "$pw" | "$passwd_cmd" -f > "$VNC_PASS_FILE" || [ ! -s "$VNC_PASS_FILE" ]; then
    rm -f "$VNC_PASS_FILE"
    echo "LOI: Khong tao duoc file mat khau VNC hop le!"
    return 1
  fi
  chmod 600 "$VNC_PASS_FILE"
  return 0
}

if [ -f "$VNC_PASS_TXT" ]; then
  RAW_PW="$(head -n 1 "$VNC_PASS_TXT" | tr -d '\r\n')"
  if apply_vnc_password "$RAW_PW"; then
    rm -f "$VNC_PASS_TXT"
    echo "[ThaiAsia Docker] Da cap nhat mat khau VNC tu vnc-password.txt va xoa file tam."
  else
    echo "[ThaiAsia Docker] Hay sua lai /home/container/vnc-password.txt (it nhat 8 ky tu) roi khoi dong lai."
    exit 1
  fi
elif [ -n "${VNC_PASSWORD:-}" ]; then
  if apply_vnc_password "$VNC_PASSWORD"; then
    echo "[ThaiAsia Docker] Da thiet lap mat khau VNC tu bien moi truong VNC_PASSWORD."
  else
    echo "[ThaiAsia Docker] Hay dat VNC_PASSWORD it nhat 8 ky tu roi khoi dong lai."
    exit 1
  fi
elif [ ! -s "$VNC_PASS_FILE" ]; then
  echo "================================================================"
  echo "THIEU MAT KHAU VNC! Khong mo man hinh ra internet khi chua co mat khau."
  echo "Cach lam:"
  echo "  1. Vao Dateisystem tren Altare."
  echo "  2. Tao file ten: vnc-password.txt"
  echo "  3. Ghi 1 dong mat khau tu chon (toi thieu 8 ky tu) roi bam Luu."
  echo "  4. Bam Restart may chu. He thong se tu ma hoa va xoa file tam."
  echo "================================================================"
  exit 1
fi

# 4. Tao chung chi HTTPS tu ky ben vung cho noVNC
if [ ! -s "$NOVNC_CERT" ]; then
  echo "[ThaiAsia Docker] Dang tao chung chi HTTPS tu ky cho noVNC..."
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -subj "/CN=${PUBLIC_HOST}" \
    -keyout "$NOVNC_CERT" -out "$NOVNC_CERT" >/dev/null 2>&1
  chmod 600 "$NOVNC_CERT"
fi

# 5. Khoi chay D-Bus session (neu co)
if command -v dbus-launch >/dev/null 2>&1 && [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  eval "$(dbus-launch --sh-syntax)" >/dev/null 2>&1 || true
  DBUS_PID="${DBUS_SESSION_BUS_PID:-}"
fi

start_xvnc() {
  rm -f /tmp/.X99-lock /tmp/.X11-unix/X99
  touch "$XAUTH_FILE"
  chmod 600 "$XAUTH_FILE"
  Xvnc "$DISPLAY" \
    -geometry "$RESOLUTION" \
    -depth 24 \
    -dpi 96 \
    -rfbport "$VNC_PORT" \
    -localhost \
    -nolisten tcp \
    -SecurityTypes VncAuth \
    -PasswordFile "$VNC_PASS_FILE" \
    -BlacklistThreshold 5 \
    -BlacklistTimeout 600 \
    -AlwaysShared \
    >/tmp/xvnc.log 2>&1 &
  XVNC_PID=$!

  local i
  for i in $(seq 1 30); do
    if xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
      return 0
    fi
    if ! kill -0 "$XVNC_PID" 2>/dev/null; then
      echo "[ThaiAsia Docker] LOI: Xvnc thoat som, kiem tra /tmp/xvnc.log:"
      tail -n 20 /tmp/xvnc.log 2>/dev/null || true
      return 1
    fi
    sleep 0.5
  done
  echo "[ThaiAsia Docker] CANH BAO: Xvnc chua san sang sau 15 giay."
  return 1
}

start_openbox() {
  openbox >/tmp/openbox.log 2>&1 &
  OPENBOX_PID=$!
}

start_desktop() {
  pcmanfm --desktop >/tmp/pcmanfm.log 2>&1 &
  PCMANFM_PID=$!
}

start_websockify() {
  local ws_args=(--web=/usr/share/novnc --cert="$NOVNC_CERT")
  if [ "$NOVNC_SSL_ONLY" = "1" ]; then
    ws_args+=(--ssl-only)
  fi
  websockify \
    "${ws_args[@]}" \
    "0.0.0.0:${PUBLIC_PORT}" \
    "127.0.0.1:${VNC_PORT}" \
    >/tmp/websockify.log 2>&1 &
  WEBSOCKIFY_PID=$!
}

start_map_watcher() {
  [ "$AUTO_START_MAP_WATCHER" = "1" ] || return 0
  [ -f "$MAP_WATCHER_SCRIPT" ] || return 0
  [ ! -f "$MAP_WATCHER_STOP_FLAG" ] || return 0
  MAP_WATCHER_LOG="$MAP_WATCHER_LOG" node "$MAP_WATCHER_SCRIPT" >> "$MAP_WATCHER_LOG" 2>&1 &
  MAP_WATCHER_PID=$!
  MAP_WATCHER_NEXT_START_AT=$(( $(date +%s) + 15 ))
  echo "[ThaiAsia Docker] Da bat map-watcher (PID=${MAP_WATCHER_PID})."
}

shutdown_handler() {
  if [ "$SHUTTING_DOWN" -eq 1 ]; then
    return
  fi
  SHUTTING_DOWN=1
  echo "[ThaiAsia Docker] Nhan tin hieu dung, dang tat an toan..."
  if [ -x "$APP_BIN" ] && pgrep -f "$APP_BIN" >/dev/null 2>&1; then
    pkill -TERM -f "$APP_BIN" 2>/dev/null || true
    local i
    for i in $(seq 1 8); do
      pgrep -f "$APP_BIN" >/dev/null 2>&1 || break
      sleep 1
    done
    pkill -9 -f "$APP_BIN" 2>/dev/null || true
  fi
  for pid in "$MAP_WATCHER_PID" "$WEBSOCKIFY_PID" "$PCMANFM_PID" "$OPENBOX_PID" "$XVNC_PID" "$DBUS_PID"; do
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill -TERM "$pid" 2>/dev/null || true
    fi
  done
  wait 2>/dev/null || true
  echo "[ThaiAsia Docker] Da dung xong."
  exit 0
}

trap shutdown_handler SIGTERM SIGINT

start_xvnc || exit 1
start_openbox
sleep 1
start_desktop
start_websockify
start_map_watcher

echo "================================================================"
echo "SAN SANG! noVNC dang chay tren cong ${PUBLIC_PORT} (SSL_ONLY=${NOVNC_SSL_ONLY})."
echo "Mo tren dien thoai hoac may tinh theo dia chi/ten mien Altare cap:"
echo "  https://<dia-chi-altare>:<cong>/"
echo "(Neu dung chung chi tu ky -> lan dau bam Nang cao / Tiep tuc)"
echo "Nhap mat khau VNC ban da dat (Chrome / Face ID co the tu luu)."
echo "De tat tam app: ~/Tat-App.sh | De bat lai: ~/Mo-App.sh"
echo "================================================================"

# 6. Vong lap giam sat (giu container luon song ke ca khi app tu restart/update)
while [ "$SHUTTING_DOWN" -eq 0 ]; do
  if [ -z "$XVNC_PID" ] || ! kill -0 "$XVNC_PID" 2>/dev/null; then
    echo "[ThaiAsia Docker] Xvnc ngung, dang khoi dong lai..."
    start_xvnc || true
    sleep 1
    start_openbox
  fi

  if [ -z "$OPENBOX_PID" ] || ! kill -0 "$OPENBOX_PID" 2>/dev/null; then
    echo "[ThaiAsia Docker] Openbox ngung, dang khoi dong lai..."
    start_openbox
  fi

  if [ -z "$PCMANFM_PID" ] || ! kill -0 "$PCMANFM_PID" 2>/dev/null; then
    echo "[ThaiAsia Docker] Desktop (pcmanfm) ngung, dang khoi dong lai..."
    start_desktop
  fi

  if [ -z "$WEBSOCKIFY_PID" ] || ! kill -0 "$WEBSOCKIFY_PID" 2>/dev/null; then
    echo "[ThaiAsia Docker] Websockify ngung, dang khoi dong lai..."
    start_websockify
  fi

  if [ "$AUTO_START_MAP_WATCHER" = "1" ] && [ -f "$MAP_WATCHER_SCRIPT" ]; then
    if [ -f "$MAP_WATCHER_STOP_FLAG" ]; then
      if [ -n "$MAP_WATCHER_PID" ] && kill -0 "$MAP_WATCHER_PID" 2>/dev/null; then
        kill -TERM "$MAP_WATCHER_PID" 2>/dev/null || true
        MAP_WATCHER_PID=""
      fi
    elif [ -z "$MAP_WATCHER_PID" ] || ! kill -0 "$MAP_WATCHER_PID" 2>/dev/null; then
      NOW_TS=$(date +%s)
      if [ "$NOW_TS" -ge "$MAP_WATCHER_NEXT_START_AT" ]; then
        echo "[ThaiAsia Docker] map-watcher chua chay hoac vua dung, dang khoi dong lai..."
        start_map_watcher
      fi
    fi
  fi

  if [ "$AUTO_START_APP" = "1" ] && [ -x "$APP_BIN" ]; then
    if [ ! -f "$STOP_FLAG" ] && [ ! -f "$WD_STOP_FLAG" ]; then
      if [ -f "$UPDATE_LOCK" ]; then
        LOCK_AGE=$(( $(date +%s) - $(stat -c %Y "$UPDATE_LOCK" 2>/dev/null || echo 0) ))
        if [ "$LOCK_AGE" -lt 900 ]; then
          sleep 3 &
          wait $! || true
          continue
        else
          echo "$(date '+%F %T') removed stale update.lock" >> "$LOG_FILE"
          rm -f "$UPDATE_LOCK"
        fi
      fi

      ALIVE=0
      if pgrep -f "$APP_BIN" >/dev/null 2>&1; then
        ALIVE=1
      elif [ -f "$HEARTBEAT_FILE" ]; then
        HB_AGE=$(( $(date +%s) - $(stat -c %Y "$HEARTBEAT_FILE" 2>/dev/null || echo 0) ))
        [ "$HB_AGE" -lt 20 ] && ALIVE=1
      fi

      if [ "$ALIVE" -eq 0 ]; then
        mkdir -p "$PORTABLE_DIR"
        echo "$(date '+%F %T') start (docker)" >> "$LOG_FILE"
        (
          cd "$APP_DIR" || exit 1
          "$APP_BIN" --no-sandbox --enable-webgl --use-angle=swiftshader --enable-unsafe-swiftshader >> "$LOG_FILE" 2>&1
        ) &
        sleep 10 &
        wait $! || true
        continue
      fi
    fi
  fi

  sleep 3 &
  wait $! || true
done
