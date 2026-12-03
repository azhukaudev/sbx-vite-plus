# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
ARG VP_VERSION
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates libatomic1 \
 && rm -rf /var/lib/apt/lists/*

# Install as uid 1000 so the sandbox's `agent` user owns the tree: vp
# downloads Node.js and package managers into it on demand.
RUN useradd -m -u 1000 agent \
 && mkdir -p /opt/vite-plus \
 && chown agent:agent /opt/vite-plus
USER agent
RUN curl -fsSL https://vite.plus \
  | VP_VERSION="${VP_VERSION}" VP_HOME=/opt/vite-plus VP_NODE_MANAGER=yes CI=1 bash

USER root
# vp only finds a non-default root through VP_HOME, and a mixin cannot set
# the sandbox environment, so each command gets a wrapper that sets it.
RUN mkdir -p /out/opt /out/usr/local/bin \
 && cp -a /opt/vite-plus /out/opt/vite-plus \
 && for cmd in vp vpx vpr node npm npx pnpm pnpx; do \
      printf '#!/bin/sh\nexport VP_HOME=/opt/vite-plus\nexec /opt/vite-plus/bin/%s "$@"\n' "$cmd" \
        > "/out/usr/local/bin/$cmd" \
   && chmod 0755 "/out/usr/local/bin/$cmd"; \
    done

# The Node.js builds vp downloads link libatomic, which the sandbox base
# image does not ship.
RUN triplet="$(gcc -dumpmachine 2>/dev/null || dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || ls /usr/lib | grep -- '-linux-gnu$')" \
 && mkdir -p "/out/usr/lib/${triplet}" \
 && cp -a /usr/lib/"${triplet}"/libatomic.so.1* "/out/usr/lib/${triplet}/"

# The overlay: only what this kit adds, landing on any base.
FROM scratch
COPY --from=build /out /
