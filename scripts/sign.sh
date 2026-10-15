#!/usr/bin/env bash
# Sign the pushed image BY DIGEST with a local cosign keypair.
# Nothing is uploaded to the public Rekor transparency log: cosign v3 deprecated
# --tlog-upload=false, so we pass a signing config with no Rekor/TSA/Fulcio
# services (.sigstore/signing-config.offline.json, made with
# `cosign signing-config create --out ...`).
#
# usage: scripts/sign.sh [image-ref]     (default: localhost:5001/hardening-journey:dev)
# env:   COSIGN_PASSWORD  password of cosign.key (empty for the lab key)
set -euo pipefail

IMAGE="${1:-${REGISTRY:-localhost:5001}/hardening-journey:${TAG:-dev}}"
KEY="${COSIGN_KEY:-cosign.key}"
SIGNING_CONFIG="${SIGNING_CONFIG:-.sigstore/signing-config.offline.json}"

if [[ ! -f "$KEY" ]]; then
  echo "missing $KEY: run 'cosign generate-key-pair' first (cosign.key is gitignored)" >&2
  exit 1
fi

# Resolve the tag to an immutable digest: a tag can be moved after signing.
DIGEST="$(docker buildx imagetools inspect "$IMAGE" --format '{{ .Manifest.Digest }}')"
REF="${IMAGE%:*}@${DIGEST}"

echo "signing ${REF}"
cosign sign --yes \
  --key "$KEY" \
  --signing-config "$SIGNING_CONFIG" \
  --allow-http-registry \
  "$REF"
