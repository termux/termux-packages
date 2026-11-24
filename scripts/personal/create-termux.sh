#!/usr/bin/bash
set -euo pipefail

if (( $# != 2 )); then
	echo "Usage: $0 <architecture> <container_name_suffix>"
	echo "architecture can be one of: aarch64, arm, i686, x86_64"
	exit 1
fi

if [ -n "${TERMUX_DOCKER_USE_SUDO-}" ]; then
	SUDO="sudo"
else
	SUDO=""
fi

ARCH="$1"
TERMUX_DOCKER_CONTAINER_PREFIX="termux-docker-container-"
TERMUX_DOCKER_IMAGE_NAME="termux/termux-docker:$ARCH"
CONTAINER_NAME="${TERMUX_DOCKER_CONTAINER_PREFIX}$2"

TERMUX_SCRIPTDIR=$(cd "$(realpath "$(dirname "$0")")"; cd ../..; pwd)

cd "$TERMUX_SCRIPTDIR"

BASE_CONTAINER_NAME="${TERMUX_DOCKER_CONTAINER_PREFIX}$1-base"
# We just want this container running so that docker mounts it's overlayfs so we can mount it as a lowerdir for the next container
# So no need to change pid_max value for it
if [[ "$($SUDO docker container inspect -f '{{ .State.Running }}' $BASE_CONTAINER_NAME)" == "false" ]]; then
	$SUDO docker start "$BASE_CONTAINER_NAME" > /dev/null 2>&1
fi

if ! $SUDO docker container inspect $BASE_CONTAINER_NAME > /dev/null 2>&1; then
	echo "ERROR: Base container '$BASE_CONTAINER_NAME' does not exist. Please generate-termux-base-containers.sh first to create the base images."
	exit 1
fi

# Get the container id of the running container
BASE_CONTAINER_ID=$($SUDO docker container inspect -f '{{ .Id }}' "$BASE_CONTAINER_NAME")

if [[ ! -d "output/_termux/${CONTAINER_NAME}-merged" ]]; then
	mkdir -p "output/_termux/$CONTAINER_NAME-upper"
	mkdir -p "output/_termux/$CONTAINER_NAME-work"
	mkdir -p "output/_termux/$CONTAINER_NAME-merged"

	# /samsung/docker is my hardcoded Docker root directory, it defaults to /var/lib/docker on most systems
	sudo mount -t overlay termux-docker -o lowerdir=/samsung/docker/rootfs/overlayfs/${BASE_CONTAINER_ID},upperdir=output/_termux/${CONTAINER_NAME}-upper,workdir=output/_termux/${CONTAINER_NAME}-work output/_termux/${CONTAINER_NAME}-merged
fi

$SUDO docker run \
	-dit \
	--mount type=bind,source=$PWD/output/_termux/${CONTAINER_NAME}-merged/entrypoint.sh,target=/entrypoint.sh \
	--mount type=bind,source=$PWD/output/_termux/${CONTAINER_NAME}-merged/entrypoint_root.sh,target=/entrypoint_root.sh \
	--volume $PWD/output/_termux/${CONTAINER_NAME}-merged/data:/data:rw \
	--volume $HOME/termux-apt-repo:/apt:ro \
	--volume $PWD/output:/data/data/com.termux/files/home/termux-packages/output:rw \
	--volume $PWD:/data/data/com.termux/files/home/termux-packages:rw \
	--tmpfs /data/data/com.termux/files/usr/tmp \
	--tmpfs /data/data/com.termux/cache \
	--name "$CONTAINER_NAME" \
	"$TERMUX_DOCKER_IMAGE_NAME"
