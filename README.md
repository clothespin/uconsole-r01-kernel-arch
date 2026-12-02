# uconsole-r01-kernel-arch

Arch packaging for the uConsole R-01 kernel: how Arch turns the distro-independent patch series
into the `linux-uconsole-r01` package.

**State, 2026-11-28: CI builds the package, and a CI-built package has passed on the board.**
`build.yml` runs on every push to `main`: the series from `uconsole-r01-patches` at the commit
`patches/PATCHES-REV` names, then `makepkg` in `archlinux:base-devel` with Arch's
`riscv64-linux-gnu-gcc` 16.2.1 (`ci/use-series.sh`, `ci/build-in-container.sh`). Its first green
run took 43 minutes on GitHub's 2-core runner and produced `linux-uconsole-r01 7.3.5.r01.4-2`: 326
files, 140 modules, both uconsole DTBs. That package, in an image built from the other repositories,
booted on the lab board from a fresh card and passed the lab's acceptance script, 38 rows, none
failed, including the 4G cycle. The package that had run on the board before was a build-host build of the same
version compiled by the vendor's GCC 8.1.0 (its kernel names `C-SKY RISCV Tools V1.8.4 B20200702`).
7.3.5.r01.5-1 differs from r01.4-2 in one device-tree comment and in the license texts it installs
(`CHANGELOG.md`); it has not been on the board.

