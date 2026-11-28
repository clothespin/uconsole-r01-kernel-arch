# uconsole-r01-kernel-arch

Arch packaging for the uConsole R-01 kernel: how Arch turns the distro-independent patch series into
the `linux-uconsole-r01` package. Created in WBS **R0** (`16-publish-wbs.md`) from the repo topology
design **`design-repos.md` §2.2/§4.2** — that design is the source of every rule below, and it is the
authority if this README and it disagree.

**State, 2026-11-28: CI builds the package, and a CI-built package has passed on the board.**
`build.yml` runs on every push to `main`: the series from `uconsole-r01-patches` at the commit
`patches/PATCHES-REV` names, then `makepkg` in `archlinux:base-devel` with Arch's
`riscv64-linux-gnu-gcc` 16.2.1 (`ci/use-series.sh`, `ci/build-in-container.sh`). Its first green
run took 43 minutes on GitHub's 2-core runner and produced `linux-uconsole-r01 7.3.5.r01.4-2`: 326
files, 140 modules, both uconsole DTBs. That package, in an image built from the other
repositories, booted on the lab board from a fresh card and passed the lab's acceptance script,
38 rows, none failed, including the 4G cycle (lab notes, not published). The package that had run
on the board before was a build-host build of the same version compiled by the vendor's GCC 8.1.0
(its kernel names `C-SKY RISCV Tools V1.8.4 B20200702`).

