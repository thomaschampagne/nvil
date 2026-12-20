# Overridden from build-args.default.conf through CI & nvil.img.make.sh
ARG NVIL_FEDORA_BASE_VERSION=latest
ARG NVIL_USER="smith"
ARG NVIL_WORKSPACE_DIR="/home/${NVIL_USER}/workspace"

# OCI Args
ARG OCI_BASE_IMAGE=registry.fedoraproject.org/fedora-minimal:${NVIL_FEDORA_BASE_VERSION}
ARG OCI_BASE_IMAGE_URL=https://hub.docker.com/_/fedora
ARG OCI_TITLE=oci-nvil-image
ARG OCI_REPO_URL=https://github.com/thomaschampagne/nvil
ARG OCI_DESCRIPTION="A portable Fedora terminal-driven development forge"
ARG OCI_MAINTAINER="Thomas Champagne"

FROM ${OCI_BASE_IMAGE}

ARG OCI_BASE_IMAGE
ARG OCI_BASE_IMAGE_URL
ARG OCI_TITLE
ARG OCI_DESCRIPTION
ARG OCI_VERSION
ARG OCI_MAINTAINER
ARG OCI_REPO_URL
ARG OCI_BUILD_DATE
ARG NVIL_USER
ARG NVIL_WORKSPACE_DIR
ARG NVIL_FLAVOR="nvil-core"
ARG NVIL_GIT_USER_NAME="Smith Black"
ARG NVIL_GIT_USER_EMAIL="smith@nvil.dev"
# Can be overloaded at build w/ ARG or runtime with ENV with any theme from https://ohmyposh.dev/docs/themes
ARG NVIL_OMP_THEME="spaceship"

# Envs From Args build
# - Reinject images ARGS as ENVs for container runtime
# - Init timezone to Paris as default
# - Enable colors in container terminal
# - Emulate wayland w/ XDG_RUNTIME_DIR & WAYLAND_DISPLAY (tested only w/ podman@WSL2 at the moment)
ENV NVIL_USER=${NVIL_USER} \
  NVIL_WORKSPACE_DIR=${NVIL_WORKSPACE_DIR} \
  NVIL_GIT_USER_NAME=${NVIL_GIT_USER_NAME} \
  NVIL_GIT_USER_EMAIL=${NVIL_GIT_USER_EMAIL} \
  NVIL_DEFAULT_EDITOR="nvim" \
  NVIL_VERSION=${OCI_VERSION} \
  NVIL_FLAVOR=${NVIL_FLAVOR} \
  NVIL_OMP_THEME=${NVIL_OMP_THEME} \
  NVIL_SSH_ENABLED="true" \
  TZ="Europe/Paris" \
  TERM="xterm-256color" \
  COLORTERM="truecolor" \
  XDG_RUNTIME_DIR="/run/user/${NVIL_USER}" \
  WAYLAND_DISPLAY="wayland-0"

LABEL name=${NVIL_FLAVOR} \
  version=${OCI_VERSION} \
  maintainer=${OCI_MAINTAINER} \
  description=${OCI_DESCRIPTION} \
  url=${OCI_REPO_URL} \
  base-image=${OCI_BASE_IMAGE} \
  base-image-url=${OCI_BASE_IMAGE_URL} \
  org.opencontainers.image.name=${NVIL_FLAVOR} \
  org.opencontainers.image.title=${OCI_TITLE} \
  org.opencontainers.image.description=${OCI_DESCRIPTION} \
  org.opencontainers.image.version=${OCI_VERSION} \
  org.opencontainers.image.created=${OCI_BUILD_DATE} \
  org.opencontainers.image.authors=${OCI_MAINTAINER} \
  org.opencontainers.image.url=${OCI_REPO_URL} \
  org.opencontainers.image.base.name=${OCI_BASE_IMAGE} \
  org.opencontainers.image.base.url=${OCI_BASE_IMAGE_URL}

# Switch to setup workspace for init & config
WORKDIR /nvil

# ---- Core Init ---- 
COPY ./core/ ./core/
# GITHUB_TOKEN mounted as secret and exported: core.bootstrap.sh runs
# init/feats/required.install.sh which does many `mise use -g ...` calls
# hitting GitHub API - unauthenticated (60 req/hr) risks rate-limit failures.
RUN --mount=type=secret,id=GITHUB_TOKEN,required=true,mode=0444 \
  export GITHUB_TOKEN="$(cat /run/secrets/GITHUB_TOKEN)" && \
  export HOMEBREW_GITHUB_API_TOKEN="$GITHUB_TOKEN" && \
  echo "Creating NVIL image from ${OCI_BASE_IMAGE}..." && \
  # Run pre-bootstrap if present
  if [ -f ./core/pre.bootstrap.sh ]; then \
    bash ./core/pre.bootstrap.sh; \
  fi && \
  # And core system package to continue
  dnf install -y dos2unix tini && \
  # Run core bootstrap
  dos2unix ./core/core.bootstrap.sh && bash ./core/core.bootstrap.sh && \
  # Ensure proper rights on /nvil folder for user
  chown ${NVIL_USER}:${NVIL_USER} /nvil

# Switch to default workspace directory
WORKDIR ${NVIL_WORKSPACE_DIR}

# Force default user instead of root
USER ${NVIL_USER}

EXPOSE 2222

ENTRYPOINT ["/sbin/tini", "--", "/nvil/core/cmd/entrypoint.sh"]
