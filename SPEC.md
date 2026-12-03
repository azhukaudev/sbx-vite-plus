# Spec: sbx-vite-plus — V1

## Objective

A Docker Sandboxes **v3 mixin kit** named `sbx-vite-plus`. Added to any sbx
sandbox with `--kit`, it:

1. puts the Vite+ CLI (`vp`) on `PATH`, ready to use,
2. allows the network hosts `vp` needs to download packages and Node.js,
3. tells the agent to use `vp` instead of `npm` / `pnpm` / `yarn`.

**User:** the author first. Published publicly on Docker Hub as
`docker.io/azhukaudev/sbx-vite-plus`, so anyone can use it.

**Why:** setting up Vite+ by hand in every sandbox is annoying.

## Tech Stack

| Piece | Choice |
|---|---|
| Kit format | Docker Sandbox Kit spec v3 (`# syntax=docker/sandbox-kit:3`, `schemaVersion: "3"`, `kind: mixin`) |
| Authoring form | Companion pair: `sbx-vite-plus.yaml` + `sbx-vite-plus.dockerfile` |
| Vite+ | Pinned, `1.9.0` today. Installed with the official installer (`curl -fsSL https://vite.plus \| VP_VERSION=<v> VP_HOME=<dir> bash`) |
| Build | `docker buildx` with a `docker-container` builder |
| Platforms | `linux/amd64`, `linux/arm64` (glibc) |
| Runtime | `sbx` ≥ 0.45 (developed against 0.55.0) |

## Commands

One-time builder setup:

```sh
docker buildx create --name kit-builder --driver docker-container --bootstrap
```

Validate the descriptor:

```sh
sbx kit validate ./kit
```

Local test (no push):

```sh
sbx create shell --name vp-test --kit ./kit .
sbx exec vp-test -- vp --version
sbx policy log vp-test
sbx rm -f vp-test
```

Publish (manual, by hand):

```sh
docker login
docker buildx build --builder kit-builder ./kit -f ./kit/sbx-vite-plus.yaml \
  --platform linux/amd64,linux/arm64 --provenance=mode=min --push \
  -t docker.io/azhukaudev/sbx-vite-plus:1.9.0 \
  -t docker.io/azhukaudev/sbx-vite-plus:latest
```

Build another Vite+ version (kit-arg name, not the Dockerfile ARG name):

```sh
docker buildx build ... --build-arg version=1.10.0 \
  -t docker.io/azhukaudev/sbx-vite-plus:1.10.0 ...
```

Check the published kit:

```sh
sbx kit inspect docker.io/azhukaudev/sbx-vite-plus:1.9.0
```

Use it:

```sh
sbx run claude --kit docker.io/azhukaudev/sbx-vite-plus:1.9.0
```

## Project Structure

```
kit/
  sbx-vite-plus.yaml        → descriptor: args, provides, capabilities, agent note
  sbx-vite-plus.dockerfile  → recipe: installs vp, final stage FROM scratch
README.md                   → what it is, how to use, how to publish, how to bump
SPEC.md                     → this file
LICENSE
```

No test directory. Checks are the commands above, plus
`.github/scripts/smoke-test.sh`, which CI runs before every bump PR and push.

## Code Style

Descriptor: `lowerCamelCase` keys, comments only where a choice is not
obvious, one version source (`args.version`).

```yaml
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Vite+
description: The Vite+ toolchain (vp) for any sandbox
sourceUrl: https://github.com/azhukaudev/sbx-vite-plus
licenses: [MIT]

args:
  version:
    default: "1.9.0"
    pattern: '^[0-9]+\.[0-9]+\.[0-9]+$'
    description: Vite+ release to install
    buildArg: VP_VERSION

provides: ["vite-plus@${{ kit.args.version }}"]

capabilities:
  - type: com.docker.sandbox/network-policy@2
    config:
      runtime:
        allow:
          - registry.npmjs.org
          - nodejs.org

  - type: com.docker.sandbox/agent-context@2
    config:
      delivery: inline
      content: |
        `vp` is on PATH. Use it instead of npm, pnpm, or yarn:
        `vp install`, `vp dev`, `vp check`, `vp test`, `vp build`.

dockerfile: sbx-vite-plus.dockerfile
```

Dockerfile: build stage installs into a staging root; the final stage is
`FROM scratch` + `COPY --from=build /out /`, so the mixin carries only its
own files. Every version is pinned (base image tag, Vite+ version).

## Testing Strategy

No unit tests. Three manual levels, in order:

1. **Static:** `sbx kit validate ./kit` passes.
2. **Local sandbox:** `sbx run shell --kit ./kit`, then `vp --version` prints
   the pinned version as user `agent`.