**Reproducible.** The same commits give the same package, byte for byte, wherever they are built:
`ci/build.sh` dates the build by the last commit that changed its inputs (`SOURCE_DATE_EPOCH`, which
the PKGBUILD turns into the kernel's build timestamp) and builds in the image and against the day of
Arch's archive that `ci/build-env` pins. From commit `64c2618` on 2026-11-28, four builds on three
machines - two on the build host, this repository's CI, and `uconsole-r01-image`'s pipeline -
gave one package, `eb1a6847…`. Before, each build stamped its start time, and two CI builds of
the same commits gave two hashes. To check a package:

```
ci/use-series.sh <uconsole-r01-patches at patches/PATCHES-REV>
ci/build.sh                      # the package's hash is printed at the end
```

A package built before `ci/build.sh` existed rebuilds with its own date in the environment
(`SOURCE_DATE_EPOCH` = the `builddate` in its `.PKGINFO`).

"What is proven" below is the transcript of the first build, of r01.1, on 2026-11-22; its figures
(210 modules, the defconfig base) are that build's.

## What is proven (run on 2026-11-22, on the build host, from `packaging/`)

All four commands used `--config ../ci/makepkg-riscv64.conf` (CARCH=riscv64, CHOST=riscv64-unknown-linux-gnu,
CROSS_COMPILE=the project's prebuilt tree). The series was read from a plain copy of
`uconsole-r01-patches` at commit `624c0366fd6aaec3d7012a8ca89c6ba9f63a62a9` placed at `patches/`,
because the submodule R1 creates does not exist yet (see "What is not proven").

1. `makepkg --verifysource` — the tarball is the release the series was cut against:

```
==> Making package: linux-uconsole-r01 7.3.5.r01.1-1 (Sun Nov 22 22:57:18 2026)
==> Retrieving sources...
  -> Found linux-7.3.5.tar.xz
==> Validating source files with sha256sums...
    linux-7.3.5.tar.xz ... Passed
```

   The tarball was already in `SRCDEST` (mtime 2026-11-19), so this run verified the digest instead
   of downloading it; `8f293f8…f0990` is the digest the patches repo pins in
   `compat/upstream-versions.txt`.

2. `makepkg -C -o` (clean `$srcdir`, extract, `prepare()` only — 18 s) — the 19-patch series
   applies to the pristine release in order, the config merges and every fragment symbol survives
   `olddefconfig`, and the kernel's version string is the D6 one:

```
==> Removing existing $srcdir/ directory...
==> Extracting sources...
  -> Extracting linux-7.3.5.tar.xz with bsdtar
==> Starting prepare()...
Setting version...
  -> Applying 0001-riscv-emulate-fence-tso-when-ztso-is-not-advertised.patch
  [... 0002–0018 elided ...]
  -> Applying 0019-riscv-dts-allwinner-uconsole-add-a-bluetooth-enabled-variant.patch
  -> 19 patches applied
Setting config...
Using arch/riscv/configs/defconfig as base
Merging .../patches/ci/boot-config.fragment
Value of CONFIG_PHY_SUN4I_USB is redefined by fragment ...:
Previous value: CONFIG_PHY_SUN4I_USB=m
New value: CONFIG_PHY_SUN4I_USB=y
#
# configuration written to .config
#
Prepared linux-uconsole-r01 version 7.3.5-r01.1
==> Sources are ready.
```

   The run touched 27 distinct paths, which is the delta the patches repo measures, left no
   `.rej`/`.orig` behind, and the two DTS files the board needs are in the tree
   (`arch/riscv/boot/dts/allwinner/sun20i-d1-clockworkpi-uconsole{,-bt}.dts`); 7291-line `.config`,
   `CONFIG_PHY_SUN4I_USB=y` and `CONFIG_MMC_SUNXI=y` as the fragment asks. The `-o` run also
   showed that `-c` (lowercase, clean *after* a build) does not make a `-o` run repeatable — see
   "How far it got" below.

3. `makepkg -e --noprepare` (reuse the prepared tree, 326-line log) — the build starts and, with
   the **config's default toolchain**, dies in the compiler after 111 `CC` lines:

```
arch/riscv/kvm/vcpu.c:649:2: error: implicit declaration of function 'get_cpu_vector_context'; did you mean 'get_cpu_device'? [-Werror=implicit-function-declaration]
arch/riscv/kvm/vcpu.c:653:2: error: implicit declaration of function 'put_cpu_vector_context'; did you mean 'put_io_context'? [-Werror=implicit-function-declaration]
arch/riscv/kvm/vcpu.c:825:3: error: implicit declaration of function '__kvm_riscv_vector_restore'; did you mean '__kvm_riscv_fp_d_restore'? [-Werror=implicit-function-declaration]
cc1: some warnings being treated as errors
make[4]: *** [scripts/Makefile.build:290: arch/riscv/kvm/vcpu.o] Error 1
==> ERROR: A failure occurred in build().
    Aborting...
```

4. One-object discriminator for that failure — the same object compiles with the host's cross
   compiler, so the tree and the series are not the problem, the GCC 8.1 prebuilt toolchain is
   (`docs/09-mainline-bringup.md:19` records the same conclusion):

```
$ make ARCH=riscv CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- arch/riscv/kvm/vcpu.o
  CC [M]  arch/riscv/kvm/vcpu.o
$ file arch/riscv/kvm/vcpu.o
arch/riscv/kvm/vcpu.o: ELF 64-bit LSB relocatable, UCB RISC-V, RVC, soft-float ABI, version 1 (SYSV), not stripped
```

`.SRCINFO` was generated with `makepkg --printsrcinfo` from the same PKGBUILD and is committed.

5. `CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- makepkg -C --config ../ci/makepkg-riscv64.conf` - the
   build completes and `package()` runs (2 m 47 s wall, 32 m 31 s user on 16 jobs):

```
==> Tidying install...
  -> Removing doc files...
==> Creating package "linux-uconsole-r01"...
  -> Generating .PKGINFO file...
  -> Compressing package...
==> Finished making: linux-uconsole-r01 7.3.5.r01.1-1 (Sun Nov 22 23:07:56 2026)
```

   Artifact: `linux-uconsole-r01-7.3.5.r01.1-1-riscv64.pkg.tar.zst`, 16 012 389 bytes, sha256
   `86c2283370f0313c740f435a1e695e01b10ea94380b1774cbaf303b56403fc97`. Contents checked by listing
   the archive: `usr/lib/modules/7.3.5-r01.1/vmlinuz` (gzip, 9 839 416 B), 67 `.dtb`, 210 `.ko`,
   and both board trees
   (`dtb/allwinner/sun20i-d1-clockworkpi-uconsole{,-bt}.dtb`). The compiler is pinned in
   `ci/toolchain.pin`.

## How far it got, and how to continue

The build stopped inside `arch/riscv/kvm`; no `Image`, no module, no `pkg.tar.zst` was produced.
To continue from a clean tree with the toolchain that passes step 4:

```
cd packaging
CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- makepkg -C --config ../ci/makepkg-riscv64.conf
```

`-C` is not decoration. `prepare()` is not idempotent against a reused `$srcdir`, and that was
measured: a second `makepkg -c -o` on the tree the first one left aborted in `prepare()`.

```
Setting version...
The next patch would create the file Documentation/devicetree/bindings/sound/allwinner,sun20i-d1-codec-analog.yaml,
which already exists!  Skipping patch.
1 out of 1 hunk ignored
==> ERROR: A failure occurred in prepare().
    Aborting...
```

`-c` (lowercase) cleans *after* a successful build, which `-o` never reaches, so it cannot help a
`-o` run; `-C` (`--cleanbuild`) removes the tree first. The 155 MiB tarball has to be in `SRCDEST`
(`$HOME/.cache/uconsole-r01/kernel-src` by default) or `--verifysource` will download it.

## What is not proven

- **One board.** A CI-built package has run on the lab board (above); no other uConsole has run
  any build of it.
- **Reproducible across days only while the pinned environment can be fetched.** `ci/build-env`
  names an image digest on Docker Hub and a day of archive.archlinux.org; a rebuild needs both.
- **The `patches/` submodule does not exist.** R1 delivered the series as a local repo with no remote
  and no `series-vN` tag, so `packaging/PKGBUILD` reads the series from `patches/series` and
  `patches/ci/boot-config.fragment` and the directory is still the R0 placeholder plus a
  hand-placed copy for the run above. Pinning to a tag (edge E1) and `pin` in CI are R1/R2 work.
- **`ci/toolchain.pin` exists but is hand-written.** It records GCC 16.2.1 (20260810), binutils
  2.47-4 and makepkg 7.1.0 as measured on the build host; `scripts/pin-toolchain.sh`, which the file
  names, does not exist yet, so regenerating it is manual. `ci/makepkg-riscv64.conf` defaults
  `CROSS_COMPILE` to that compiler since 2026-11-28. Before, it defaulted to the vendor's prebuilt
  GCC 8.1 in the lab tree, which failed on r01.1 (step 4 above) but did build r01.4: the package
  that ran on the board until 2026-11-28 is that build.
- **D13's "no modules" is not met by this config.** The gate fragment keeps `CONFIG_DRM=m`, so
  `drm` and `drm_sun4i` are modules and `/usr/lib/modules/<version>/kernel` will exist. Whether the
  shipped config should set `CONFIG_DRM=y` (making `DRM_SUN4I=y` possible, and the module tree empty)
  is a decision nobody has taken; it is not taken here.
- **`packaging/uconsole-r01.install` is not created.** Arch's `linux` has no install scriptlet and
  mkinitcpio ships its own hooks; adding one would be inventing policy. §4.2 lists it, so the
  deviation is recorded rather than silently dropped.
- **`config/arch-config` is not created.** The shipped base here is `arch/riscv/configs/defconfig`
  plus the patches repo's fragment, because that is the pair the series was verified against.
  §4.2's "Arch config heritage" is a different (and heavier) starting point; it is not adopted.
- **`provides=()` from Arch's package** (`KSMBD-MODULE`, `NTSYNC-MODULE`, `WIREGUARD-MODULE`, …) is
  not copied: each is a claim about which symbol is a module in *our* config and can only be
  asserted once a `.config` from a finished build exists.

## The PKGBUILD

Derived from Arch's `linux` 7.3.5.arch1 packaging
(`https://gitlab.archlinux.org/archlinux/packaging/packages/linux`) plus the RISC-V overlay Arch
Linux RISC-V applies to it. **There is no separate riscv64 `linux` PKGBUILD to start from**: in
`felixonmars/archriscv-packages` the `linux/` directory holds only `riscv64.patch` and
`riscv64.config-patch`, which patch Arch's PKGBUILD — and they leave `arch=(x86_64)` alone, so their
riscv64 build passes CARCH by other means. The riscv-specific hunks carried here are
`DTC_FLAGS="-@" all` (DT overlays need the symbols), `dtbs_install` into
`/usr/lib/modules/<version>/dtb`, and `riscv64) karch=riscv` for the headers path (kept even though
this package ships no `-headers` split).

| step | what it does |
|---|---|
| `source` | the pristine 7.3.5 tarball, sha256 measured by the patches repo (`compat/upstream-versions.txt`). Arch's `linux-v7.3.5-arch1.patch.zst` is **not** applied — the series is verified against the pristine release, and `pkgver` follows D6 rather than Arch's `.arch1`. No `.sign`/`validpgpkeys`: signature checking needs a keyring the build host does not have, and that is a recorded gap, not a claim. |
| `prepare()` | walks `patches/series/series` in order and `patch -Np1` each; merges `arch/riscv/configs/defconfig` with `patches/ci/boot-config.fragment` (`scripts/kconfig/merge_config.sh -m`), runs `olddefconfig`, then asserts every fragment symbol still holds its value — `olddefconfig` drops a symbol whose dependency is unmet, and a silently dropped driver is a build that proves nothing; finally writes `localversion-r01` so `make kernelrelease` is `7.3.5-r01.1`. |
| `build()` | `make ARCH=riscv CROSS_COMPILE=... DTC_FLAGS="-@" all`. |
| `package()` | one package, no split: `vmlinuz` and `pkgbase` in `/usr/lib/modules/<version>/`, `modules_install` with `DEPMOD=/doesnt/exist` (as Arch does), `dtbs_install` into the same module directory, build/source links removed. |

`ci/makepkg-riscv64.conf` is the cross configuration. `makepkg --config` replaces
`/etc/makepkg.conf` outright, so that file is complete rather than a fragment; it keeps the build
tree and the tarball out of the repo (`$HOME/.cache/uconsole-r01/…`) and turns colour off so logs
are quotable.

**Open dependency for R4:** the kernel installs to `/usr/lib/modules/<version>/vmlinuz`, the layout
the riscv64 package uses. The image repo's `boot.cmd` has to load that path (the lab's current
`boot.scr` loads `vmlinuz-*-raw` from `/boot`). Nothing here decides which of the two moves.

## CI: what has run

| file | job | status |
|---|---|---|
| `ci.yml` | `lint` (§2.6 forbidden paths, §2.2 no patch text) | runs on every push since 2026-11-28, green |
| | `pin`, `release` | still disabled (`if: ${{ false }}`), TODO names the work; `pin` needs a `series-vN` tag |
| `build.yml` | the build, through `ci/build.sh`: the series from `uconsole-r01-patches` with a read-only deploy key, `makepkg` in the pinned container cross-compiling with `riscv64-linux-gnu-gcc`, then fails unless `vmlinuz` and both uconsole DTBs are in the archive; uploads the package | runs on every push to `main` that changes more than Markdown, since 2026-11-28, green: 31-43 min on GitHub's 2-core runner |
| `watch.yml` | `schedule` + `workflow_dispatch`: compare kernel.org `latest_stable` with `upstream-version`, open one issue per new version, then dispatch `build.yml` | **unproven**: written in R2a, never executed |

The container tag is not digest-pinned (§5.5 wants `ci/toolchain.pin`): the compiler is whatever
Arch ships the day of the build, and the build prints which. `watch.yml` has not met a runner. The D4 tripwire in `watch.yml` (a separate issue if Arch's
`linux-firmware-broadcom` ever ships the two Broadcom files) is a comment with a TODO, not code.

## What this repo owns (§2.2)

| path | what it is |
|---|---|
| `packaging/PKGBUILD`, `packaging/.SRCINFO` | the package; `.SRCINFO` generated by `makepkg --printsrcinfo` |
| `packaging/PKGBUILD.aur`, `packaging/.SRCINFO.aur` | generated at release time only (§3.5); AUR cannot carry a submodule |
| `ci/makepkg-riscv64.conf` | the cross `makepkg` configuration |
| `ci/build.sh`, `ci/watch-upstream.sh`, `ci/make-aur-pkgbuild.sh`, `ci/toolchain.pin` | planned in §4.2; `build.yml`/`watch.yml` carry the logic today, `toolchain.pin` is still missing |
| `patches/` | **the only submodule** → `uconsole-r01-patches`, pinned to a `series-vN` tag (edge E1); still the R0 placeholder |
| `config/`, `dts/` | intended owners of the config delta and the DTS (§4.2); neither is populated — the DTS come from the series, the config fragment from the patches repo |
| `upstream-version` | one line, `7.3.5`: the pristine kernel release the series applies to |

## What this repo must never contain (§2.2, enforced by `lint`)

- Patch text — the series is the `patches/` submodule; a second copy of any patch is a bug.
- The vendor kernel or any of its artefacts: `vmlinuz-stock*`, `uc_board.dtb`, `backup.bin*`, GRUB
  configs, `Image-5.4*`, any `*.ko`. The kernel *package* is built here; a kernel *image of the
  vendor's* is not.
- Rootfs files, firmware blobs, partition layout, credentials.
- Anything on the cross-cutting forbidden list (§2.6): `pkg/`, `ref/`, `harvest/`,
  `vmlinuz-stock*|uc_board.dtb|backup\.bin*|grub\.cfg|extlinux\.conf`, `Image-5\.4*|linux-5\.4*|\.ko$|lib/modules/`,
  `ML-TRIED|ML-OK`.

This is why the packaging directory is `packaging/` and not `pkg/`: `pkg/` is the lab's name for the
vendor patch set (§2.6), and `pkg/` is also what `makepkg` calls its build directory — so
`.gitignore` covers it as well.

## Layout (§4.2, depth 2)

```
patches/    placeholder; becomes the git submodule pinned to series-vN (R2, edge E1)
config/     empty: the config base is arch/riscv/configs/defconfig + the patches fragment
dts/        empty: the DTS come from the series, they are not re-authored here
packaging/  PKGBUILD, .SRCINFO, PKGBUILD.aur (generated), .SRCINFO.aur (generated)
ci/         makepkg-riscv64.conf (build.sh, watch-upstream.sh, make-aur-pkgbuild.sh, toolchain.pin pending)
```

## Version (D6, §3.4)

`<upstream-kernel-version>-r01.<n>` — one upstream number, inherited, never invented. Git tag
`v7.3.5-r01.1`; Arch `pkgver=7.3.5.r01.1` with `pkgrel=1` (Arch forbids `-` in `pkgver`), and the
kernel's own `make kernelrelease` says `7.3.5-r01.1` so the tag, the package and
`/usr/lib/modules/<version>` all agree. `<n>` in `_r01rel` increments on any change to the series,
the config fragment or the DTS. A packaging-only change (a dependency, a scriptlet) is `pkgrel+1`
and nothing else.

## Licence — inherited, never invented (D5)

`LICENSE` in this repo is a pointer, not a licence. See it for the inheritance table and for where the
upstream texts live. Do not add a licence of your own choosing: D5 forbids it, and the audit
(`audit-licence.md` row 1) records that no licence decision for our own files has been taken yet.
