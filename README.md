# sbx-vite-plus

[Vite+](https://viteplus.dev) mixin kit for [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (sbx).

Add the kit to a sandbox and `vp` works without setup. The kit allows the downloads `vp` needs.

## Use

```sh
sbx run claude --kit docker.io/azhukaudev/sbx-vite-plus:1.10.0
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

## Releases

Two GitHub Actions workflows do the releases:

- **Bump Vite+** runs daily. When npm has a newer `vite-plus`, it smoke-tests the kit with it and opens a PR that bumps the version here.
- **Release kit** runs when `kit/` changes on `main`. It smoke-tests, then pushes `<version>` and `latest` for `linux/amd64` and `linux/arm64`.

To release, merge the bump PR.

The release workflow never moves a published version tag. It skips a kit change that keeps the same Vite+ version.

To run the workflows in your own fork, set up three things once:

- In `.github/workflows/release.yml`, change `IMAGE` and the login `username` to your Docker Hub account.
- Add a repo secret named `DOCKERHUB_TOKEN`. Its value is a Docker Hub access token for that account with Read & Write access.
- In the repo settings, open Actions, then General, and turn on "Allow GitHub Actions to create and approve pull requests".

### By hand

```sh
docker login
docker buildx create --name kit-builder --driver docker-container --bootstrap
docker buildx build --builder kit-builder ./kit -f ./kit/sbx-vite-plus.yaml \
  --platform linux/amd64,linux/arm64 --provenance=mode=min --push \
  -t docker.io/<account>/sbx-vite-plus:1.10.0 \
  -t docker.io/<account>/sbx-vite-plus:latest
```

To build another Vite+ version without editing files, add `--build-arg version=<x.y.z>` and use the same version in the tag.

## License

[MIT](LICENSE)
