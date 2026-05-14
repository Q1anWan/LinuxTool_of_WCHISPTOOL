# DOWN_CH584.INI 配置解读

文件: `DOWN_CH584.INI`

这是从 Windows 版 WchIspStudio 导出的 CH584 下载配置，可以直接作为 Linux `WCHISPTool_CMD` 的 `-c` 参数。

## 关键字段

| 字段 | 当前值 | 含义 |
| --- | --- | --- |
| `MCUName` | `CH584` | 目标芯片 |
| `bMCULine` | `6` | CH57x/CH58x 系列，对应库头文件里的 `MCU_CH58X` |
| `bMCUType` | `132` | 十进制 `132`，即 `0x84`，对应 CH584 类型 |
| `bDnInterType` | `0` | USB 下载方式 |
| `Baud` | `115200` | 串口波特率字段；当前配置是 USB 模式 |
| `DwnldCfgPin` | `PB22` | 下载配置引脚 |
| `BootPinNum` | `1` | BOOT 引脚编号 |
| `IsCodeProtect` | `1` | 启用代码保护。若不希望下载后开启保护，需要回到 WchIspStudio 修改后重新保存 |
| `IsRSTAsInputPin` | `1` | RST 作为输入/复位相关配置 |
| `IsSerialNoBtnDwnld` | `1` | 串口免按键下载相关配置 |
| `IsClearDataFlash` | `0` | 不清空 DataFlash |
| `IsEraseAllCFlash` | `0` | 不整片擦除 CodeFlash |
| `IsAfterDownRest` | `1` | 下载完成后复位运行 |

## 重要注意

`swzUserFile1` 里保存的是 Windows 绝对路径：

```ini
swzUserFile1=C:\Users\PC\Downloads\win_enable_swd\win_enable_swd\CH584_NFC_TKEY_enable_swd.hex
```

Linux 命令行工具仍然以 `-f` 参数传入的文件为准，所以需要把对应 hex/bin 放到 Linux 本机，然后显式传入。安装 udev 规则后，下载命令不需要 `sudo`：

```bash
./scripts/ch584-usb-program.sh /path/to/CH584_NFC_TKEY_enable_swd.hex -p /dev/ch37x0
./scripts/ch584-usb-verify.sh  /path/to/CH584_NFC_TKEY_enable_swd.hex -p /dev/ch37x0
```

如果不指定 `-p`，脚本会按 `/dev/ch37x0`、`/dev/ch37x`、`/dev/usb/ch37x0`、`/dev/ttyISP0` 的顺序选择第一个存在的节点。

## 推荐 CH584 USB 烧录流程

1. 让 CH584 进入 BOOT 模式。
2. 插入 USB，确认能看到 `1a86:55e0` 或 `4348:55e0`：

```bash
./scripts/list-isp-devices.sh
```

3. 编译并安装 USB ISP 驱动：

```bash
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
sudo ./scripts/install-udev-rules.sh
```

4. 查询 BOOT 版本：

```bash
./scripts/isp-version.sh --boot -p /dev/ch37x0 -c DOWN_CH584.INI
```

5. 下载并校验：

```bash
./scripts/ch584-usb-program.sh /path/to/CH584_NFC_TKEY_enable_swd.hex -p /dev/ch37x0
./scripts/ch584-usb-verify.sh  /path/to/CH584_NFC_TKEY_enable_swd.hex -p /dev/ch37x0
```

CH584/CH32 的 ISP 窗口可能很短。如果只有约 10 秒，使用等待模式：

```bash
./scripts/ch584-usb-program.sh CH584_NFC_TKEY.bin --wait
```

看到提示后重新插拔或让板卡进入 ISP，脚本检测到 `55e0` 设备后会立即启动下载。

## 关于 `-r`

`-r` 是命令行工具的解除保护选项，用于下载前尝试解除芯片保护。当前 ini 同时设置了 `IsCodeProtect=1`，这意味着配置本身会启用代码保护。不要为了“保险”默认加 `-r`；只有在确认目标芯片已经受保护且需要擦除/解除后再加。
