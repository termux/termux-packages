# Contributor: Chongyun Lee <licy183@termux.dev>
# Contributor: Gouranga Das Samrat <gouranga.das.khulna@gmail.com>
TERMUX_PKG_HOMEPAGE=https://bazel.build/
TERMUX_PKG_DESCRIPTION="Correct, reproducible, and fast builds for everyone"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="9.4.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/bazelbuild/bazel/releases/download/$TERMUX_PKG_VERSION/bazel-$TERMUX_PKG_VERSION-dist.zip"
TERMUX_PKG_SHA256=56d5b5ed0f5a3d7abbc4260d011b08fed3f2f48f1e61682cde0630d4cb313bd3
TERMUX_PKG_DEPENDS="ca-certificates, libarchive, openjdk-21 | openjdk-25, patch, unzip, zip"
TERMUX_PKG_BUILD_DEPENDS="libandroid-spawn-static, patch, unzip, zip"
TERMUX_PKG_ANTI_BUILD_DEPENDS="openjdk-21"
TERMUX_PKG_BREAKS="openjdk-17"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_NO_STRIP=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

__sed_verbose() {
	local path="$1"; shift
	sed --follow-symlinks -i".bak-nix" "$@" "$path"
	diff -U0 "$path.bak-nix" "$path" | sed "s/^/  /" || true
	rm -f "$path.bak-nix"
}

__fix_hardcoded_paths() {
	# Ref: https://github.com/NixOS/nixpkgs/blob/release-23.11/pkgs/development/tools/build-managers/bazel/bazel_7/default.nix

	# Unzip builtins_bzl.zip so the contents get patched
	local builtins_bzl=src/main/java/com/google/devtools/build/lib/bazel/rules/builtins_bzl
	unzip "${builtins_bzl}.zip" -d "${builtins_bzl}_zip" >/dev/null
	rm "${builtins_bzl}.zip"

	echo
	echo "Substituting */bin/* hardcoded paths in src/main/java/com/google/devtools"
	# Prefilter the files with grep for speed
	grep -rlZ /bin/ \
		src/main/java/com/google/devtools \
		src/main/starlark/builtins_bzl/common/python \
		tools \
	| while IFS="" read -r -d "" path; do
		# If you add more replacements here, you must change the grep above!
		# Only files containing /bin are taken into account.
		__sed_verbose "$path" \
			-e "s!/usr/local/bin/bash!${TERMUX_PREFIX}/bin/bash!g" \
			-e "s!/usr/bin/bash!${TERMUX_PREFIX}/bin/bash!g" \
			-e "s!/bin/bash!${TERMUX_PREFIX}/bin/bash!g" \
			-e "s!/usr/bin/env bash!${TERMUX_PREFIX}/bin/bash!g" \
			-e "s!/usr/bin/env python2!${TERMUX_PREFIX}/bin/python!g" \
			-e "s!/usr/bin/env python!${TERMUX_PREFIX}/bin/python!g" \
			-e "s!/usr/bin/env!${TERMUX_PREFIX}/bin/env!g" \
			-e "s!/bin/true!${TERMUX_PREFIX}/bin/true!g"
	done

	# Fixup scripts that generate scripts.
	__sed_verbose scripts/bootstrap/compile.sh \
		-e "s!/bin/bash!${TERMUX_PREFIX}/bin/bash!g"

	# reconstruct the now patched builtins_bzl.zip
	pushd src/main/java/com/google/devtools/build/lib/bazel/rules/builtins_bzl_zip >/dev/null
		zip ../builtins_bzl.zip $(find builtins_bzl -type f) >/dev/null
		rm -rf builtins_bzl
	popd >/dev/null
	rmdir src/main/java/com/google/devtools/build/lib/bazel/rules/builtins_bzl_zip
}

