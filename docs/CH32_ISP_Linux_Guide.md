# CH32 ISP Linux 烧录指南

本文基于本包内的 `WCHISPTool_CMD Command Line Programming Tool Instruction.pdf`、中文说明 PDF、`README.md`、`src/IspCmdTool.cpp` 和 `driver/ch37x.c` 整理。

## 适用范围

`WCHISPTool_CMD` 是 WCH MCU 在线 ISP 命令行工具，Linux 下支持通过 USB 或串口对 CH32 系列和其他 WCH MCU 执行下载、校验、读取 BOOT 版本等操作。官方文档列出的 CH32 系列包括 CH32F10x、CH32F20x、CH32V00x、CH32V10x、CH32V20x、CH32V30x、CH32X03x、CH32L10x 等。

## 必备输入

烧录前必须准备两类文件：

- `Config.ini`: 由 Windows 版 `WchIspStudio.exe` 的保存配置功能生成。需要在 GUI 中选择正确 MCU 系列、芯片型号和下载配置后保存。本 Linux 包没有提供通用模板，不应手写猜测。
- `Target.hex` 或 `Target.bin`: 待烧录固件。

下载或校验命令必须包含 `-p`、`-c`、`-o`、`-f`。串口模式还需要 `-b` 指定波特率，常见值是 `115200` 或 `230400`。

## 脚本速查

在 Linux 目录下执行：

```bash
./scripts/list-isp-devices.sh
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
sudo ./scripts/install-udev-rules.sh
```

USB 下载：

```bash
./scripts/isp-program.sh -p /dev/ch37x0 -c Config.ini -f Target.hex
./scripts/isp-verify.sh  -p /dev/ch37x0 -c Config.ini -f Target.hex
```

串口下载：

```bash
sudo ./scripts/make-ttyisp-link.sh /dev/ttyUSB0 0
sudo ./scripts/isp-program.sh -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
sudo ./scripts/isp-verify.sh  -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
```

读取版本：

```bash
./scripts/isp-version.sh --tool
sudo ./scripts/isp-version.sh --boot -p /dev/ch37x0 -c Config.ini
```

如需在下载前解除保护：

```bash
sudo ./scripts/isp-program.sh -p /dev/ch37x0 -c Config.ini -f Target.hex -r
```

## USB ISP 流程

1. 让 CH32 进入 BOOT 下载模式。
2. 插入 USB，确认设备 PID 是 `0x55e0`。驱动源码匹配 `1a86:55e0` 和 `4348:55e0`。
3. 编译并安装 USB ISP 驱动：

```bash
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
sudo ./scripts/install-udev-rules.sh
```

4. 查看设备节点：

```bash
./scripts/list-isp-devices.sh
```

官方文档示例使用 `/dev/ch37x0`，驱动源码中的 class name 是 `usb/ch37x%d`，部分系统可能出现 `/dev/usb/ch37x0`。脚本会优先探测 `/dev/ch37x0`、`/dev/ch37x`、`/dev/usb/ch37x0`，实际命令中以本机存在且工具能识别的节点为准。

5. 下载并校验：

```bash
./scripts/isp-program.sh -p /dev/ch37x0 -c Config.ini -f Target.hex
./scripts/isp-verify.sh  -p /dev/ch37x0 -c Config.ini -f Target.hex
```

## 串口 ISP 流程

1. 让 CH32 进入 BOOT 下载模式。
2. 连接串口转换器，确认真实设备节点，例如 `/dev/ttyUSB0`。
3. 按官方要求创建 `/dev/ttyISPx` 软链接：

```bash
sudo ./scripts/make-ttyisp-link.sh /dev/ttyUSB0 0
```

4. 下载并校验：

```bash
sudo ./scripts/isp-program.sh -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
sudo ./scripts/isp-verify.sh  -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
```

## 驱动编译说明

当前包所在路径包含括号，例如 `WCHISPTool_CMD(1)`。原始 Makefile 未给 `M=/path` 加安全处理，在新 shell 下会报：

```text
/bin/sh: 1: Syntax error: "(" unexpected
```

已将 `driver/Makefile` 和 `scripts/build-driver.sh` 调整为在 `/tmp` 下创建安全临时构建目录，再把 `ch37x.ko` 复制回 `driver/ch37x.ko`。如果构建报缺少内核头文件，需要安装当前内核对应的 headers，例如 Ubuntu 上通常是：

```bash
sudo apt install linux-headers-$(uname -r)
```

如果 `modprobe ch37x` 被 Secure Boot 拒绝，需要关闭 Secure Boot 或按发行版流程给本地内核模块签名。本包提供了辅助脚本：

```bash
./scripts/sign-driver-secureboot.sh --enroll
reboot
sudo ./scripts/install-driver.sh --no-build
```

重启时会进入蓝色 MOK Manager 界面，选择 `Enroll MOK`，输入 `mokutil --import` 时设置的密码。完成后再回到 Linux 加载驱动。

## 非 root USB 下载

默认的 `/dev/ch37x*` 节点可能是 `root:root 0600`，普通用户无法访问。安装 udev 规则后可以不加 `sudo` 执行下载：

```bash
sudo ./scripts/install-udev-rules.sh
```

如果规则安装时设备已经插着，重新插拔一次 CH584/CH32 ISP USB 设备，然后检查：

```bash
./scripts/list-isp-devices.sh
```

看到 `USB ISP node access for current user` 显示 `ok` 后，即可直接运行 `isp-program.sh` 或 `ch584-usb-program.sh`。

不需要额外创建 `/dev/ch37x` 或 `/dev/ch37x0` 软链接。WCH ISP 库会扫描 `/dev/ch37x0` 到 `/dev/ch37x15`，因此内核实际生成 `/dev/ch37x5` 时也能枚举到；之前的失败是 CH584 配置和实际 CH585 不匹配导致的。

如果软链接和权限都正确，但工具仍返回 `Code 6`，抓取枚举调用：

```bash
./scripts/debug-isp-enum.sh -p /dev/ch37x0
```

如果目标 ISP 只保持约 10 秒，使用等待模式，先启动脚本，再按提示重新插拔/进入 ISP：

```bash
./scripts/ch584-usb-program.sh CH584_NFC_TKEY.bin --wait
./scripts/isp-program.sh -c DOWN_CH585.INI -f CH584_NFC_TKEY.bin --wait
./scripts/debug-isp-enum.sh --wait -p /dev/ch37x0
```

## 常见问题

`list-isp-devices.sh` 看不到 `55e0` USB 设备：
确认芯片已经进入 BOOT 模式，重新插拔 USB。正常 ISP USB 的 PID 应为 `0x55e0`。

没有 `/dev/ch37x0`：
确认 `ch37x` 模块已加载。也检查 `/dev/usb/ch37x0`。不同系统的 devtmpfs/udev 规则可能不同。

工具返回配置相关错误：
不要猜测 `Config.ini`。回到 Windows 版 WchIspStudio，按目标芯片重新保存配置。

串口模式找不到设备：
确认真实串口存在，然后创建 `/dev/ttyISP0` 软链接。官方库会按 `ttyISPx` 方式识别串口 ISP。

下载失败但校验参数看起来正确：
先读取 BOOT 版本，确认 ISP 通讯可用；再核对 `Config.ini` 中的芯片系列/型号和实际芯片一致。
