# `patches/` — the repo's only submodule

This directory becomes a git submodule pointing at `uconsole-r01-patches`, **pinned to a
`series-vN` tag** (edge E1, §3.2). It is the *only* submodule in this repo (§4.2).

R0 cannot create the submodule: there is no remote yet, and R0 creates repos with no remote
(`16-publish-wbs.md` R0). R1 creates the series; R2 adds the submodule here.

Rules that survive the placeholder:

- Patch text never lives in this repo outside the submodule (§2.2) — `lint` fails on a tracked
  `*.patch`/`*.diff` here, so a stray patch cannot hide.
- CI fails a release whose submodule is not at an exact tag, and fails if the sha256 of the pinned
  commit's tarball (what AUR will fetch) disagrees with what it built (§3.2, §3.5).
