#!/bin/sh
# 恢复为普通桌面（开发调试用）：停止并禁用展览服务，开机进入图形桌面（自动适配 gdm3/lightdm/sddm）。
set -eu
[ "$(id -u)" = 0 ] || { echo "请用 sudo 运行"; exit 1; }
systemctl disable --now rk3588-exhibit.service 2>/dev/null || true
systemctl set-default graphical.target

DM="gdm3"
for cand in gdm3 gdm lightdm sddm; do
  if systemctl list-unit-files "${cand}.service" 2>/dev/null | grep -q "${cand}.service"; then
    DM="$cand"
    systemctl enable "$cand" 2>/dev/null || true
    break
  fi
done
echo "已恢复桌面模式。立即进入桌面：sudo systemctl start $DM   （或 sudo reboot）"
