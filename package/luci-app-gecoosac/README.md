# luci-app-gecoosac

LuCI wrapper for the 集客（Gecoos）software AC.  The actual AC is the
`gecoosac` vendor binary from `package/gecoosac/`; this package only adds
the procd service, the LuCI page and the Chinese translation.

## 默认行为

- 安装后 **不启动**：`/etc/config/gecoosac` 里 `enabled` 默认是 `0`。
- 在 LuCI 的 **服务 → 集客AC控制器** 里勾选“启用 AC”，或手工：

  ```sh
  uci set gecoosac.config.enabled=1
  uci commit gecoosac
  /etc/init.d/gecoosac start
  ```

- 管理页默认地址是 `http://<路由器 LAN IP>:60650`，默认密码 `admin`。

## 网络前提：6.7.8.9/24

AC 页面会检查宿主机有没有固定地址 **6.7.8.9/24**。没有这个地址时，
AC 会提示“请尽快将本设备设置为 6.7.8.9”，AP 也可能发现不了 AC。

推荐用 netifd 的 `alias` 段加在 `br-lan` 上（不改 LAN 主地址）：

```sh
uci set network.gecoosac=alias
uci set network.gecoosac.interface='lan'
uci set network.gecoosac.proto='static'
uci set network.gecoosac.ipaddr='6.7.8.9'
uci set network.gecoosac.netmask='255.255.255.0'
uci commit network
/etc/init.d/network reload
```

注意：

- 如果 LAN 本身就是 `6.7.8.0/24`，不要重复添加；
- 旧 AP（不支持固定 AC 特性）或跨网段时，可再给 LAN DHCP 加 option 43：

  ```sh
  uci add_list dhcp.lan.dhcp_option='43,"6.7.8.9"'
  uci commit dhcp
  /etc/init.d/dnsmasq restart
  ```

- 这一步会改网络配置，所以没有做成安装时自动执行；需要时手工加一次。

## 端口

- 单端口模式（默认）：TCP/UDP **60650**（AC 协议 + 管理页）；
- 双端口模式：AC 协议 60650，管理页 8080；
- 60650 与本固件现有服务不冲突；LAN zone 默认放行 input，无需额外防火墙规则；
  跨 VLAN 时再按部署放行。

## HTTPS

默认关闭（`https=0`）。启用前需自备证书：把证书和私钥放到
`/etc/gecoosac/tls/1.crt` 与 `/etc/gecoosac/tls/1.key`（或在 LuCI 里改这两个路径），
否则 AC 会启动失败。**本包不再内置厂商的测试证书/私钥**——私钥不该进版本库。

## 许可

`gecoosac` 是集客的闭源二进制，上游仓库没有源码/License。这个 LuCI 包本身是
Apache-2.0（按上游声明），但**把二进制打进公开固件属于再分发**，请先阅读
`docs/gecoosac-feasibility.md` 并确认授权；自用构建风险自负。

## 已知问题

- 上游 `clear_upload` 原先会把表单里的 `upload_dir` 直接拼进 `rm -rf`；
  本包已改成只清理固定的 `/tmp/gecoosac/upload/`。
- 本包已删掉厂商自带的 `root/etc/gecoosac/tls/1.{crt,key}`（那是私钥，不能入库）；
  需要 HTTPS 的用户自己放证书。
- `conffiles` 已改为保护 `/etc/config/gecoosac`（上游写的是 `/etc/gecoosac` 目录）。
- 2.2 只支持集客 AP 固件 **≥ 7.6**；低版本 AP 不能接收配置。