__setup_bazelisk() {
	local TERMUX_BAZELISK_VERSION=1.26.0
	local TERMUX_BAZELISK_SHA256=6539c12842ad76966f3d493e8f80d67caa84ec4a000e220d5459833c967c12bc
	local TERMUX_BAZELISK_URL="https://github.com/bazelbuild/bazelisk/releases/download/v$TERMUX_BAZELISK_VERSION/bazelisk-linux-amd64"
	local TERMUX_BAZELISK_FOLDER="${TERMUX_COMMON_CACHEDIR}/bazelisk-${TERMUX_BAZELISK_VERSION}"
	local TERMUX_BAZELISK_FILE="${TERMUX_BAZELISK_FOLDER}/bazelisk"

	mkdir -p "${TERMUX_BAZELISK_FOLDER}"
	if [ ! -e "${TERMUX_BAZELISK_FILE}" ]; then
		termux_download "${TERMUX_BAZELISK_URL}" \
			"${TERMUX_BAZELISK_FILE}"-tmp \
			"${TERMUX_BAZELISK_SHA256}"
		chmod +x "${TERMUX_BAZELISK_FILE}"-tmp
		mv "${TERMUX_BAZELISK_FILE}"-tmp "${TERMUX_BAZELISK_FILE}"
	fi

	export PATH="${TERMUX_BAZELISK_FOLDER}:${PATH}"
	export BAZELISK_HOME="${TERMUX_BAZELISK_FOLDER}/bazelisk-home"
}

__setup_toolchain() {
	if [ "$TERMUX_CONTINUE_BUILD" = true ]; then
		return
	fi

	# Instantiate @TERMUX_STANDALONE_TOOLCHAIN@ placeholder added by 0101-import-termux-cross-deps.patch
	sed -i "s|@TERMUX_STANDALONE_TOOLCHAIN@|${TERMUX_STANDALONE_TOOLCHAIN}|g" MODULE.bazel

	# Copy cross files
	rm -rf termux-cross/
	mkdir -p termux-cross/
	cp -Rfv "$TERMUX_PKG_BUILDER_DIR/termux-cross/"* termux-cross/

	# Instantiate termux-cross toolchain template
	local toolchain_dir="termux-cross/toolchain/${TERMUX_ARCH}"
	mv termux-cross/toolchain/template "${toolchain_dir}"
	chmod +x "${toolchain_dir}/bin/wrapper.sh"

	# Bundle termux-elf-cleaner in toolchain bin/ so wrapper.sh can clean target ELF outputs inside the sandbox
	cp -f "$(command -v "$TERMUX_ELF_CLEANER")" "${toolchain_dir}/bin/termux-elf-cleaner"
	chmod +x "${toolchain_dir}/bin/termux-elf-cleaner"

	local _file
	for _file in $AR $CC $CPP $CXX $LD $NM $OBJDUMP $STRIP; do
		ln -sf wrapper.sh "${toolchain_dir}/bin/$(basename "$_file")"
	done

	local target_cpu="$TERMUX_ARCH"
	if [ "$TERMUX_ARCH" = "arm" ]; then
		target_cpu="armv7"
	fi

	for _file in BUILD cc_toolchain_config.bzl bin/wrapper.sh; do
		sed -i "s|@TERMUX_ARCH@|${TERMUX_ARCH}|g
				s|@TERMUX_CPU@|${target_cpu}|g
				s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g
				s|@TERMUX_PKG_API_LEVEL@|${TERMUX_PKG_API_LEVEL}|g
				s|@AR@|$(basename "$AR")|g
				s|@CC@|$(basename "$CC")|g
				s|@CPP@|$(basename "$CPP")|g
				s|@CXX@|$(basename "$CXX")|g
				s|@LD@|$(basename "$LD")|g
				s|@NM@|$(basename "$NM")|g
				s|@OBJDUMP@|$(basename "$OBJDUMP")|g
				s|@STRIP@|$(basename "$STRIP")|g" "${toolchain_dir}/${_file}"
	done
}

