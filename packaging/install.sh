#!/bin/sh
# 在 RK3588（野火鲁班猫 5 / Debian 11 或 Ubuntu 22.04+）上安装（需 sudo）：
#   sudo sh install.sh ./rk3588-exhibit [运行用户，默认 exhibit]
# 做了这些事：安装系统依赖、创建运行用户与 /opt/rk3588-exhibit、放置可执行文件与脚本、
# 安装 RK3588 7 寸 1024×600 HDMI 时序修正脚本（仅对 LONTIUM 屏生效）、
# 允许普通用户启动 X、关闭桌面自启（改为 multi-user.target）、安装并启用 systemd 服务。
set -eu
BIN="${1:?用法：sudo sh install.sh <rk3588-exhibit 可执行文件> [用户名]}"
RUN_USER="${2:-exhibit}"
HERE="$(cd "$(dirname "$0")" && pwd)"
HOME_DIR=/opt/rk3588-exhibit
[ "$(id -u)" = 0 ] || { echo "请用 sudo 运行"; exit 1; }
file "$BIN" | grep -q "ARM aarch64" || { echo "错误：$BIN 不是 aarch64 可执行文件"; exit 1; }

echo "== 安装系统依赖（最小 X11 与 Qt 运行库）"
apt-get update
apt-get install -y --no-install-recommends xserver-xorg xinit x11-xserver-utils libxcb-cursor0 \
  libxkbcommon-x11-0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-render-util0 libxcb-xinerama0 \
  libpulse0 alsa-utils

echo "== 运行用户 $RUN_USER"
id "$RUN_USER" >/dev/null 2>&1 || useradd -m -s /bin/bash "$RUN_USER"
for g in audio video input render tty; do getent group "$g" >/dev/null && usermod -aG "$g" "$RUN_USER"; done
loginctl enable-linger "$RUN_USER" 2>/dev/null || true

echo "== 放置文件到 $HOME_DIR"
mkdir -p "$HOME_DIR/bin" "$HOME_DIR/config" "$HOME_DIR/data" "$HOME_DIR/assets" "$HOME_DIR/state"
install -m 755 "$BIN" "$HOME_DIR/rk3588-exhibit"
install -m 755 "$HERE/run-kiosk.sh" "$HERE/kiosk-session.sh" "$HOME_DIR/bin/"
if [ -f "$HERE/display-setup-rk3588.sh" ] && [ ! -f "$HOME_DIR/display-setup.sh" ]; then
  install -m 755 "$HERE/display-setup-rk3588.sh" "$HOME_DIR/display-setup.sh"
fi
chown -R "$RUN_USER:$RUN_USER" "$HOME_DIR/config" "$HOME_DIR/data" "$HOME_DIR/assets" "$HOME_DIR/state"
[ -f "$HOME_DIR/config/ai.json" ] && chmod 600 "$HOME_DIR/config/ai.json"

echo "== 允许普通用户启动 X，并允许管理员退出时拉起桌面"
mkdir -p /etc/X11
printf 'allowed_users=anybody\nneeds_root_rights=yes\n' > /etc/X11/Xwrapper.config
SYSCTL="$(command -v systemctl || echo /bin/systemctl)"
printf '%s ALL=(root) NOPASSWD: %s start gdm3.service, %s start gdm.service, %s start lightdm.service, %s start sddm.service\n' \
  "$RUN_USER" "$SYSCTL" "$SYSCTL" "$SYSCTL" "$SYSCTL" > /etc/sudoers.d/rk3588-exhibit-desktop
chmod 0440 /etc/sudoers.d/rk3588-exhibit-desktop

echo "== 关闭桌面自启，安装服务"
systemctl set-default multi-user.target
sed "s/^User=.*/User=$RUN_USER/" "$HERE/rk3588-exhibit.service" > /etc/systemd/system/rk3588-exhibit.service
systemctl daemon-reload
systemctl enable rk3588-exhibit.service

DM_CMD=""
for dm in gdm3 gdm lightdm sddm; do
  if systemctl list-unit-files "${dm}.service" >/dev/null 2>&1 && systemctl is-enabled "$dm" >/dev/null 2>&1; then
    DM_CMD="sudo systemctl disable --now $dm; "
    break
  fi
done

echo "== 完成。立即启动：${DM_CMD}sudo systemctl start rk3588-exhibit"
echo "   或直接重启：sudo reboot      查看日志：journalctl -t rk3588-exhibit -f"
