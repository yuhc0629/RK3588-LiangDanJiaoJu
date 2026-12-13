#!/bin/sh
# X 会话：关闭屏保与节能，执行可选的屏幕/触摸设置（含 RK3588 7 寸 HDMI 时序修正），然后运行展览程序。
xset s off -dpms s noblank 2>/dev/null
# 屏幕时序、旋转、触摸坐标映射等现场设置（install.sh 默认安装 RK3588 7 寸屏适配脚本）
[ -x /opt/rk3588-exhibit/display-setup.sh ] && /opt/rk3588-exhibit/display-setup.sh
/opt/rk3588-exhibit/rk3588-exhibit
code=$?
echo "rk3588-exhibit 退出，退出码 $code"
[ "$code" = "10" ] && touch "${XDG_RUNTIME_DIR:-/tmp}/rk3588-exhibit.admin-exit"
exit "$code"
