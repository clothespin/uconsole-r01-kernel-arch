# Changelog

## linux-uconsole-r01 7.3.5.r01.5-1, built 2026-11-28, from commit `57964de`

**Not tested on a card.** r01.4-2 ran on the board; this package differs from it in one device-tree comment and in the license texts it installs.

| sha256 of | package | image (256 MiB card) |
|---|---|---|
| `6354dc5d5a44b685d780d4e69d2367945b7276b4183162a28e72b8144e0fead` | `linux-uconsole-r01-7.3.5.r01.5-1-riscv64.pkg.tar.zst` (18 905 381 B) | `uConsole_R01_v1.3b.img` (268 435 456 B) |

Changes from r01.4-2:
- DTB `sun20i-d1-clockworkpi-uconsole`: a comment on the `sun4i-a10-pwm` node says the clock output is unused, rather than naming `spi2`. Measured: `d1-uc_board.dtb` and `sun20i-d1-clockworkpi-uconsole.dtb` differ in exactly that comment; the `-bt` tree and everything else is byte-identical.
- `LICENCE.broadcom_bcm43xx` and `LICENCE.cypress` are now the upstream texts as linux-firmware carries them (the previous copies were edited); the Broadcom Wi-Fi firmware is still not distributed.
- `ci/build.sh`: `SOURCE_DATE_EPOCH` from the last commit that changed the PKGBUILD's inputs (`git log --first-parent`); the pinned container image and archive day from `ci/build-env`; the package's sha256 printed at the end of the build.

Rebuild identity, 2026-11-28: CI (`57964de`) and the build host give the same package (`6354dc5d…0fead`).

The image also pins: `linux-uconsole-r01=7.3.5.r01.5-1` (`57964de`), `uconsole-r01-board=0.2-1` (`7964f5a`), `uconsole-r01-rootfs-arch=0.3-1` (`9b5e091`).

## linux-uconsole-r01 7.3.5.r01.4-2, built 2026-11-27, from commit `64c2618`

The first release to pass on the board from a fresh card. The image built from it passed the lab's acceptance script (38 rows, none failed).

| sha256 of | package | image (256 MiB card) |
|---|---|---|
| `eb1a684748e486456167d110b43588f95d50520593543e02f674350d10257673` | `linux-uconsole-r01-7.3.5.r01.4-2-riscv64.pkg.tar.zst` (18 905 599 B) | `uConsole_R01_v1.3b.img` (268 435 456 B) |

Changes from r01.4-1:
- `config/r01.config` (series `1498334`): `CONFIG_MMC_SUNXI=y` and the `CONFIG_MMC_SDHCI_SDMA` pair - the vendor config has these and nothing else. The kernel was the r01.4 source; the build only changes what the config makes of it.
- `packaging/firmware/`: the four files the kernel embeds get their provenance (`WHENCE`) and license texts (`LICENCE.cypress`, `LICENCE.broadcom_bcm43xx`, `LICENSE.wireless-regdb`); `prepare()` verifies `SHA256SUMS` and copies them into the tree for `CONFIG_EXTRA_FIRMWARE`; `package()` installs the texts to `/usr/share/licenses/linux-uconsole-r01/`. `NOTICE.md` names these files and their removal procedure.
- `ci/build.sh` and `ci/build-in-container.sh` (the container and the `SOURCE_DATE_EPOCH` logic came from the lab's `kernel-arch`), `ci/build-env` (digest of `archlinux:base-devel` `d19d368d…` and the archive day it ran against). With them, two builds of `64c2618` on the build host and one on CI give one package; before them, each build stamped its own start time (two CI builds, two hashes).
- `ci/toolchain.pin`: the toolchain as measured on the build host (GCC 16.2.1, binutils 2.47-4, makepkg 7.1.0). `ci/makepkg-riscv64.conf` now defaults `CROSS_COMPILE` to that compiler; before it defaulted to the vendor's prebuilt GCC 8.1.0, which fails on r01.1 (README, "What is proven") and is why r01.4-2 was built here at all.
- `ci/use-series.sh` and `ci.yml`'s `lint` now also guard `patches/PATCHES-REV` (commit pin + copies of `series`, `manifest.tsv`, `boot-config.fragment`) and `upstream-version`.
- `patches/PATCHES-REV` -> `1498334`; the three `patches/` copies come from that commit. `upstream-version` stays `7.3.5` - the series was cut from pristine 7.3.5 and applies cleanly to it (`README.md`, "What is proven").

r01.4-2 was built 2026-11-27 on the build host and installed in the lab board that same day. It is the kernel the lab card ran on 2026-11-27, and it is the package the image above carries.

## linux-uconsole-r01 7.3.5.r01.1-1, built 2026-11-22 on the build host

**Never ran on a card.** First build attempt of this series; it died in the compiler using the vendor GCC 8.1 toolchain (README, "What is proven").

| sha256 of | package |
|---|---|
| `86c2283370f0313c740f435a1e695e01b10ea94380b1774cbaf303b56403fc97` | `linux-uconsole-r01-7.3.5.r01.1-1-riscv64.pkg.tar.zst` (16 012 389 B) |

`packaging/PKGBUILD` (Arch `linux` + Arch Linux RISC-V's riscv64 hunks), `packaging/.SRCINFO`, `config/r01.config` (from the vendor image's running board), `ci/makepkg-riscv64.conf`, `patches/PATCHES-REV` (`624c0366…`) and the three `patches/` copies, `ci/use-series.sh` (commit pin + byte-identical copies of the series' `series`, `manifest.tsv`, `boot-config.fragment`), `ci/watch.yml` + `ci/watch-upstream.sh` + `upstream-version` (`7.3.5`), `ci/clean.sh`, `.gitignore`, `NOTICE.md`, `README.md`, `LICENSE` (MIT).
