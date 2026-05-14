# AI 执行手册: 通过 WCH ISP 烧录 CH32

这是给其他 AI/自动化代理使用的操作手册。目标是避免猜参数、避免误烧录，并能把失败定位到配置、连接、驱动或固件文件。

## 不可猜测的输入

执行前必须明确：

- 烧录方式: `usb` 或 `serial`
- 配置文件: `Config.ini`，必须由 WchIspStudio 保存，且对应目标芯片
- 固件文件: `.hex` 或 `.bin`
- 串口波特率: 串口模式必填，通常为 `115200` 或 `230400`
- 是否解除保护: 只有用户明确要求或已确认需要时才加 `-r`

如果缺少 `Config.ini`，停止并要求用户提供或生成。不要根据芯片名编造 ini。

## 标准流程

1. 进入本包 Linux 目录。
2. 扫描现状：

```bash
./scripts/list-isp-devices.sh
```

3. 若使用 USB，编译并安装驱动：

```bash
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
sudo ./scripts/install-udev-rules.sh
```

4. 确认目标 MCU 已进入 BOOT 模式。USB 模式应看到 `1a86:55e0` 或 `4348:55e0`。
5. 先做低风险连通性检查：

```bash
./scripts/isp-version.sh --boot -p /dev/ch37x0 -c Config.ini
```

串口模式：

```bash
sudo ./scripts/make-ttyisp-link.sh /dev/ttyUSB0 0
sudo ./scripts/isp-version.sh --boot -p /dev/ttyISP0 -b 115200 -c Config.ini
```

6. 下载：

```bash
./scripts/isp-program.sh -p /dev/ch37x0 -c Config.ini -f Target.hex
```

串口模式：

```bash
sudo ./scripts/isp-program.sh -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
```

7. 校验：

```bash
./scripts/isp-verify.sh -p /dev/ch37x0 -c Config.ini -f Target.hex
```

串口模式：

```bash
sudo ./scripts/isp-verify.sh -p /dev/ttyISP0 -b 115200 -c Config.ini -f Target.hex
```

## 当前 CH584 配置

本目录已有 `DOWN_CH584.INI`，这是 CH584 的 USB 下载配置，`bDnInterType=0`。如用户要烧录 CH584，优先使用：

```bash
./scripts/ch584-usb-program.sh /path/to/firmware.hex -p /dev/ch37x0
./scripts/ch584-usb-verify.sh  /path/to/firmware.hex -p /dev/ch37x0
```

该 ini 中的 `swzUserFile1` 是 Windows 路径，仅作为来源线索。Linux 实际固件文件仍必须通过脚本第一个参数或底层 `-f` 传入。

## 直接调用底层工具

脚本只是包装官方命令。底层 USB 命令模板：

```bash
sudo ./bin/x64/WCHISPTool_CMD -p /dev/ch37x0 -c Config.ini -o program -f Target.hex
sudo ./bin/x64/WCHISPTool_CMD -p /dev/ch37x0 -c Config.ini -o verify  -f Target.hex
```

底层串口命令模板：

```bash
sudo ./bin/x64/WCHISPTool_CMD -p /dev/ttyISP0 -b 115200 -c Config.ini -o program -f Target.hex
sudo ./bin/x64/WCHISPTool_CMD -p /dev/ttyISP0 -b 115200 -c Config.ini -o verify  -f Target.hex
```

架构不是 x86_64 时，先看 `uname -m`，再使用 `bin/aarch64`、`bin/arm-gnueabi`、`bin/arm-gnueabihf`、`bin/mips32` 或 `bin/mips64`。脚本会自动选择。

## 输出判定

官方工具会打印 JSON 风格状态。成功通常包含：

```text
"Status":"Finished", "Code":0, "Message":"Succeed"
```

失败时优先读 `Code` 和 `Message`，不要只看进度行。`Programming` 或 `Verifing` 的 100% 进度行后面仍应等待最终 `Finished`。

## 故障定位

`Code 2` 或 `Code 3`：
配置文件读取或 ISP 参数设置失败。检查 `Config.ini` 是否存在、是否由 WchIspStudio 生成、芯片型号是否匹配。

`Code 4`、`Code 5`、`Code 6`：
设备名无效、没有枚举到设备或指定设备不匹配。重新执行 `list-isp-devices.sh`，确认 BOOT 模式、驱动、节点名和串口软链接。

`Code 8` 到 `Code 11`：
固件文件路径、长度、读取或 HEX 转 BIN 失败。检查文件存在性和格式。

`Code 13`：
下载失败。先确认 BOOT 版本能读取，再确认配置文件和芯片一致。

`Code 14`：
校验失败。重新下载后再校验；若持续失败，检查固件是否对应此芯片和 flash 布局。

`insmod` 或 `modprobe` 失败：
检查内核 headers、Secure Boot、模块是否已被占用。当前路径带括号时不要直接依赖原始 Kbuild 路径，使用 `scripts/build-driver.sh`。

如果错误是 `Key was rejected by service`，说明 Secure Boot 拒绝了未签名模块。可让用户选择关闭 Secure Boot，或运行：

```bash
./scripts/sign-driver-secureboot.sh --enroll
reboot
sudo ./scripts/install-driver.sh --no-build
```

MOK enrollment 必须由用户在重启后的固件界面确认，代理无法代替完成。

如果用户要求不用 sudo 下载，安装 `udev/60-wchisp.rules`：

```bash
sudo ./scripts/install-udev-rules.sh
```

安装后要求用户重新插拔 ISP USB 设备。`scripts/list-isp-devices.sh` 会显示当前用户是否可读写 `/dev/ch37x*`。

如果实际节点是 `/dev/ch37x5` 等非零编号而工具返回 `Code 6`，不要先假设是节点名问题。WCH ISP 库会扫描 `/dev/ch37x0` 到 `/dev/ch37x15`；优先检查配置文件里的 `MCUName`/`bMCUType` 是否和真实芯片一致。

如果兼容软链接存在且权限为 `ok`，但仍返回 `Code 6`，运行：

```bash
./scripts/debug-isp-enum.sh -p /dev/ch37x0
```

重点看 `/dev/ch37x0` 到 `/dev/ch37x15` 的 `access/open/ioctl` 结果。

如果用户说明 ISP 只保持约 10 秒，不要让用户先插好再慢慢运行命令。使用 `--wait`，让脚本先等待，再提示用户重新插拔：

```bash
./scripts/ch584-usb-program.sh CH584_NFC_TKEY.bin --wait
./scripts/isp-program.sh -c DOWN_CH585.INI -f CH584_NFC_TKEY.bin --wait
```

需要驱动级 USB 数据时，安装调试版并让用户重新插拔后立即复现：

```bash
sudo ./scripts/install-driver.sh --no-build --debug
./scripts/debug-isp-enum.sh --wait -p /dev/ch37x0
```

## 代理行为约束

- 不要运行 `isp-program.sh`，除非用户已经明确给出目标设备、配置文件和固件文件。
- 不要自动添加 `-r`，除非用户明确需要解除保护。
- 不要修改或生成 `Config.ini`，除非用户提供了 WchIspStudio 导出的内容和明确修改要求。
- 下载后尽量运行一次 verify，并把最终 `Code` 和 `Message` 报告给用户。
