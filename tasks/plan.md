# Plan: sbx-vite-plus — V1

Source spec: SPEC.md

Implements [SPEC.md](../SPEC.md).

## Components

1. `kit/sbx-vite-plus.dockerfile` — installs `vp` into a staging root, final stage `FROM scratch`.
2. `kit/sbx-vite-plus.yaml` — descriptor: `args.version`, `provides`, network policy, agent note.
3. `README.md` — use, publish, bump.

The Dockerfile comes first: every "Verify First" unknown in the spec is
about it. The descriptor depends on what the Dockerfile settles (paths,
allowed hosts). The README depends on both.

## Order

1. **Spike** — smallest kit that puts a working `vp` in a `shell` sandbox on
   the host arch. Settles unknowns 1 (PATH), 2 (uid 1000 write access),
   4 (agent-context version).
2. **Real project run** — run the `vp` commands in a Vite+ project inside the
   sandbox. Settles unknown 5 (allow-list) from `sbx policy log`.
3. **Multi-arch build** — build both platforms without pushing. Settles
   unknown 3 (emulation). Switch to the per-`TARGETARCH` download if the
   installer fails.
4. **README**.
5. **Publish** — ask first, then push `1.9.0` and `latest`, then verify the
   published ref. Settles unknown 6 (`sbx kit inspect`).

All sequential. Nothing worth running in parallel.

## Risks

| Risk | Mitigation |
|---|---|
| Mixin `ENV` does not reach the sandbox | Symlink into `/usr/local/bin`; export vars through an arg with `env:` if needed |
| `vp` root not writable by `agent` | `chown 1000:1000` the install root in the build stage |
| Installer fails under QEMU | Download the per-arch CLI package directly |
| sbx 0.55.0 rejects `agent-context@2` | Fall back to `@1`, or declare both as optional like the official `gh` example |
| More hosts needed than guessed | Add only hosts seen blocked in `sbx policy log`; ask before adding beyond npm/Node |
| Local build cannot export OCI | `BUILDX_BUILDER=kit-builder` or `SBX_KIT_BUILDER=sandbox` |

## Checkpoints

- After step 1: `sbx exec vp-test -- vp --version` prints `1.9.0` as `agent`.
- After step 2: spec success criteria 3–5 pass.
- After step 3: both platforms build clean.
- Before step 5: stop and ask the author.
- After step 5: spec success criteria 6–7 pass.

If a finding changes the design, update SPEC.md first, then the code.
