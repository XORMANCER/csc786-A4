# What is left out or redacted

This bundle is meant to let someone retrace the evaluation without redistributing vendor
binaries or exposing recovered secrets. The items below are left out or masked on purpose.

## Left out (not uploaded)

| Item | Why |
|---|---|
| OEM firmware binaries: `wr841n_dump1/2.bin`, `uart-oem.bin`, the vendor `..._up_boot[...].bin`, and the stripped `tp_recovery.bin` | Proprietary TP-Link firmware is not redistributed. Reproduce it from the official vendor download and verify against `integrity/HASHES.md`. |
| Extracted OEM filesystem trees (`*.extracted/`, `squashfs-root/`) | They hold unpacked proprietary OEM code. |
| The self-compiled OpenWrt image (`openwrt-...-tftp-recovery.bin`) and the OpenWrt SPI/UART dumps | Fully reproducible from `build/build.sh`, verifiable against `integrity/HASHES.md`. Left out to keep the repo lean. |
| Raw wireless captures (`*.cap`) | A `.cap` holds the WPA 4-way handshake, which allows offline recovery of the PSK. The airodump CSV summaries (timing, packet counts) are here instead. |
| Bulky EMBA artifacts: `f17_cve_bin_tool.txt`, `s26_kernel_vuln_verifier.txt`, the HTML reports, the JSON/CSV logs, the SBOM blobs, the `firmware/` extraction dir | Multi-MB machine output. The per-module `.txt` reports are here and are enough to read the findings. The full EMBA output is reproducible with EMBA v2.0.5 (default profile). |

## Redacted (present but masked)

| Item | Where | How |
|---|---|---|
| The OEM hardcoded credential: the MD5-crypt hash and its cracked plaintext | `static-analysis/OEM/s108_*`, `s109_*` | Hash value set to `$1$$[REDACTED]`, cracked plaintext set to `[REDACTED]`. The finding stays: a trivially weak hardcoded root account in `/etc/passwd.bak`. |
| Recovered WPA key material (PMK/PTK/EAPOL) | not published | The result (handshake recovered: yes or no) is in the CSVs and the report. The key bytes are not. |
| Device and network credentials from the field notes (admin password, WPS PIN) | not published | Kept out of the notes entirely. |
| Incidental neighbor BSSIDs and SSIDs | `wireless/wash-scan.txt` | Every network other than my own AP (`40:AE:30:93:56:6C`) is masked. |

All active testing targeted only my own device and BSSID in an isolated setup. No
third-party network was attacked.
