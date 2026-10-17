#!/usr/bin/env bash
# Build every step-* tag in a throwaway git worktree and print a markdown table
# with image size, Trivy CVE counts, runtime user and whether a shell exists.
#
# usage: scripts/measure.sh            (needs docker, trivy, jq; dhi.io login for step-05+)
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
WORK="$(mktemp -d)"
trap 'git -C "$REPO_ROOT" worktree remove --force "$WORK/wt" >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

echo "| Tag | Base | Tamaño | CVEs (total) | HIGH+CRITICAL | Usuario | Shell |"
echo "|---|---|---|---|---|---|---|"

for tag in $(git -C "$REPO_ROOT" tag -l 'step-*' | sort); do
  git -C "$REPO_ROOT" worktree remove --force "$WORK/wt" >/dev/null 2>&1 || true
  git -C "$REPO_ROOT" worktree add --detach "$WORK/wt" "$tag" >/dev/null 2>&1

  if [[ ! -f "$WORK/wt/Dockerfile" ]]; then
    echo "| \`$tag\` | — | — | — | — | — | — |"
    continue
  fi

  img="hardening-journey:${tag}"
  docker build -q -t "$img" "$WORK/wt" >/dev/null

  base="$(grep -m1 -E '^FROM ' "$WORK/wt/Dockerfile" | awk '{print $2}' | sed 's/@sha256:.*/@sha256:…/')"
  base_rt="$(grep -E '^FROM ' "$WORK/wt/Dockerfile" | tail -1 | awk '{print $2}' | sed 's/@sha256:.*/@sha256:…/')"
  [[ "$base" != "$base_rt" ]] && base="$base → $base_rt"

  size="$(docker image ls "$img" --format '{{.Size}}')"
  user="$(docker image inspect "$img" --format '{{.Config.User}}')"
  [[ -z "$user" ]] && user="root"

  if docker run --rm --entrypoint sh "$img" -c true >/dev/null 2>&1; then shell="sí"; else shell="no"; fi

  vulns="$(trivy image --quiet --format json "$img" 2>/dev/null)"
  total="$(jq '[.Results[]?.Vulnerabilities[]?] | length' <<<"$vulns")"
  high="$(jq '[.Results[]?.Vulnerabilities[]? | select(.Severity=="HIGH" or .Severity=="CRITICAL")] | length' <<<"$vulns")"

  echo "| \`$tag\` | \`$base\` | $size | $total | $high | $user | $shell |"
done
