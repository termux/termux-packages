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


$SUDO docker exec -it $CONTAINER_NAME bash -c 'chown -R system:system /data/data/com.termux/files/usr/tmp'
$SUDO docker exec -it $CONTAINER_NAME bash -c 'chown -R system:system /data/data/com.termux/cache'

__change_container_pid_max() {
	echo "Changing /proc/sys/kernel/pid_max to 65535 for packages that need to run native executables using proot (for 32-bit architectures)"
	if [[ "$($SUDO docker exec $CONTAINER_NAME cat /proc/sys/kernel/pid_max)" -le 65535 ]]; then
		echo "No need to change /proc/sys/kernel/pid_max, current value is $($SUDO docker exec $DOCKER_TTY $CONTAINER_NAME cat /proc/sys/kernel/pid_max)"
	else
		# On kernel versions >= 6.14, the pid_max value is pid namespaced, so we need to set it in the container namespace instead of host.
		# But some distributions may backport the pid namespacing to older kernels, so we check whether it's effective by checking the value in the container after setting it.
		$SUDO docker run --privileged --pid="container:$CONTAINER_NAME" --rm "ubuntu:26.04" sh -c "echo 65535 | tee /proc/sys/kernel/pid_max > /dev/null" || :
		if [[ "$($SUDO docker exec $CONTAINER_NAME cat /proc/sys/kernel/pid_max)" -eq 65535 ]]; then
			echo "Successfully changed /proc/sys/kernel/pid_max for container namespace"
		else
			echo "Failed to change /proc/sys/kernel/pid_max for container, falling back to setting it on host..."
			if ( echo 65535 | sudo tee /proc/sys/kernel/pid_max >/dev/null ); then
				echo "Successfully changed /proc/sys/kernel/pid_max on host, but it may affect other processes on the host system"
			else
				echo "Failed to change /proc/sys/kernel/pid_max on host as well, some packages that need to run native executables using proot (for 32-bit architectures) may not work properly"
			fi
		fi
	fi
}
__change_container_pid_max
