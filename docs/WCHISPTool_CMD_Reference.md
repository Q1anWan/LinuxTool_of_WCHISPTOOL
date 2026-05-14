# WCHISPTool_CMD Linux 参考

## 本地文件

- `bin/<arch>/WCHISPTool_CMD`: 官方命令行烧录工具，多架构预编译版本。
- `src/IspCmdTool.cpp`: 命令行工具源码，当前版本号宏为 `V3.70`。
- `driver/ch37x.c`: USB ISP 内核驱动，匹配 USB 设备 `1a86:55e0` 和 `4348:55e0`。
- `lib/<arch>/static`: ISP 静态库和头文件。
- `lib/<arch>/dynamic`: ISP 动态库和头文件。
- `scripts/`: 本地新增的构建、安装和烧录包装脚本。

## 参数

| 参数 | 含义 | Linux 示例 |
| --- | --- | --- |
| `-p` | USB ISP 设备或串口设备节点 | `/dev/ch37x0`、`/dev/usb/ch37x0`、`/dev/ttyISP0` |
| `-b` | 串口波特率 | `115200`、`230400` |
| `-v` | 打印版本 | 源码中支持 `boot`；工具版本可直接无参数运行 |
| `-c` | 配置文件 | `Config.ini` |
| `-o` | 操作类型 | `program` 或 `verify` |
| `-f` | Flash 文件 | `Target.hex` 或 `Target.bin` |
| `-r` | 下载前解除保护 | 无参数 |

下载：

```bash
sudo ./WCHISPTool_CMD -p /dev/ch37x0 -c Config.ini -o program -f Target.hex
sudo ./WCHISPTool_CMD -p /dev/ttyISP0 -b 115200 -c Config.ini -o program -f Target.hex
```

校验：

```bash
sudo ./WCHISPTool_CMD -p /dev/ch37x0 -c Config.ini -o verify -f Target.hex
sudo ./WCHISPTool_CMD -p /dev/ttyISP0 -b 115200 -c Config.ini -o verify -f Target.hex
```

## 状态码

源码 `src/IspCmdTool.cpp` 的实际输出消息如下：

| Code | Message |
| --- | --- |
| 0 | Succeed |
| 2 | Fail to get parameters from cfg file |
| 3 | Fail to set isp parameters |
| 4 | Fail to find the specified isp device |
| 5 | The specified isp device name is invalid |
| 6 | Fail to find any valid isp device |
| 7 | Fail to get device info |
| 8 | The path of the flash file is invalid |
| 9 | The length of the flash file is invalid |
| 10 | Fail to read the flash file |
| 11 | Fail to convert the flash file from HEX to BIN |
| 12 | Fail to clear dataflsh |
| 13 | Fail to download |
| 14 | Fail to verify |
| 15 | Fail to remove device write-protect |
| 100 | Unknow error |

PDF 中的 4/5/6/12 描述与源码输出存在版本差异。自动化判断时以工具最终打印的 JSON `Message` 为准。

## 从源码编译命令行工具

使用新增脚本：

```bash
./scripts/build-tool.sh
```

等价的 x86_64 静态链接命令：

```bash
g++ src/IspCmdTool.cpp -I lib/x64/static lib/x64/static/libwch55xisp-3.9.0.a -o bin/x64/WCHISPTool_CMD
chmod +x bin/x64/WCHISPTool_CMD
```

## 驱动节点

`driver/ch37x.c` 中的 USB class name 是：

```c
.name = "usb/ch37x%d"
```

因此部分 Linux 系统会生成 `/dev/usb/ch37x0`。官方文档示例使用 `/dev/ch37x0`。如果工具不能识别当前节点名，先用 `scripts/list-isp-devices.sh` 查看，再尝试文档节点名或创建兼容软链接。

## Secure Boot 签名

Ubuntu 开启 Secure Boot 时，未签名的本地内核模块会被拒绝，常见错误是：

```text
modprobe: ERROR: could not insert 'ch37x': Key was rejected by service
```

处理方式：

```bash
./scripts/sign-driver-secureboot.sh --enroll
reboot
sudo ./scripts/install-driver.sh --no-build
```

也可以在 BIOS/UEFI 中关闭 Secure Boot。

## udev 权限

`udev/60-wchisp.rules` 会给 WCH ISP USB 设备和 `/dev/ch37x*` 节点设置普通用户可读写权限。不要额外创建固定软链接，避免多设备或非零 minor 号时混淆：

```udev
SUBSYSTEM=="usb", ATTR{idVendor}=="1a86", ATTR{idProduct}=="55e0", MODE="0666", TAG+="uaccess"
SUBSYSTEM=="usb", ATTR{idVendor}=="4348", ATTR{idProduct}=="55e0", MODE="0666", TAG+="uaccess"
SUBSYSTEM=="usbmisc", KERNEL=="ch37x*", MODE="0666", TAG+="uaccess"
```

安装：

```bash
sudo ./scripts/install-udev-rules.sh
```

如果权限没有立刻变化，重新插拔 ISP USB 设备。
