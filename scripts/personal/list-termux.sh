#!/usr/bin/bash
set -euo pipefail

TERMUX_DOCKER_CONTAINER_PREFIX="termux-docker-container-"

if [ -n "${TERMUX_DOCKER_USE_SUDO-}" ]; then
	SUDO="sudo"
else
	SUDO=""
fi

echo "Available containers:"
for container in $($SUDO docker ps --format '{{.Names}}' | grep "^${TERMUX_DOCKER_CONTAINER_PREFIX}" | grep -v -- "-base$"); do
	echo "  ${container#"${TERMUX_DOCKER_CONTAINER_PREFIX}"}"
done
exit 1
