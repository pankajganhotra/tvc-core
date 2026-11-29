#!/usr/bin/env bash
# Build-time registry fetch for the standalone site: shallow-clones tvc-core into .registry.
# Needs TVC_CORE_TOKEN (read-only fine-grained PAT) for the private repo. Optional TVC_CORE_REF.
set -euo pipefail
if [ -n "${REGISTRY_DIR:-}" ]; then echo "REGISTRY_DIR=$REGISTRY_DIR, skipping fetch"; exit 0; fi
: "${TVC_CORE_TOKEN:?set TVC_CORE_TOKEN (or REGISTRY_DIR for a local checkout)}"
rm -rf .registry
git clone --depth 1 --branch "${TVC_CORE_REF:-main}" \
  "https://x-access-token:${TVC_CORE_TOKEN}@github.com/pankajganhotra/tvc-core.git" .registry
rm -rf .registry/.git