**Reproducible.** The same commits give the same package, byte for byte, wherever they are built:
`ci/build.sh` dates the build by the last commit that changed its inputs, Markdown excepted (`SOURCE_DATE_EPOCH`, which
the PKGBUILD turns into the kernel's build timestamp) and builds in the image and against the day of
Arch's archive that `ci/build-env` pins. From commit `64c2618` on 2026-11-28, four builds on three
machines - two on the build host, this repository's CI, and `uconsole-r01-image-arch`'s pipeline - gave
one package, `eb1a6847…`; 7.3.5.r01.5-1, from commit `57964de`, came out of CI and the build host
the same: `6354dc5d…0fead`; and from `f7a2b4e`, after which Markdown no longer counts as an input,
CI and the build host gave `7665c598…2204`, the same kernel with a later build date; from `03ab033`
(download retries in the build), the build host gave `899b645a…d52c`. Before, each
build stamped its start time, and two CI builds of the
same commits gave two hashes. To check a package:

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
which is what `ci/use-series.sh` does today.

1. `makepkg --verifysource` - the tarball is the release the series was cut against:

```
==> Making package: linux-uconsole-r01 7.3.5.r01.1-1 (Sun Nov 22 22:57:18 2026)
==> Retrieving sources...
  -> Found linux-7.3.5.tar.xz
==> Validating source files with sha256sums...
    linux-7.3.5.tar.xz ... Passed
```

The tarball was already in `SRCDEST` (mtime 2026-11-19), so this run verified the digest instead of
downloading it; `8f293f8…f0990` is the digest the patches repo pins in `compat/upstream-versions.txt`.

2. `makepkg -C -o` (clean `$srcdir`, extract, `prepare()` only - 18 s) - the 19-patch series applies
   to the pristine release in order, the config merges and every fragment symbol survives
   `olddefconfig`, and the kernel's version string is the one "Version" below defines:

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

The run touched 27 distinct paths, which is the delta the patches repo measures, left no `.rej`/`.orig`
behind, and the two DTS files the board needs are in the tree (`arch/riscv/boot/dts/allwinner/sun20i-d1-clockworkpi-uconsole{,-bt}.dts`); 7291-line
`.config`, `CONFIG_PHY_SUN4I_USB=y` and `CONFIG_MMC_SUNXI=y` as the fragment asks. The `-o` run also showed
that `-c` (lowercase, clean *after* a build) does not make a `-o` run repeatable - see "Building by hand"
below.

3. `makepkg -e --noprepare` (reuse the prepared tree, 326-line log) - the build starts and, with the **config's default toolchain**, dies in the compiler after 111 `CC` lines:

```
arch/riscv/kvm/vcpu.c:649:2: error: implicit declaration of function 'get_cpu_vector_context'; did you mean 'get_cpu_device'? [-Werror=implicit-function-declaration]
arch/riscv/kvm/vcpu.c:653:2: error: implicit declaration of function 'put_cpu_vector_context'; did you mean 'put_io_context'? [-Werror=implicit-function-declaration]
arch/riscv/kvm/vcpu.c:825:3: error: implicit declaration of function '__kvm_riscv_vector_restore'; did you mean '__kvm_riscv_fp_d_restore'? [-Werror=implicit-function-declaration]
cc1: some warnings being treated as errors
make[4]: *** [scripts/Makefile.build:290: arch/riscv/kvm/vcpu.o] Error 1
==> ERROR: A failure occurred in build().
    Aborting...
```

4. One-object discriminator for that failure - the same object compiles with the host's cross compiler, so the tree and the series are not the problem, the GCC 8.1 prebuilt toolchain is:

```
$ make ARCH=riscv CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- arch/riscv/kvm/vcpu.o
  CC [M]  arch/riscv/kvm/vcpu.o
$ file arch/riscv/kvm/vcpu.o
arch/riscv/kvm/vcpu.o: ELF 64-bit LSB relocatable, UCB RISC-V, RVC, soft-float ABI, version 1 (SYSV), not stripped
```

`.SRCINFO` was generated with `makepkg --printsrcinfo` from the same PKGBUILD and is committed.

5. `CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- makepkg -C --config ../ci/makepkg-riscv64.conf` - the build
   completes and `package()` runs (2 m 47 s wall, 32 m 31 s user on 16 jobs):

```
==> Tidying install...
  -> Removing doc files...
==> Creating package "linux-uconsole-r01"...
  -> Generating .PKGINFO file...
  -> Compressing package...
==> Finished making: linux-uconsole-r01 7.3.5.r01.1-1 (Sun Nov 22 23:07:56 2026)
```

Artifact: `linux-uconsole-r01-7.3.5.r01.1-1-riscv64.pkg.tar.zst`, 16 012 389 bytes, sha256
`86c2283370f0313c740f435a1e695e01b10ea94380b1774cbaf303b56403fc97`. Contents checked by listing the archive: `usr/lib/modules/7.3.5-r01.1/vmlinuz` (gzip, 9 839 416 B), 67 `.dtb`, 210 `.ko`, and both board trees (`dtb/allwinner/sun20i-d1-clockworkpi-uconsole{,-bt}.dtb`). The compiler is pinned in `ci/toolchain.pin`.

## Building by hand

Without the container, from a checkout of `uconsole-r01-patches` at `patches/PATCHES-REV`:

```
ci/use-series.sh <that checkout>
cd packaging
makepkg -C --config ../ci/makepkg-riscv64.conf    # CROSS_COMPILE defaults to Arch's riscv64-linux-gnu-
```

Such a package works, but it is not CI's byte for byte: `ci/build.sh` adds the pinned container and
the commit's date.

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

`-c` (lowercase) cleans *after* a successful build, which `-o` never reaches, so it cannot help a `-o` run; `-C` (`--cleanbuild`) removes the tree first. The 155 MiB tarball has to be in `SRCDEST`
(`$HOME/.cache/uconsole-r01/kernel-src` by default) or `--verifysource` will download it.

## What is not proven

- **One board.** A CI-built package has run on the lab board (above); no other uConsole has run any build of it.
- **Reproducible across days only while the pinned environment can be fetched.** `ci/build-env` names an image digest on Docker Hub and a day of archive.archlinux.org; a rebuild needs both.
- **The series is pinned by commit, not by tag.** `patches/PATCHES-REV` names a commit of `uconsole-r01-patches`, and `ci/use-series.sh` refuses a checkout at any other commit or with different copies of the three shared files (`patches/README.md`). No `series-vN` tag exists, and `ci.yml`'s `pin` job, which is to check one, is still disabled.
- **`ci/toolchain.pin` exists but is hand-written.** It records GCC 16.2.1 (20260810), binutils 2.47-4 and makepkg 7.1.0 as measured on the build host; `scripts/pin-toolchain.sh`, which the file names, does not exist yet, so regenerating it is manual. `ci/makepkg-riscv64.conf` defaults `CROSS_COMPILE` to that compiler since 2026-11-28. Before, it defaulted to the vendor's prebuilt GCC 8.1 in the lab tree, which failed on r01.1 (step 4 above) but did build r01.4: the package that ran on the board until 2026-11-28 is that build.
- **Modules are built.** `config/r01.config` sets `CONFIG_DRM=y` and `CONFIG_DRM_SUN4I=y` but keeps 141 symbols at `=m` (the r01.4-2 package carried 140 modules), so `/usr/lib/modules/<version>/kernel` exists. Whether the kernel should be module-free is a decision nobody has taken; it is not taken here.
- **No install scriptlet.** Arch's `linux` has none and mkinitcpio ships its own hooks; adding one would be inventing policy.
- **The configuration is the lab's, not Arch's.** `config/r01.config` is the configuration that ran on the lab board, copied rather than derived from Arch's `linux` config, which is a different and heavier starting point.
- **`provides=()` from Arch's package** (`KSMBD-MODULE`, `NTSYNC-MODULE`, `WIREGUARD-MODULE`, …) is not copied: each is a claim about which symbol is a module in *our* config and can only be asserted once a `.config` from a finished build exists.

## The PKGBUILD

Derived from Arch's `linux` 7.3.5.arch1 packaging (`https://gitlab.archlinux.org/archlinux/packaging/packages/linux`) plus the RISC-V overlay Arch Linux RISC-V applies to it. **There is no separate riscv64 `linux` PKGBUILD to start from**: in `felixonmars/archriscv-packages` the `linux/` directory holds only `riscv64.patch` and `riscv64.config-patch`, which patch Arch's PKGBUILD - and they leave `arch=(x86_64)` alone, so their riscv64 build passes CARCH by other means. The riscv-specific hunks carried here are `DTC_FLAGS="-@" all` (DT overlays need the symbols), `dtbs_install` into `/usr/lib/modules/<version>/dtb`, and `riscv64) karch=riscv` for the headers path (kept even though this package ships no `-headers` split).

| step | what it does |
|---|---|
| `source` | the pristine 7.3.5 tarball, sha256 measured by the patches repo (`compat/upstream-versions.txt`). Arch's `linux-v7.3.5-arch1.patch.zst` is **not** applied - the series is verified against the pristine release, and `pkgver` follows "Version" below rather than Arch's `.arch1`. No `.sign`/`validpgpkeys`: signature checking needs a keyring the build host does not have, and that is a recorded gap, not a claim. |
| `prepare()` | walks `patches/series/series` in order and `patch -Np1` each; copies `config/r01.config`, runs `olddefconfig`, then fails if a symbol that config builds in is no longer built in - `olddefconfig` drops a symbol whose dependency is unmet, and a silently dropped driver is a build that proves nothing; checks `packaging/firmware/` against its `SHA256SUMS` and copies it into the tree for `CONFIG_EXTRA_FIRMWARE`; writes `localversion-r01` so `make kernelrelease` is `7.3.5-r01.<n>`. |
| `build()` | `make ARCH=riscv CROSS_COMPILE=... DTC_FLAGS="-@" all`. |
| `package()` | one package, no split: the raw `Image` as `vmlinuz` (this board's u-boot `booti` does not decompress), `pkgbase` and the `config` in `/usr/lib/modules/<version>/`, `modules_install` with `DEPMOD=/doesnt/exist` (as Arch does), `dtbs_install` into the same module directory, the embedded firmware's license texts in `/usr/share/licenses/linux-uconsole-r01/`, build/source links removed. |

`ci/makepkg-riscv64.conf` is the cross configuration. `makepkg --config` replaces `/etc/makepkg.conf` outright, so that file is complete rather than a fragment; it keeps the build tree and the tarball out of the repo (`$HOME/.cache/uconsole-r01/…`) and turns color off so logs are quotable.

The kernel installs to `/usr/lib/modules/<version>/vmlinuz`, the layout the riscv64 package uses;
`uconsole-r01-image-arch` takes it from there for the card's boot partition.

## CI: what has run

| file | job | status |
|---|---|---|
| `ci.yml` | `lint` (forbidden paths, no patch text) | runs on every push since 2026-11-28, green |
| | `pin` | still disabled (`if: ${{ false }}`), TODO names the work; it needs a `series-vN` tag |
| | `release` | on a `v<upstream>-r01.<n>` tag: a GitHub **pre-release** with the package that run built and its sha256, after checking that the tag names the kernel inside it (since 2026-12-02; the AUR files are still a TODO) |
| `build.yml` | the build, through `ci/build.sh`: the series from `uconsole-r01-patches` with a read-only deploy key, `makepkg` in the pinned container cross-compiling with `riscv64-linux-gnu-gcc`, then fails unless `vmlinuz` and both uconsole DTBs are in the archive; uploads the package | runs on every push to `main` that changes more than Markdown, since 2026-11-28, green: 31-43 min on GitHub's 2-core runner |
| `watch.yml` | `schedule`, `workflow_dispatch`, and a push that changes `upstream-version`: close every open "rebase onto V" issue whose V `upstream-version` has reached, compare kernel.org `latest_stable` with `upstream-version`, open one issue per new version (making its two labels if they are missing); no build is dispatched (below) | daily since 2026-11-28; every run to 2026-12-01 failed at `gh issue create` because the labels did not exist (2026-12-02: the job makes them, and finds an earlier issue by its exact title in the issue list rather than through search, whose index lagged and let a second run open a duplicate) |

The build runs in the container image `ci/build-env` pins by digest, moved to the day of Arch's archive it names, so the compiler is the one that day's archive carries; the build prints which.
**The rebase is automatic.** The nightly of `uconsole-r01-rootfs-arch` runs `tools/bump-upstream.sh` when kernel.org's latest stable release is newer than `upstream-version`: it accepts the tarball only with a good signature from a key `tools/kernel-org-signers` names, writes `upstream-version`, the PKGBUILD's sha256 and `.SRCINFO` (`makepkg --printsrcinfo`'s), restarts the r01 counter at 1 and commits. The nightly then builds the package, a card image with it, `verify-image.sh` and a QEMU boot, and only if all of that passes pushes the commit and the tag `v<release>-r01.1`, which `release` above turns into a pre-release. A rebase whose series does not apply or whose kernel does not build or boot is not pushed: `watch.yml`'s issue stays open for a human. The same script works by hand.

`watch.yml` used to dispatch `build.yml` after opening the issue, meaning to try the series on the new release. It could not: the PKGBUILD reads `upstream-version`, so that build is the pinned release again, and the job had no `actions: write` to dispatch it with. That step is gone until `build.yml` takes the upstream version as an input. The Broadcom-firmware tripwire in `watch.yml` (a separate issue if Arch's `linux-firmware-broadcom` ever ships the two Broadcom files) is a comment with a TODO, not code.

## What this repo owns

| path | what it is |
|---|---|
| `packaging/PKGBUILD`, `packaging/.SRCINFO` | the package; `.SRCINFO` generated by `makepkg --printsrcinfo` |
| `packaging/firmware/` | the files the kernel embeds that are not the kernel's, their `SHA256SUMS`, `WHENCE` and license texts (`NOTICE.md`) |
| `config/r01.config` | the kernel configuration |
| `ci/build.sh`, `ci/build-in-container.sh`, `ci/build-env` | the reproducible build: the commit's date, the pinned container and archive day |
| `ci/use-series.sh`, `ci/makepkg-riscv64.conf`, `ci/toolchain.pin` | puts the series in place; the cross `makepkg` configuration; the compiler as measured |
| `patches/` | which commit of `uconsole-r01-patches` is built, and copies of three of its files (`patches/README.md`) |
| `upstream-version` | one line, `7.3.5`: the pristine kernel release the series applies to |
| `tools/bump-upstream.sh`, `tools/kernel-org-signers` | the move to a new upstream release (a signed tarball, one commit), and whose signatures it accepts. In `tools/`, not `ci/`: `ci/` is a build input, and a file added there re-dates the package |
| `ci/make-aur-pkgbuild.sh`, `packaging/PKGBUILD.aur` | planned, not written |

## What this repo must never contain (enforced by `lint`)

- Patch text - the series lives in `uconsole-r01-patches`; `ci/use-series.sh` copies it in for a build, `.gitignore` ignores `*.patch` and `lint` fails on a tracked one.
- The vendor kernel or any of its artefacts: `vmlinuz-stock*`, `uc_board.dtb`, `backup.bin*`, GRUB configs, `Image-5.4*`, any `*.ko`. The kernel *package* is built here; a kernel *image of the vendor's* is not.
- Rootfs files, partition layout, credentials. The binaries here are `packaging/firmware/`'s, which the kernel embeds (`NOTICE.md`).
- Anything on the cross-cutting forbidden list: `pkg/`, `ref/`, `harvest/`, `vmlinuz-stock*|uc_board.dtb|backup\.bin*|grub\.cfg|extlinux\.conf`, `Image-5\.4*|linux-5\.4*|\.ko$|lib/modules/`, `ML-TRIED|ML-OK`.

This is why the packaging directory is `packaging/` and not `pkg/`: `pkg/` is the lab's name for the vendor patch set, and `pkg/` is also what `makepkg` calls its build directory - so `.gitignore` covers it as well.

## Layout (depth 2)

```
packaging/  PKGBUILD, .SRCINFO, firmware/ (what the kernel embeds, with WHENCE and license texts)
config/     r01.config: the kernel configuration
ci/         build.sh, build-in-container.sh, build-env, use-series.sh, makepkg-riscv64.conf, toolchain.pin
patches/    PATCHES-REV and the series' shared files; ci/use-series.sh copies the patches in
dts/        empty: the DTS come from the series, they are not re-authored here
```

## Version

`<upstream-kernel-version>-r01.<n>` - one upstream number, inherited, never invented. Arch
`pkgver=7.3.5.r01.5` with `pkgrel=1` (Arch forbids `-` in `pkgver`), and the kernel's own
`make kernelrelease` says `7.3.5-r01.5`, so the package and `/usr/lib/modules/<version>` agree; a
release tag would be `v7.3.5-r01.5` (none was made for 7.3.5). `<n>` in `_r01rel` increments on any change to the series, the config fragment or the DTS, and starts again at 1 with a new upstream release (as `pkgrel` does). A packaging-only change (a dependency, a scriptlet) is `pkgrel+1` and nothing else. Tags are pushed by the nightly's rebase and published as pre-releases; a release is promoted after the hardware acceptance tests, not by CI.

## License

MIT (`LICENSE`) for this repository's own files. The kernel it packages is GPL-2.0-only, the
PKGBUILD derives from Arch's packaging, and the files in `packaging/firmware/` keep their own terms:
`NOTICE.md` says which is which.