termux_step_get_source() {
	local f
	f="$(basename "${TERMUX_PKG_SRCURL}")"
	termux_download \
		"${TERMUX_PKG_SRCURL}" \
		"$TERMUX_PKG_CACHEDIR/${f}" \
		"${TERMUX_PKG_SHA256}"
	mkdir -p "$TERMUX_PKG_SRCDIR"
	unzip -d "$TERMUX_PKG_SRCDIR" "$TERMUX_PKG_CACHEDIR/${f}" >/dev/null
}

termux_pkg_auto_update() {
	local major_version="${TERMUX_PKG_VERSION%%.*}"
	local tags_api="https://api.github.com/repos/bazelbuild/bazel/git/refs/tags"

	local latest_version=$(
		curl -s "$tags_api" | jq -r '.[].ref' | cut -d'/' -f3 |
			grep "^${major_version}\." | grep -v -E "(rc)|(pre)" |
			sort -V | tail -n1
	)

	if [[ -z "${latest_version}" ]]; then
		echo "WARN: Unable to get latest refs tags from upstream. Try again later." >&2
		return
	fi

	local release_api="https://api.github.com/repos/bazelbuild/bazel/releases/tags/${latest_version}"
	local has_dist=$(
		curl -fsSL "$release_api" 2>/dev/null |
			jq -r --arg dist "bazel-${latest_version}-dist.zip" '
				.assets[]?.name // empty | select(. == $dist)
			' | head -n1
	)

	if [[ -z "$has_dist" ]]; then
		echo "WARN: Latest version ${latest_version} does not have dist archive. Try again later." >&2
		return
	fi

	termux_pkg_upgrade_version "${latest_version}"
}

termux_step_post_get_source() {
	__fix_hardcoded_paths

	# Copy BUILD and generate z-*.patch wrappers for Bzlmod patch_cmds
	rm -rf third_party/termux-patches/
	mkdir -p third_party/termux-patches/
	cp -fv "$TERMUX_PKG_BUILDER_DIR/dep-patches/BUILD" third_party/termux-patches/
	local _file _base _lines
	for _file in "$TERMUX_PKG_BUILDER_DIR/dep-patches/"*.patch; do
		[ -f "$_file" ] || continue
		_base="$(basename "$_file")"
		_lines="$(wc -l < "$_file")"
		{
			printf '%s\n' "--- /dev/null"
			printf '%s\n' "+++ b/termux-patches/${_base}"
			printf '%s\n' "@@ -0,0 +1,${_lines} @@"
			sed -e "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" -e 's/^/+/' "$_file"
		} > "third_party/termux-patches/z-${_base}"
	done
}

termux_step_configure() {
	__setup_bazelisk
	export USE_BAZEL_VERSION="$TERMUX_PKG_VERSION"

	__setup_toolchain
}

termux_step_make() {
	(set -e -u -o pipefail
	unset CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR AS CPP LD RANLIB READELF STRIP
	export XDG_CACHE_HOME="$TERMUX_PKG_TMPDIR/fake-xdg-cache-home"
	bazelisk build \
		--action_env=PATH \
		--repository_cache="${TERMUX_COMMON_CACHEDIR}/bazel-repo-cache" \
		--extra_toolchains="//termux-cross/toolchain/${TERMUX_ARCH}:${TERMUX_ARCH}_linux_toolchain" \
		--host_platform=@platforms//host \
		--platforms="//termux-cross/platforms:termux_${TERMUX_ARCH}" --cpu="${TERMUX_ARCH}" \
		--stamp --embed_label "${TERMUX_PKG_VERSION}" \
		--enable_bzlmod --verbose_failures \
			//src:bazel_nojdk && \
	bazelisk shutdown) || (set -e -u -o pipefail
		export XDG_CACHE_HOME="$TERMUX_PKG_TMPDIR/fake-xdg-cache-home"
		bazelisk shutdown
		termux_error_exit "\`bazelisk build\` failed."
	)
}

termux_step_make_install() {
	install -Dm700 ./scripts/packages/bazel.sh "$TERMUX_PREFIX/bin/bazel"
	install -Dm700 ./bazel-bin/src/bazel_nojdk "$TERMUX_PREFIX/bin/bazel-real"
}
