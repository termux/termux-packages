#!/usr/bin/bash
set -euo pipefail

cd "$(dirname "$0")/../.."
./scripts/personal/run-docker.sh ./build-package.sh "$@"
