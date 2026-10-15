#!/usr/bin/env bash
# Verify the image signature against the committed public key.
# --insecure-ignore-tlog is required because the signature was never uploaded
# to Rekor (see scripts/sign.sh). Lab only: in CI use keyless + Rekor.
#
# usage: scripts/verify.sh [image-ref]   (default: localhost:5001/hardening-journey:dev)
set -euo pipefail

IMAGE="${1:-${REGISTRY:-localhost:5001}/hardening-journey:${TAG:-dev}}"
PUB="${COSIGN_PUB:-cosign.pub}"

DIGEST="$(docker buildx imagetools inspect "$IMAGE" --format '{{ .Manifest.Digest }}')"
REF="${IMAGE%:*}@${DIGEST}"

echo "verifying ${REF}"
cosign verify \
  --key "$PUB" \
  --insecure-ignore-tlog \
  --allow-http-registry \
  "$REF" | jq '.[0].critical'
