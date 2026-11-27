# Integrity hashes (SHA-256)

Every hash was taken over identical byte ranges, so the SPI dump, the UART raw-MTD dump,
and the build or vendor image can be compared directly. OEM firmware binaries are not
redistributed here. Reproduce them from the official vendor image (link below) and verify
against these values.

## Official OEM image

- File: `TL-WR841Nv14_US_0.9.1_4.19_up_boot[220816-rel43928].bin`
- Source: TP-Link's official support/download site for the TL-WR841N v14 (US).
- Strip the 512-byte web-GUI header to get the TFTP-flashable image:

```bash
dd if="TL-WR841Nv14_US_0.9.1_4.19_up_boot[220816-rel43928].bin" \
   of=tp_recovery.bin bs=512 skip=1
```

## Verified ranges

### OEM bootloader, first 128 KiB (UART dump = SPI dump)
```bash
dd if=uart-oem.bin        bs=1k count=128 | sha256sum
dd if=wr841n_dump1.bin    bs=1k count=128 | sha256sum
```
```
8300fce04456903a49d4669a0246f8a4f75445b81e4c77f324d5df1e9fa68420
```

### OEM ART / factory partition (offset 4032 KiB)
```bash
dd if=uart-oem.bin        bs=1k skip=4032 | sha256sum
dd if=wr841n_dump1.bin    bs=1k skip=4032 | sha256sum
```
```
151a5a19b2f9f5b00c3db90c79bf790feca191b0656efdf698aea06a66071d78
```

### OEM payload vs. official update file (same byte range)
The SPI dump and the UART dump each match the official vendor image over the main payload
range:
```bash
# vendor update file (header offset 66048)
dd if="TL-WR841Nv14_US_0.9.1_4.19_up_boot[220816-rel43928].bin" \
   iflag=skip_bytes,count_bytes skip=66048 count=3984884 | sha256sum
# SPI / UART dumps (flash offset 65536)
dd if=wr841n_dump1.bin iflag=skip_bytes,count_bytes skip=65536 count=3984884 | sha256sum
dd if=uart-oem.bin     iflag=skip_bytes,count_bytes skip=65536 count=3984884 | sha256sum
```
```
36391e3af8709c888ebf3cacbf7724d82cb29124aee3185dcf53adced46c135e
```

### OpenWrt read-only payload (128 KiB to 3392 KiB), build image = SPI = UART
Derived from the device's own `/proc/mtd` layout (boot 64 K, header 64 K, firmware 3968 K,
rootfs_data 640 K, so the read-only payload is 3264 K starting at 128 K):
```bash
SKIP=128; PAYLOAD=3264     # KiB
dd if=openwrt-...-tftp-recovery.bin bs=1K skip=$SKIP count=$PAYLOAD | sha256sum
dd if=wr841n_OPENWRT_dump1.bin      bs=1K skip=$SKIP count=$PAYLOAD | sha256sum
dd if=uart-openwrt.bin              bs=1K skip=$SKIP count=$PAYLOAD | sha256sum
```
```
ecb38eaf8f90b46e08303a890cce128b3abbacbf6cccddc766db2a15deb71200
```

### Full-image repeatability (read 1 = read 2)
Each state's SPI flash was read twice, and the two reads were byte-identical:

| Image | SHA-256 (abbreviated, as reported) |
|---|---|
| OEM SPI full image | `99c6df … 2577e` |
| OpenWrt SPI full image | `552ad8 … dd8f5` |

The full-image values are reproducible from your own SPI reads with
`sha256sum wr841n_dump1.bin wr841n_dump2.bin`. Only the abbreviated forms are reproduced
here to match the report.
