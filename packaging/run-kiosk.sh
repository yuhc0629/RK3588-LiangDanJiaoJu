#!/bin/sh
# 由 systemd 调用：在 tty1 上启动只有展览程序一个客户端的 X 服务器。
# xinit 的退出码不等于程序的退出码，所以由 kiosk-session.sh 写标记文件来传递“管理员退出”。
FLAG="${XDG_RUNTIME_DIR:-/tmp}/rk3588-exhibit.admin-exit"
rm -f "$FLAG"

# 重启服务时，上一个 X 服务器可能还没完全退出：最多等 10 秒；锁文件的进程已不存在则视为残留并清除
LOCK=/tmp/.X0-lock
i=0
while [ -e "$LOCK" ] && [ $i -lt 20 ]; do
  pid=$(tr -d ' ' < "$LOCK" 2>/dev/null)
  if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$LOCK" /tmp/.X11-unix/X0 2>/dev/null
    break
  fi
  sleep 0.5
  i=$((i + 1))
done

/usr/bin/xinit /opt/rk3588-exhibit/bin/kiosk-session.sh -- :0 vt1 -keeptty -nocursor -s 0 -dpms -nolisten tcp
if [ -e "$FLAG" ]; then
  rm -f "$FLAG"
  # 管理员从管理页主动退出：拉起桌面环境（不改默认启动目标，下次重启仍直进展览首页）
  SYSCTL="$(command -v systemctl || echo /bin/systemctl)"
  for dm in gdm3 gdm lightdm sddm; do
    if "$SYSCTL" list-unit-files "${dm}.service" 2>/dev/null | grep -q "${dm}.service"; then
      sudo -n "$SYSCTL" start "${dm}.service" 2>/dev/null || true
      break
    fi
  done
  exit 10
fi
exit 1
