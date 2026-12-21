ARG NVIL_FULL_IMAGE=nvil-full:latest
FROM ${NVIL_FULL_IMAGE}

ARG NVIL_FLAVOR="nvil-next"

LABEL name=${NVIL_FLAVOR} \
  org.opencontainers.image.name=${NVIL_FLAVOR}
ENV NVIL_FLAVOR=${NVIL_FLAVOR}

# Incremental layer on top of nvil-full: only the features under test go here.
# Once validated, move them into flavors/full.Dockerfile and drop this file's entries.
# ================================ START - CHOOSE YOUR FEATURES BELOW  ================================ #

# ================================ END - CHOOSE YOUR FEATURES ABOVE ================================ #

# Bulk apply feats
RUN --mount=type=secret,id=GITHUB_TOKEN,required=true,mode=0444 \
  export GITHUB_TOKEN="$(cat /run/secrets/GITHUB_TOKEN)" && \
  export HOMEBREW_GITHUB_API_TOKEN="$GITHUB_TOKEN" && \
  tree /nvil/.tmp/ && \
  bash /nvil/core/utils/feats.install.sh --features-folder /nvil/.tmp
