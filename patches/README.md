# `patches/` — the repo's only submodule

This directory becomes a git submodule pointing at `uconsole-r01-patches`, **pinned to a
`series-vN` tag** (edge E1, §3.2). It is the *only* submodule in this repo (§4.2).

R0 cannot create the submodule: there is no remote yet, and R0 creates repos with no remote
(`16-publish-wbs.md` R0). R1 creates the series; R2 adds the submodule here.

## State at R2a (2026-11-22)

Still a placeholder: `uconsole-r01-patches` has no remote and no `series-vN` tag, so there is
nothing to pin. What is here for the verification in the README is a plain copy of that repo at
commit `bddf0218efba88c2c7a8bc140a01674bcf44ac1a` (`series/series`, `series/0001..0019-*.patch`,
`ci/boot-config.fragment`). It is **not committed** — the patch files are ignored by `.gitignore`
(`*.patch`), which is also what keeps `lint` green — and it must not be committed: patch text
lives in the series repo, and the real fix is the submodule, not a copy.

To reproduce the run from scratch: copy that repo here (or `git submodule add` it once a tag
exists), then `cd packaging && makepkg --verifysource --config ../ci/makepkg-riscv64.conf`.

Rules that survive the placeholder:

- Patch text never lives in this repo outside the submodule (§2.2) — `lint` fails on a tracked
  `*.patch`/`*.diff` here, so a stray patch cannot hide.
- CI fails a release whose submodule is not at an exact tag, and fails if the sha256 of the pinned
  commit's tarball (what AUR will fetch) disagrees with what it built (§3.2, §3.5).
