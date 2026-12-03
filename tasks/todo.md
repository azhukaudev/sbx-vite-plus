# Tasks: sbx-vite-plus — V1

- [x] 1. Spike: `vp` works in a shell sandbox
  - Acceptance: descriptor validates; `vp --version` prints `1.9.0` as user `agent`; `vp` can write its data dir; the agent note shows up in the agent's instruction file
  - Verify: `sbx kit validate ./kit`; `sbx run shell --name vp-test --kit ./kit`; `sbx exec vp-test -- vp --version`
  - Files: `kit/sbx-vite-plus.yaml`, `kit/sbx-vite-plus.dockerfile`

- [x] 2. Real project run and allow-list
  - Acceptance: in a fresh Vite+ project inside the sandbox, `vp install`, `vp check`, `vp test`, `vp build` pass and `vp dev` starts and listens; nothing from `vp` is blocked
  - Verify: run the commands with `sbx exec`; read `sbx policy log`
  - Files: `kit/sbx-vite-plus.yaml` (hosts), `kit/sbx-vite-plus.dockerfile` (if fixes needed)

- [x] 3. Multi-arch build, no push
  - Acceptance: `linux/amd64` and `linux/arm64` both build; `--build-arg version=<other>` changes the installed version
  - Verify: `docker buildx build --builder kit-builder ./kit -f ./kit/sbx-vite-plus.yaml --platform linux/amd64,linux/arm64 --output type=cacheonly`
  - Files: `kit/sbx-vite-plus.dockerfile`

- [x] 4. README
  - Acceptance: shows how to use, publish, and bump the version; commands match SPEC.md
  - Verify: read it; every command in it was run in tasks 1–3
  - Files: `README.md`

- [x] 5. Publish (ask the author first)
  - Acceptance: `1.9.0` and `latest` on Docker Hub for both platforms; descriptor readable from the published ref; kit works without the local dir
  - Verify: `sbx kit inspect docker.io/azhukaudev/sbx-vite-plus:1.9.0`; `sbx run shell --name vp-pub --kit docker.io/azhukaudev/sbx-vite-plus:1.9.0`; `sbx exec vp-pub -- vp --version`
  - Files: none
