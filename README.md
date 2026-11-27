# TL-WR841N v14.60: OEM vs. OpenWrt Security Assessment

This repo holds what is needed to retrace a physical- and proximal-layer security
comparison of a TP-Link TL-WR841N v14.60 running two firmware states: the factory OEM
firmware (`0.9.1 4.19 Build 220816`) and a self-compiled OpenWrt 19.07.9 build
(ramips/mt76x8, with LuCI). It covers the build inputs, the static-analysis reports, the
wireless captures, the integrity hashes, and these researcher notes. It goes with the
CSC786 Assignment 4 report in `report/`.

**Repository:** <https://github.com/XORMANCER/csc786-A4>

## Scope and redaction

All active testing hit only my own AP (`40:AE:30:93:56:6C`, `TP-Link_566C` / `OpenWrt`)
and one client I own, in an isolated setup. No third-party network was attacked.

OEM firmware binaries are not redistributed. The SHA-256 hashes, the vendor download
location, and the one-line header-strip command are in `integrity/HASHES.md` instead. The
hardcoded OEM credential is shown only as a redacted hash. The cracked plaintext and the
recovered WPA key material are not published. Any neighbor BSSID or SSID that showed up
during scanning is masked. `EXCLUDED.md` lists everything left out or masked and why.

## Contents

| Path | What it is |
|------|------------|
| `report/` | The Assignment 4 report (PDF). |
| `build/` | `build.sh` (the full OpenWrt build, with the `.config` embedded) and the community TL-WR841N v14 patch. |
| `static-analysis/` | EMBA v2.0.5 module reports for both firmware states, credential values redacted. |
| `wireless/` | The airodump-ng captures and CSVs, the reaver WPS log, and the masked `wash` scan. |
| `integrity/HASHES.md` | The SHA-256 hashes and the `dd` commands used to verify the reads across SPI, UART, and the vendor image. |
| `EXCLUDED.md` | Everything left out or masked, with the reason. |

## Hardware and firmware under test

TP-Link TL-WR841N v14 (hardware ID `00000014`), MediaTek MT7628AN SoC, 4 MB SPI flash
(EON `EN25QH32B`), 32 MB RAM.

OEM firmware as shipped:

- Firmware `0.9.1 4.19 v0348.0 Build 220816 Rel.43928n`.
- 802.11 b/g/n mixed, SSID broadcast on.
- WPS enabled (WPS 2.0). The PIN is shown and can be regenerated in the web UI.
- Supports WPA3 but defaults to WPA2-PSK (AES).
- Client isolation off, guest network off. The DoS protections (ICMP / UDP / TCP-SYN flood) are off out of the box.

OpenWrt, self-compiled:

- `OpenWrt 19.07.9 r11405-2a3558b0de` / LuCI `openwrt-19.07`, kernel `4.14.267`.
- Ships `wpad-basic`, so WPA2 and 802.11w / MFP are available, but there is no WPS and no WPA3 / SAE. The full `wpad` package does not fit the 4 MB flash alongside LuCI.
- First boot sets no root password, and the UI warns about it. Wireless is disabled until it is configured.
- Defaults to N at 20 MHz with no encryption set. MFP is offered but off by default.

## 1. OpenWrt build

The whole build is scripted in [`build/build.sh`](build/build.sh). In short:

```bash
git clone https://github.com/openwrt/openwrt --branch v19.07.9
cd openwrt
wget https://openwrt.org/_media/media/tplink/tl-wr841/19.07-wr841nv14-wr840nv62.zip
unzip 19.07-wr841nv14-wr840nv62.zip
git apply 19.07-wr841nv14-wr840nv6.2.patch
./scripts/feeds update -a && ./scripts/feeds install -a
# .config written by build.sh: TL-WR841N v14 target + LuCI, IPv6/PPPoE/ip6tables disabled
make defconfig
make -j$(nproc) HOSTCC="gcc-12" HOSTCXX="g++-12"
```

The `.config` targets `ramips/mt76x8`, device `tplink_tl-wr841n-v14`, with LuCI
(`luci-base`, `luci-mod-admin-full`, `uhttpd`) and `wpad-basic`. IPv6, PPPoE, `ip6tables`,
`opkg`, and signature checking are disabled to fit the 4 MB flash. The full list is in
`build.sh`.

The community build patch is included at
[`build/19.07-wr841nv14-wr840nv62.zip`](build/19.07-wr841nv14-wr840nv62.zip) (from the
OpenWrt wiki media, redistributable).

## 2. OEM firmware (reference only, not redistributed)

