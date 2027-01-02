#!/bin/bash
set -e -u

. "$(dirname "$(realpath "$0")")/utils/docker/docker.sh"
RUNTIME=$(docker__detect_runtime)

CONTAINER=termux-package-builder
IMAGE=ghcr.io/termux/package-builder

$RUNTIME pull $IMAGE

LATEST=$($RUNTIME inspect --format "{{.Id}}" $IMAGE)
RUNNING=$($RUNTIME inspect --format "{{.Image}}" $CONTAINER)

if [ $LATEST = $RUNNING ]; then
	echo "Image '$IMAGE' used in the container '$CONTAINER' is already up to date"
else
	echo "Image '$IMAGE' used in the container '$CONTAINER' has been updated - removing the outdated container"
	$RUNTIME stop $CONTAINER
	$RUNTIME rm -f $CONTAINER
fi