3. **Real project:** in a Vite+ project with `sbx run claude --kit ...`,
   run `vp install`, `vp check`, `vp test`, `vp build`, `vp dev`. Then
   `sbx policy log` shows no blocked request caused by `vp`.

Levels 2 and 3 run on the host arch (arm64). amd64 is checked by a
successful multi-platform build plus `sbx kit inspect`.

## Boundaries

- **Always:** pin versions; keep `args.version` default, image tag, and
  README in sync; run levels 1–2 before any push; add only hosts seen
  blocked in `sbx policy log`.
- **Ask first:** any `--push` to Docker Hub by hand (public, hard to undo;
  the release workflow pushes only new version tags, after a merged PR); adding
  a capability beyond network policy and agent context; adding allowed
  hosts beyond the npm registry and Node.js downloads; committing.
- **Never:** wildcard network allow (`*`); credentials or tokens in the
  kit; `sbx kit pack` / `sbx kit push` (v1/v2 only); moving or deleting a
  published version tag.

## Success Criteria

1. `sbx kit validate ./kit` exits 0.
2. `sbx run shell --name vp-test --kit ./kit` starts, and
   `sbx exec vp-test -- vp --version` reports `1.9.0`.
3. In a Vite+ project, `vp install`, `vp check`, `vp test`, `vp build` all
   pass with no extra setup, and `vp dev` starts and listens inside the
   sandbox.
4. `sbx policy log` shows nothing blocked for those commands.
5. The agent's instruction file mentions the Vite+ note.
6. `docker.io/azhukaudev/sbx-vite-plus:1.9.0` and `:latest` exist for
   `linux/amd64` and `linux/arm64`, and `sbx kit inspect` reads the
   descriptor from the published ref.
7. `sbx run claude --kit docker.io/azhukaudev/sbx-vite-plus:1.9.0` works
   from a clean machine state (no local kit dir).
8. README shows: use, publish, bump the version.

## Assumptions

1. "`vp dev` works" means it starts and listens **inside** the sandbox.
   Reaching it from the host (`sbx port`) is the user's job.
2. The kit lives in `kit/`, not the repo root.
3. Source repo is `github.com/azhukaudev/sbx-vite-plus` (used in
   `sourceUrl`).
4. Only npm is supported as a registry. Yarn's registry and GitHub
   template hosts (`vp create`) are not allowed by default.
5. Sandboxes are glibc Linux. No musl/Alpine support.

## Findings (settled during the build)

1. **`PATH`.** A mixin cannot set the sandbox environment, and `vp` only
   finds a non-default root through `VP_HOME`. So `vp` lives in
   `/opt/vite-plus` and each command (`vp`, `vpx`, `vpr`, `node`, `npm`,
   `npx`, `pnpm`, `pnpx`) is a small wrapper in `/usr/local/bin` that sets
   `VP_HOME` and execs the real shim. The `shell`, `claude`, and `codex`
   images ship no Node.js, so nothing is shadowed there; other agents
   were not checked.
2. **Write access.** The installer runs as uid 1000 in the build stage, so
   `agent` owns `/opt/vite-plus` and on-demand downloads work.
3. **Cross-build.** The official installer works under emulation; no
   per-arch fallback needed.
4. **Agent note.** sbx 0.55.0 accepts `agent-context@2` with `delivery`.
   The note uses `delivery: inline`: it is three lines and the agent should
   see it before it reaches for npm. The runtime adds the heading.
5. **Allow-list.** The sandbox is default-deny. `registry.npmjs.org` and
   `nodejs.org` are enough for `vp create vite:application`, `install`,
   `check`, `test`, `build`, and `dev`.
6. **libatomic.** The Node.js builds `vp` downloads need `libatomic.so.1`,
   which the sandbox base image lacks. The kit ships it.
7. **Validation.** `sbx kit validate --offline` cannot build a v3 source
   kit; run it without `--offline`.

## Release Automation (added after V1)

- `.github/workflows/bump.yml` — daily; opens a PR when npm has a newer
  `vite-plus`, after `.github/scripts/smoke-test.sh` passes with it.
- `.github/workflows/release.yml` — on `kit/**` changes on `main`; smoke
  test, then push `<version>` and `latest`. Skips when the version tag is
  already published, so a published tag never moves.
- A person still reviews and merges every bump PR.

## Out of Scope (Deferred)

- Project template — the kit is a tool, not a starter.
- Extra tools — only `vp` and what it brings.
- Kit signing — not needed for personal use.
- v2 kit support — v3 only.
- Yarn and `vp create` template hosts — add when actually needed.
- musl/Alpine sandboxes — Vite+ support there is experimental.

## Open Questions

None. Assumptions 1 and 3 were confirmed by the author on 2026-12-03.
