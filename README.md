# sbx-vite-plus

[Vite+](https://viteplus.dev) mixin kit for [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (sbx).

Add the kit to a sandbox and `vp` works without setup. The kit allows the downloads `vp` needs.

## Use

```sh
sbx run claude --kit docker.io/azhukaudev/sbx-vite-plus:1.9.0
```

Tested with `claude`, `codex`, and `shell`. Needs `sbx` 0.45 or newer.

The kit does three things:

- It puts `vp`, `vpx`, `vpr`, `node`, `npm`, `npx`, `pnpm`, and `pnpx` on `PATH`. Vite+ manages all of them.
- It allows network access to `registry.npmjs.org` and `nodejs.org`.
- It adds a note to the agent's instructions to use `vp` instead of npm, pnpm, or yarn.

`vp dev` listens inside the sandbox. To open it on your machine, publish the port with `sbx port publish`.

The kit does not allow Yarn's registry or the GitHub hosts that `vp create github:…` templates need. Add those hosts with `sbx policy allow network` if you need them.

## Build locally

```sh
sbx kit validate ./kit
sbx create shell --name vp-test --kit ./kit .
sbx exec vp-test -- vp --version
sbx rm -f vp-test
```

## Publish

Once:

```sh
docker login
docker buildx create --name kit-builder --driver docker-container --bootstrap
```

Each release:

```sh
docker buildx build --builder kit-builder ./kit -f ./kit/sbx-vite-plus.yaml \
  --platform linux/amd64,linux/arm64 --provenance=mode=min --push \
  -t docker.io/azhukaudev/sbx-vite-plus:1.9.0 \
  -t docker.io/azhukaudev/sbx-vite-plus:latest
```

## Bump Vite+

1. Change `args.version.default` in [kit/sbx-vite-plus.yaml](kit/sbx-vite-plus.yaml).
2. Change the version in this README.
3. Build locally, then publish with the new tag.

To build another version without editing files, add `--build-arg version=<x.y.z>` and tag to match.

## License

[MIT](LICENSE)
