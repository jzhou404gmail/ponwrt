#!/bin/sh
# PonWrt: raise TCP socket buffers so high-RTT proxy flows can fill the BDP.
#
# 背景：OpenWrt 默认 net.ipv4.tcp_rmem = 4096 131072 3473344。在 197 ms 的
# 国际线路上，自动调优长时间停在 128 KB 档，内核通告的接收窗口只有 ~287 KB，
# 于是一条代理连接被锁在 ~11 Mbit/s（实测 1.3 MB/s）。把上限放大后同一线路
# 单流可到 5–10 MB/s。
#
# 这是运行时内核参数，不是源码改动：写进 /etc/sysctl.conf 后由
# /etc/init.d/sysctl 在开机时执行；sysupgrade 勾选"保留配置"时会保留该文件。
#
# 用法（在路由器上执行，会立即生效并持久化）：
#   sh apply-proxy-tuning.sh
# 幂等：重复执行不会产生重复条目。

MARK="# PonWrt proxy tuning (high-RTT BDP)"
CONF=/etc/sysctl.conf

mem_kb=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
if [ "$mem_kb" -ge 393216 ]; then
	max=16777216        # >=384 MB RAM: 16 MB
elif [ "$mem_kb" -ge 196608 ]; then
	max=8388608         # >=192 MB RAM: 8 MB
else
	max=4194304         # smaller devices: 4 MB
fi

# 先删掉旧条目（无论带不带标记），再统一追加，保证幂等
sed -i \
	-e '/^# PonWrt proxy tuning/d' \
	-e '/^net\.ipv4\.tcp_rmem[[:space:]]*=/d' \
	-e '/^net\.ipv4\.tcp_wmem[[:space:]]*=/d' \
	-e '/^net\.core\.rmem_max[[:space:]]*=/d' \
	-e '/^net\.core\.wmem_max[[:space:]]*=/d' \
	"$CONF" 2>/dev/null

cat >>"$CONF" <<EOF
$MARK
net.ipv4.tcp_rmem = 4096 1048576 $max
net.ipv4.tcp_wmem = 4096 1048576 $max
net.core.rmem_max = $max
net.core.wmem_max = $max
EOF

sysctl -p "$CONF" >/dev/null 2>&1

echo "MemTotal: ${mem_kb} kB -> buffer max ${max} bytes"
echo "--- 当前值 ---"
sysctl net.ipv4.tcp_rmem net.ipv4.tcp_wmem net.core.rmem_max net.core.wmem_max
echo "--- 已写入 $CONF ---"
tail -5 "$CONF"
