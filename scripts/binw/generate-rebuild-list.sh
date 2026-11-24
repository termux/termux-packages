#!/usr/bin/bash
set -euo pipefail

TERMUX_SCRIPTDIR=$(cd "$(realpath "$(dirname "$0")")/../.."; pwd)
cd "$TERMUX_SCRIPTDIR"

WORKDIR="$(mktemp -d)"

if [[ "$#" -lt 1 ]]; then
	echo "Usage ./scripts/binw/generate-rebuild-list.sh <library name>"
	echo ""
	echo "Example:"
	echo "  ./scripts/binw/generate-rebuild-list.sh libcurl.so"
	echo "  ./scripts/binw/generate-rebuild-list.sh libcurl.so libpython.so"
	exit 1
fi

LIBRARIES=("$@")

process_package() {
	cd "$WORKDIR"

	local arch="$1"
	local repo="$2"
	local dist="$3"
	local comp="$4"
	local package="$5"
	local filepath="$6"
	local debname
	debname="$(basename "$filepath")"

	local PKGDIR="$arch-$debname"

	mkdir "$PKGDIR"
	cd "$PKGDIR"

	curl -Ls "$repo/$filepath" -o "$debname"
	dpkg --extract "$debname" root/

	local match=0
	while read -r file; do
		# Find files with ELF or static library signature in the first 4 bytes bytes
		read -rN4 hdr < "$file" || continue
		if [[ "$hdr" != $'\x7fELF' ]]; then
			continue
		fi

		for LIBRARY in "${LIBRARIES[@]}"; do
			if [[ "$match" == 1 ]]; then
				continue
			fi
			if readelf -d "$file" | grep "(NEEDED)" | grep -Fq "[$LIBRARY]"; then
				match=1
				continue
			fi
		done
	done < <(find root -type f)
	if [[ "$match" == 1 ]]; then
		echo "$package"
	fi


	cd "$WORKDIR"
	rm -rf "$PKGDIR"
}

check_repo() {
	local arch="$1"
	local repo="$2"
	local dist="$3"
	local comp="$4"

	local stdout
	stdout="$(curl -Ls "$repo/dists/$dist/$comp/binary-$arch/Packages" | awk '
		# Extract the package name
		/^Package:/ { package=$2 }

		# Extract the file name
		/^Filename:/ { filename=$2 }

		#	Now here is the magic, we just print the package and filename so that we can extract it in bash
		/^$/ { print package " " filename }
	')"

	echo "$stdout" | while read -r package filename; do
		process_package "$arch" "$repo" "$dist" "$comp" "$package" "$filename" &

		while [[ "$(jobs -p | grep -c $'\n')" -gt "4" ]]; do
			wait -n
		done
	done
}

for architecture in aarch64 arm i686 x86_64; do
	for repo_path in $(jq --raw-output 'del(.pkg_format) | keys | .[]' repo.json); do
		repository_url=$(jq --raw-output '.["'${repo_path}'"].url' repo.json)
		distribution=$(jq --raw-output '.["'${repo_path}'"].distribution' repo.json)
		component=$(jq --raw-output '.["'${repo_path}'"].component' repo.json)

		check_repo "$architecture" "$repository_url" "$distribution" "$component"
	done
done

wait

cd "$TERMUX_SCRIPTDIR"
rm -rf "$WORKDIR"
