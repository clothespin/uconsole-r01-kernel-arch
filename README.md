# uconsole-r01-kernel-arch

Arch packaging for the uConsole R-01 kernel: how Arch turns the distro-independent patch series into
the `linux-uconsole-r01` package. Created in WBS **R0** (`16-publish-wbs.md`) from the repo topology
design **`design-repos.md` §4.2** — that design is the source of every rule below, and it is the
authority if this README and it disagree.

**R0 state: skeleton.** No packaging, config, DTS or CI body exists yet. Directories whose real
contents are content (not structure) hold `.gitkeep` only; the file names they must receive are in
the layout table. `patches/` is a placeholder because it becomes the repo's single git submodule.

## What this repo owns (§2.2)

| path | what it is |
|---|---|
| `packaging/PKGBUILD` | derived from Arch's `linux` packaging (source URL recorded in §2.2: `https://gitlab.archlinux.org/archlinux/packaging/packages/linux`, HTTP 200 on 2026-11-23) |
| `packaging/uconsole-r01.install` | install scriptlet |
| `packaging/PKGBUILD.aur`, `packaging/.SRCINFO.aur` | generated at release time only (§3.5); AUR cannot carry a submodule |
| `config/arch-config`, `config/r01.fragment` | the config delta against Arch's config heritage |
| `dts/` | `Makefile`, `sun20i-d1-uconsole.dts`, `sun20i-d1-uconsole.dtsi` — permitted because a DTS is a factual hardware description (D4) |
| `ci/build.sh`, `ci/watch-upstream.sh`, `ci/make-aur-pkgbuild.sh`, `ci/toolchain.pin` | build, watcher and AUR-generation scripts; `toolchain.pin` holds the riscv64 toolchain URL + sha256 (§5.5) |
| `patches/` | **the only submodule** → `uconsole-r01-patches`, pinned to a `series-vN` tag (edge E1) |
| `upstream-version` | one line, currently `7.3.5`: the pristine kernel release the series applies to |
| package name / split | `linux-uconsole-r01`, `pkgver=7.3.5.r01.2`-style per D6 |

## What this repo must never contain (§2.2, enforced by `lint`)

- Patch text — the series is the `patches/` submodule; a second copy of any patch is a bug.
- The vendor kernel or any of its artefacts: `vmlinuz-stock*`, `uc_board.dtb`, `backup.bin*`, GRUB
  configs, `Image-5.4*`, any `*.ko`.
- Rootfs files, firmware blobs, partition layout, credentials.
- Anything on the cross-cutting forbidden list (§2.6), which applies identically to all five repos:
  `pkg/`, `ref/`, `harvest/`, `vmlinuz-stock*|uc_board.dtb|backup\.bin*|grub\.cfg|extlinux\.conf`,
  `Image-5\.4*|linux-5\.4*|\.ko$|lib/modules/`, `ML-TRIED|ML-OK`.

This is why the packaging directory is `packaging/` and not `pkg/`: `pkg/` is the lab's name for the
vendor patch set (§2.6), and `pkg/` is also what `makepkg` calls its build directory — so `.gitignore`
covers it as well.

## Layout (§4.2, depth 2)

```
patches/    placeholder; becomes the git submodule pinned to series-vN (R2, edge E1)
config/     arch-config, r01.fragment
dts/        Makefile, sun20i-d1-uconsole.dts, sun20i-d1-uconsole.dtsi
packaging/  PKGBUILD, PKGBUILD.aur (generated), .SRCINFO.aur, uconsole-r01.install
ci/         build.sh, watch-upstream.sh, make-aur-pkgbuild.sh, toolchain.pin
```

## Version (D6, §3.4)

`<upstream-kernel-version>-r01.<n>` — one upstream number, inherited, never invented. Git tag
`v7.3.5-r01.2`; Arch `pkgver=7.3.5.r01.2` with `pkgrel=1` (Arch forbids `-` in `pkgver`). `<n>`
increments on any change to the series, the config fragment or the DTS. A packaging-only change (a
dependency, a scriptlet) is `pkgrel+1` and nothing else.

## CI: what it proves today

`ci.yml` runs exactly one job with a body, `lint`: it fails on any tracked path matching §2.6 and on
any tracked `*.patch`/`*.diff` (§2.2). Nothing else is claimed.

`pin`, `build` and `release` in `ci.yml`, and `watch` in `watch.yml` (§5.2, §5.3), are present as
**disabled** jobs (`if: ${{ false }}`) with the work named in a TODO. Enabling them is R2's job. They
are disabled rather than stubbed-green because a green run must mean the job's stated assertion and
nothing more (§5.1 rule 2, §5.6).

When R2 finishes, a green run will prove: *the pinned series builds a RISC-V kernel package with this
repo's config and DTS, and installs no modules.* It will still not prove that it boots (§5.6).

## Licence — inherited, never invented (D5)

`LICENSE` in this repo is a pointer, not a licence. See it for the inheritance table and for where the
upstream texts live. Do not add a licence of your own choosing: D5 forbids it, and the audit
(`audit-licence.md` row 1) records that no licence decision for our own files has been taken yet.
