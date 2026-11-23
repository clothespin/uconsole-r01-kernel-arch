# Changelog — uconsole-r01-kernel-arch

## 7.3.5.r01.1-1 (2026-11-22)

First package this repo produced. Built from the pristine 7.3.5 tarball plus the 19-patch series with
`riscv64-linux-gnu-gcc` 16.2.1: `linux-uconsole-r01-7.3.5.r01.1-1-riscv64.pkg.tar.zst`, 16 012 389
bytes, sha256 `86c22833...b56403fc97`, containing `vmlinuz`, 67 DTBs (two for this board) and 210
modules. Not installed, not booted, not tagged, not pushed: a nameable artifact is not a release.

The build needed `CROSS_COMPILE` to point at the distribution cross toolchain. The prebuilt GCC 8.1
the riscv config patch assumes cannot compile `arch/riscv/kvm/vcpu.c` (measured, and pinned in
`ci/toolchain.pin`).


Format: one section per git tag, newest first. The tag is the version (`v7.3.5-r01.2`, D6); the
section says what changed against the previous tag and cites the evidence for it.

## Unreleased

- R2a: `packaging/PKGBUILD` (+ generated `.SRCINFO`) for `linux-uconsole-r01` 7.3.5.r01.1-1, derived
  from Arch's `linux` 7.3.5.arch1 packaging plus the RISC-V overlay of `archriscv-packages`, applying
  the 19-patch series from `patches/series/series` to the pristine tarball and merging
  `patches/ci/boot-config.fragment`. Cross configuration in `ci/makepkg-riscv64.conf`. `build.yml`
  and `watch.yml` got bodies (never run — no runner). Evidence: `makepkg --verifysource` → tarball
  `Passed`; `makepkg -c -o` → 19 patches applied, 27 paths touched, config merged, kernelrelease
  `7.3.5-r01.1`; `makepkg -e --noprepare` → build stopped in `arch/riscv/kvm/vcpu.c` after 111
  objects with the GCC 8.1 prebuilt toolchain, and the same object compiles with the host's
  `riscv64-linux-gnu-gcc` 16.2.1. **No package was built.**
- R0 skeleton: layout, README, `LICENSE` inheritance pointer, `.gitignore`, `ci.yml` (`lint` only)
  and `watch.yml` (disabled). No packaging exists yet; the first real entry is R2's.
