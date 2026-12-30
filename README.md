# flashable-modules

Collection of flashable Magisk / KernelSU / APatch / Recovery modules. Every time you add or update a module inside `modules/`, GitHub Actions automatically:

1. Syntax-checks all shell scripts (`sh -n`)
2. Builds a ready-to-flash `.zip` (`dist/<module>-<version>.zip`)
3. Publishes a GitHub Release with the ZIP attached
4. Sends the ZIP directly to your **Telegram Bot**

## Included Modules

- **`modules/ysl-464xlat-fix`** (`v1.1`) — Permanent recovery / Magisk / KernelSU / APatch fix for Redmi Y2/S2 (`ysl`) and similar legacy Qualcomm vendor ROMs where `persist.vendor.net.doxlat=false` disables cellular 464XLAT (`net.464xlat.cellular.enabled=false`) on IPv6-only networks like Jio. Auto-refreshes mobile data if vendor/RIL raced during boot, keeps `bbr` + `fq`, and applies safe PMTU/TCP tweaks.
- **`modules/hotspot-screenoff-fix`** (`v1.0`) — Keeps Wi-Fi hotspot (`wlan2`) and USB tethering (`rndis0`) fast when the screen turns off by holding a lightweight kernel partial wakelock **only** while tethering is active (automatically released when off; zero battery drain when idle).
- **`modules/ysl-camera-sepolicy-fix`** (`v1.0`) — Adds a targeted `sepolicy.rule` allowing `mm-qcamerad` to read `camera_prop` on legacy Android 9 `ysl` camera vendor blobs (keeps SELinux enforcing).
- **`modules/ysl-464xlat-rootless-recovery`** (`v1.0`, **TWRP/OrangeFox ONLY — no root needed**) — Installs `/system/etc/init/ysl_464xlat_fix.rc` + `addon.d` OTA survival script directly to `/system` so 464XLAT (`persist.vendor.net.doxlat=true`, `net.464xlat.cellular.enabled=true`) and safe BBR/PMTU TCP tweaks work permanently **without** Magisk or KernelSU. Safely aborts if `/system` is read-only/EROFS.

## Setup Telegram Auto-Send

1. Create a bot with **@BotFather** in Telegram and copy the Bot Token.
2. Send any message to your bot, then get your Chat ID (e.g., via **@userinfobot** or `https://api.telegram.org/bot<TOKEN>/getUpdates`).
3. In this GitHub repo go to **Settings → Secrets and variables → Actions → New repository secret** and add:
   - `TELEGRAM_BOT_TOKEN` — your bot token
   - `TELEGRAM_CHAT_ID` — your numeric Telegram user/chat ID

> Never commit your bot token directly into any file in the repo.

## How to Add a New Module

1. Copy `templates/basic-module/` to `modules/<your-module-name>/`
2. Edit `module.prop`, scripts, and props inside it
3. Commit and push to `main` — GitHub Actions builds the ZIP and sends it to your Telegram bot automatically!

You can also trigger a build manually from **Actions → Build Modules & Send to Telegram → Run workflow**.

## Build Locally

```bash
./scripts/build-module.sh modules/ysl-464xlat-fix dist
```

## Flashing

- **Magisk / KernelSU / APatch:** Modules → Install from storage → select `.zip` → Reboot
- **TWRP / OrangeFox:** Reboot to recovery (decrypt `/data`) → Install → select `.zip` → Reboot
