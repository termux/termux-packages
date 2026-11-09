#!/usr/bin/bash
set -euo pipefail
TERMUX_SCRIPTDIR=$(cd "$(realpath "$(dirname "$0")")"; cd ../..; pwd)

if [ -n "${TERMUX_DOCKER_USE_SUDO-}" ]; then
	SUDO="sudo"
else
	SUDO=""
fi

TERMUX_DOCKER_CONTAINER_PREFIX="termux-docker-container-"

_remove_termux() {
	$SUDO docker container rm -f "$1"
	$SUDO umount "output/_termux/$1-merged" || :
	$SUDO rm -rf "output/_termux/$1-upper"
	$SUDO rm -rf "output/_termux/$1-work"
	$SUDO rm -rf "output/_termux/$1-merged"
}

if (( $# < 1 )); then
	echo "No container name specified"
	echo "Usage: $0 <container_name_suffix> [<container_name_suffix> ...]"
	$TERMUX_SCRIPTDIR/scripts/personal/list-termux.sh
	exit 1
fi

if (( "$#" > 1 )); then
	for suffix in "$@"; do
		_remove_termux "$TERMUX_DOCKER_CONTAINER_PREFIX$suffix"
	done
else
	_remove_termux "$TERMUX_DOCKER_CONTAINER_PREFIX$1"
fi
