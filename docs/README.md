# CH32 ISP Linux 文档索引

本目录是对 WCHISPTool_CMD Linux 包内 PDF、README、源码和驱动行为的整理。

- [CH32_ISP_Linux_Guide.md](CH32_ISP_Linux_Guide.md): 面向实际操作者的 Linux 烧录步骤。
- [AI_CH32_ISP_Runbook.md](AI_CH32_ISP_Runbook.md): 面向其他 AI/自动化代理的确定性执行手册。
- [WCHISPTool_CMD_Reference.md](WCHISPTool_CMD_Reference.md): 命令参数、状态码和本地文件说明。
- [CH584_Config_Notes.md](CH584_Config_Notes.md): 对 `DOWN_CH584.INI` 的字段解读和 CH584 USB 烧录命令。

配套脚本位于仓库根目录的 `scripts/`。推荐从本包 Linux 目录执行：

```bash
./scripts/list-isp-devices.sh
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
sudo ./scripts/install-udev-rules.sh
```
