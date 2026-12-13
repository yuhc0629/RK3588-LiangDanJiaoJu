#!/bin/sh
# RK3588 7 寸 1024×600 HDMI 屏（LONTIUM 桥接芯片）时序修正脚本。
# 背景：RK3588 的 rockchip-hdptx-phy-hdmi 驱动在 1024×600@60.05Hz（51.25 MHz）下会出现
# "hdptx phy lane can't ready! / phy poweron failed --> -22" 导致无信号。
# 本脚本仅在检测到 HDMI-1 接入 LONTIUM 7 寸 1024×600 屏时，保留原厂 EDID 消隐参数并将像素时钟
# 提升至 RK3588 可稳定锁定的 65.00 MHz（1024×600@76Hz）；接入其他显示器（如 1920×1200@60Hz）时直接跳过。

EDID="/sys/class/drm/card0-HDMI-A-1/edid"
STATUS="/sys/class/drm/card0-HDMI-A-1/status"
MODE_NAME="1024x600_76Hz"

[ -f "$STATUS" ] || exit 0
[ "$(cat "$STATUS" 2>/dev/null)" = "connected" ] || exit 0

if ! grep -aq "LONTIUM" "$EDID" 2>/dev/null; then
  exit 0
fi

if ! xrandr --query 2>/dev/null | grep -q "${MODE_NAME}"; then
  xrandr --newmode "${MODE_NAME}" 65.00 1024 1184 1204 1344 600 612 615 635 +hsync +vsync 2>/dev/null || true
fi
xrandr --addmode HDMI-1 "${MODE_NAME}" 2>/dev/null || true
xrandr --output HDMI-1 --off 2>/dev/null || true
sleep 0.5
xrandr --output HDMI-1 --mode "${MODE_NAME}" --primary 2>/dev/null || true
