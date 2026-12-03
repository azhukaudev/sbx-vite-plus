# sbx-vite-plus

[Vite+](https://viteplus.dev) mixin kit for [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (sbx).

Add it to any sandbox and `vp` is ready: no setup, no blocked downloads.

## Use

```sh
sbx run claude --kit docker.io/azhukaudev/sbx-vite-plus:1.9.0
```

Tested with `claude`, `codex`, and `shell`. Needs `sbx` 0.45 or newer.

What you get:

- `vp`, `vpx`, `vpr`, plus `node`, `npm`, `npx`, `pnpm`, `pnpx` on `PATH`, all managed by Vite+
- network access to `registry.npmjs.org` and `nodejs.org`
- a note in the agent's instructions to use `vp` instead of npm, pnpm, or yarn

`vp dev` listens inside the sandbox. To open it on your machine, publish the port with `sbx port publish`.

Yarn's registry and `vp create github:…` templates are not allowed by default. Add those hosts with `sbx policy allow network` if you need them.

## Build locally

```sh
sbx kit validate ./kit
sbx create shell --name vp-test --kit ./kit .
sbx exec vp-test -- vp --version
sbx rm -f vp-test
```

## Releases

Two GitHub Actions workflows do the releases:

- **Bump Vite+** runs daily. When npm has a newer `vite-plus`, it smoke-tests the kit with it and opens a PR that bumps the version here.
- **Release kit** runs when `kit/` changes on `main`. It smoke-tests, then pushes `<version>` and `latest` for `linux/amd64` and `linux/arm64`.

So a release is: merge the bump PR.

A published version tag never moves. A kit change that keeps the same Vite+ version is skipped by the workflow.

One-time setup:

- repo secret `DOCKERHUB_TOKEN`: a Docker Hub token for `azhukaudev` with Read & Write
- Settings → Actions → General → "Allow GitHub Actions to create and approve pull requests"

### By hand

```sh
docker login
docker buildx create --name kit-builder --driver docker-container --bootstrap
docker buildx build --builder kit-builder ./kit -f ./kit/sbx-vite-plus.yaml \
  --platform linux/amd64,linux/arm64 --provenance=mode=min --push \
  -t docker.io/azhukaudev/sbx-vite-plus:1.9.0 \
  -t docker.io/azhukaudev/sbx-vite-plus:latest
```

To build another Vite+ version without editing files, add `--build-arg version=<x.y.z>` and tag to match.

## License

[MIT](LICENSE)
