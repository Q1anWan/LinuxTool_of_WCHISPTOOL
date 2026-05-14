# WCH CH32/CH58x ISP Linux Helper

Linux scripts and notes for using `WCHISPTool_CMD` to program WCH MCUs through ISP, especially short-window USB ISP devices such as CH58x/CH32 family boards.

## First: create the `.ini` on Windows

Before using these Linux scripts, create a matching download configuration in the Windows GUI:

1. Install/open WCH `WchIspStudio.exe` on Windows.
2. Select the exact MCU series and model, for example `CH585`, not just a nearby part such as `CH584`.
3. Configure download options in the GUI.
4. Use the GUI's save config function to export an `.ini` file.
5. Copy that `.ini` file to this Linux directory.

Do not guess the `.ini` by hand. A wrong `MCUName` or `bMCUType` can make the tool report `Code 6: Fail to find any valid isp device` even when USB, driver, and permissions are all correct.

## Quick Start

Build and install the USB ISP driver:

```bash
./scripts/build-driver.sh
sudo ./scripts/install-driver.sh --no-build
```

Install udev permissions so programming does not need `sudo`:

```bash
sudo ./scripts/install-udev-rules.sh
```

Put the target MCU into ISP/BOOT mode, then inspect devices:

```bash
./scripts/list-isp-devices.sh
```

Program with a GUI-generated config and a firmware file:

```bash
./scripts/isp-program.sh -c YOUR_CONFIG.INI -f firmware.bin --wait
./scripts/isp-verify.sh  -c YOUR_CONFIG.INI -f firmware.bin --wait
```

`--wait` is recommended for boards whose ISP window only stays open briefly. Start the command first, then replug the board or trigger BOOT. The script waits for `/dev/ch37x*` and immediately launches the WCH tool.

## CH585 Example

During bring-up we found a board that was physically CH585, whose type value is `133`. A CH584 config using `bMCUType=132` failed with `Code 6`. After creating/using a CH585 config, BOOT query, programming, and verify succeeded:

```bash
./scripts/debug-isp-enum.sh --wait -p /dev/ch37x0 -c DOWN_CH585.INI
./scripts/isp-program.sh -c DOWN_CH585.INI -f CH584_NFC_TKEY.bin --wait
./scripts/isp-verify.sh  -c DOWN_CH585.INI -f CH584_NFC_TKEY.bin --wait
```

Local `.ini`, `.hex`, and `.bin` files are intentionally ignored by git because they are board/project-specific.

## Secure Boot

If `modprobe ch37x` reports `Key was rejected by service`, either disable Secure Boot in firmware or sign/enroll the module:

```bash
./scripts/sign-driver-secureboot.sh --enroll
reboot
sudo ./scripts/install-driver.sh --no-build
```

MOK enrollment must be confirmed from the blue MOK Manager screen during reboot.

## Useful Scripts

- `scripts/build-driver.sh`: build `driver/ch37x.ko`.
- `scripts/install-driver.sh`: install/load the kernel module.
- `scripts/install-udev-rules.sh`: allow non-root access to WCH ISP USB devices.
- `scripts/list-isp-devices.sh`: show WCH ISP USB nodes and access status.
- `scripts/isp-program.sh`: program firmware.
- `scripts/isp-verify.sh`: verify firmware.
- `scripts/isp-version.sh`: print tool or BOOT version.
- `scripts/debug-isp-enum.sh`: strace WCH device enumeration.

More detailed notes are in `docs/`.