The OEM image is not included here. To reproduce the OEM-side work, download the official
vendor image `TL-WR841Nv14_US_0.9.1_4.19_up_boot[220816-rel43928].bin` from TP-Link's
support site. The web-GUI "factory" image carries a 512-byte TP-Link header (version 2.0
magic, device ID, partition descriptor) ahead of the payload. Strip it to get a
TFTP-flashable image:

```bash
dd if="TL-WR841Nv14_US_0.9.1_4.19_up_boot[220816-rel43928].bin" \
   of=tp_recovery.bin bs=512 skip=1
```

Verify the stripped image against the hashes in `integrity/HASHES.md`.

## 3. Firmware extraction and integrity

Two independent extraction methods were cross-verified byte for byte.

SPI, in-circuit: `flashrom -p ch341a_spi -c "EN25QH32B" -r` through a CH341A programmer and
a SOIC8 clip, read twice per state to confirm the read was repeatable.

UART root-shell raw-MTD read: from the root console, the raw flash partitions were read
directly off the device rather than copied from a mounted filesystem, then moved off over
TFTP (OEM) and Netcat (OpenWrt):

```bash
# from the device's /proc/mtd layout
cat /dev/mtd0 /dev/mtd1 /dev/mtd5 > /tmp/openwrt_full_4mb.bin
```

The hashes were compared over identical byte ranges taken from `/proc/mtd`, so the SPI
dump, the UART dump, and the build image line up. The exact `dd` ranges and values are in
`integrity/HASHES.md`.

## 4. Static analysis (EMBA)

Each image was run once through EMBA v2.0.5 (default-scan profile) and cross-checked with
Binwalk. The per-module text reports are in `static-analysis/OEM/` and
`static-analysis/OpenWrt/`. The large extracted-filesystem trees and binary dumps are left
out (see `EXCLUDED.md`).

The headline comparison, with the full detail in the reports and in Table III of the
report:

| Metric | OEM | OpenWrt |
|---|---|---|
| Kernel | Linux 2.6.36 | Linux 4.14.267 |
| SBOM components | 19 | 95 |
| Available exploits (Metasploit) | 143 (13) | 68 (6) |
| `strcpy` usages | 1145 | 20 |
| Binaries without NX | 82/83 | 50/120 |
| Baked credential cracked | Yes (root) | No |

The OEM root filesystem ships a hardcoded root-equivalent account in `/etc/passwd.bak`
(empty-salt MD5-crypt). In the EMBA reports here the hash value and the cracked plaintext
are redacted. Only the finding stays: a trivially weak hardcoded credential exists.

## 5. Wireless testing

Every run targeted only my own AP (`40:AE:30:93:56:6C`, `TP-Link_566C` / `OpenWrt`) and one
client I own, on the AP's default channel, at low power in short bursts.

WPS, OEM:

```bash
sudo wash   -i <mon-iface>                 # OEM advertised WPS 2.0
sudo reaver -i <mon-iface> -c 10 -b 40:AE:30:93:56:6C -vv
```

reaver tried PINs and hit AP rate-limiting / lockout after a few attempts. The PIN was not
recovered. OpenWrt's `wpad-basic` has no WPS surface at all. The `wash` output in
`wireless/` has the neighbor BSSIDs and SSIDs masked.

Deauthentication to handshake, both states:

```bash
sudo airodump-ng <mon-iface> --channel <ch> --bssid 40:AE:30:93:56:6C -w <state>
sudo aireplay-ng -0 1 -a 40:AE:30:93:56:6C -c <client> <mon-iface>
```

A single deauth burst produced a WPA2 handshake, recovered against a controlled one-entry
wordlist in both default states. The hardened 802.11w (MFP) run on OpenWrt resisted the
same capture. The per-run timing and packet counts are in the airodump CSVs
(`wireless/OEM/`, `wireless/OpenWrt/`).

The raw `.cap` handshake files and the recovered WPA key material are not published (see
`EXCLUDED.md`). The airodump CSV summaries are included and are scoped to my own BSSID.

## Integrity hashes (SHA-256)

A summary, with the full ranges and commands in
[`integrity/HASHES.md`](integrity/HASHES.md):

| Range | Confirms |
|---|---|
| OEM SPI full image (read 1 = read 2) | the OEM SPI read repeats |
| OpenWrt SPI full image (read 1 = read 2) | the OpenWrt SPI read repeats |
| OpenWrt read-only payload (128 K to 3392 K) | build image = both SPI reads = UART dump |
| OEM bootloader (first 128 K) | UART = both SPI reads |
| OEM payload vs. official update file (same range) | the SPI/UART dump matches the vendor image |
