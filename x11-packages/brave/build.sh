TERMUX_PKG_HOMEPAGE=https://brave.com/
TERMUX_PKG_DESCRIPTION="Privacy-focused web browser based on Chromium"
TERMUX_PKG_LICENSE="MPL-2.0, BSD 3-Clause"
TERMUX_PKG_LICENSE_FILE="brave/LICENSE, LICENSE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.100.60"
# Must equal the version of chromium-host-tools.
_CHROMIUM_VERSION="158.0.8127.107"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_SRCURL=(
	"https://github.com/chromium-linux-tarballs/chromium-tarballs/releases/download/${_CHROMIUM_VERSION}/chromium-${_CHROMIUM_VERSION}-linux.tar.xz"
	"https://github.com/brave/brave-core/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	c629fc831c52371b12154af8ac927c62f361e611489c9a9545d116587c5589ce
	448e697835ae4cd6eb6dd195a9e4e3d323544992ce6dfb2de31512f7e083bdac
)
TERMUX_PKG_DEPENDS="atk, cups, dbus, fontconfig, gtk3, krb5, libc++, libevdev, libxkbcommon, libminizip, libnss, libx11, mesa, openssl, pango, pipewire, pulseaudio, zlib"
TERMUX_PKG_BUILD_DEPENDS="chromium-host-tools, libffi-static"
# Chromium doesn't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

SYSTEM_LIBRARIES="    fontconfig"

# shellcheck source=x11-packages/brave/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

# Apply brave-core patches to chromium and its sub-repos, as brave's own tooling does.
_apply_brave_patches() {
	local patches_dir="$TERMUX_PKG_SRCDIR/brave/patches"
	local p rel repo target
	while read -r p; do
		rel="${p#"$patches_dir"/}"
		repo="$(dirname "$rel")"
		target="$(grep -m1 '^--- ' "$p" | sed -E 's|^--- (a/)?||; s|\t.*||')"
		if [ "$target" != "/dev/null" ] && [ ! -e "$TERMUX_PKG_SRCDIR/$repo/$target" ]; then
			echo "Skipping patch without target: $rel"
			continue
		fi
		# Skip backports that this chromium release already contains.
		if (cd "$TERMUX_PKG_SRCDIR/$repo" && patch -p1 -R -l --dry-run --silent < "$p" > /dev/null 2>&1); then
			echo "Skipping already applied patch: $rel"
			continue
		fi
		(cd "$TERMUX_PKG_SRCDIR/$repo" && patch -p1 -N -l --no-backup-if-mismatch --silent < "$p") ||
			termux_error_exit "Failed to apply brave patch: $rel"
	done < <(find "$patches_dir" -type f -name '*.patch' | sort)
}

# Fetch brave's own node, which also ships the pinned pnpm, and install npm deps.
_setup_brave_npm() {
	local tools="$TERMUX_PKG_CACHEDIR/brave-tools"
	local extra_deps="$TERMUX_PKG_SRCDIR/brave/EXTRA_DEPS"
	local node_url node_sha256 mods_url mods_sha256
	local node_bin pnpm_js

	read -r node_url node_sha256 < <(__brave_extra_dep "$extra_deps" src/brave/third_party/node/node-linux-x64)
	read -r mods_url mods_sha256 < <(__brave_extra_dep "$extra_deps" src/brave/third_party/node/node_modules)
	local node_tgz="$TERMUX_PKG_CACHEDIR/$(basename "$node_url")"
	local mods_tgz="$TERMUX_PKG_CACHEDIR/$(basename "$mods_url")"

	node_bin="$(find "$tools/node" -maxdepth 3 -type f -path '*/bin/node' 2>/dev/null | head -n 1 || true)"
	if [ -z "$node_bin" ]; then
		termux_download "$node_url" "$node_tgz" "$node_sha256"
		rm -rf "$tools/node" && mkdir -p "$tools/node"
		tar -xf "$node_tgz" -C "$tools/node"
		rm -f "$node_tgz"
		node_bin="$(find "$tools/node" -maxdepth 3 -type f -path '*/bin/node' | head -n 1 || true)"
	fi
	[ -n "$node_bin" ] || termux_error_exit "bin/node not found in brave's node tarball."

	pnpm_js="$(find "$tools/node_modules" -maxdepth 6 -type f \( -path '*/pnpm/bin/pnpm.mjs' -o -path '*/pnpm/bin/pnpm.cjs' \) 2>/dev/null | head -n 1 || true)"
	if [ -z "$pnpm_js" ]; then
		termux_download "$mods_url" "$mods_tgz" "$mods_sha256"
		rm -rf "$tools/node_modules" && mkdir -p "$tools/node_modules"
		tar -xf "$mods_tgz" -C "$tools/node_modules"
		rm -f "$mods_tgz"
		pnpm_js="$(find "$tools/node_modules" -maxdepth 6 -type f \( -path '*/pnpm/bin/pnpm.mjs' -o -path '*/pnpm/bin/pnpm.cjs' \) | head -n 1 || true)"
	fi
	[ -n "$pnpm_js" ] || termux_error_exit "pnpm.mjs not found in brave's node_modules tarball."

	mkdir -p "$tools/bin"
	printf '#!/bin/sh\nexec "%s" "%s" "$@"\n' "$node_bin" "$pnpm_js" > "$tools/bin/pnpm"
	chmod +x "$tools/bin/pnpm"
	export PATH="$tools/bin:$(dirname "$node_bin"):$PATH"

	if [ ! -d "$TERMUX_PKG_SRCDIR/brave/node_modules" ]; then
		(cd "$TERMUX_PKG_SRCDIR/brave" && pnpm install --frozen-lockfile --yes)
		(cd "$TERMUX_PKG_SRCDIR/brave" && python3 script/web_discovery_project.py --install)
	fi
}

# Overlay brave's rust toolchain files (wasm32 target) on chromium's rust toolchain.
_setup_brave_rust_overlay() {
	if [ -f "$TERMUX_PKG_SRCDIR/third_party/rust-toolchain/.brave-overlay" ]; then
		return
	fi
	local overlay_url overlay_sha256
	read -r overlay_url overlay_sha256 < <(__brave_extra_dep \
		"$TERMUX_PKG_SRCDIR/brave/EXTRA_DEPS" src/third_party/rust-toolchain)
	local overlay="$TERMUX_PKG_CACHEDIR/$(basename "$overlay_url")"
	termux_download "$overlay_url" "$overlay" "$overlay_sha256"
	tar -xf "$overlay" -C "$TERMUX_PKG_SRCDIR/third_party/rust-toolchain"
	touch "$TERMUX_PKG_SRCDIR/third_party/rust-toolchain/.brave-overlay"
	rm -f "$overlay"
}

termux_step_post_get_source() {
	# Version guard
	local version_tools=$(. $TERMUX_SCRIPTDIR/x11-packages/chromium-host-tools/build.sh; echo ${TERMUX_PKG_VERSION})
	if [ "${version_tools}" != "${_CHROMIUM_VERSION}" ]; then
		termux_error_exit "Version mismatch between chromium-host-tools and brave's chromium."
	fi

	# Place brave-core and the dependencies pinned in its DEPS where brave expects them.
	mv "$TERMUX_PKG_SRCDIR/brave-core-${TERMUX_PKG_VERSION}" "$TERMUX_PKG_SRCDIR/brave"
	__brave_fetch_git_deps "$TERMUX_PKG_SRCDIR/brave"

	# The chromium milestone must match what brave-core pins.
	local pinned=$(python3 -c "import json; print(json.load(open('$TERMUX_PKG_SRCDIR/brave/package.json'))['config']['projects']['chrome']['tag'])")
	if [ "${pinned%%.*}" != "${_CHROMIUM_VERSION%%.*}" ]; then
		termux_error_exit "brave-core pins chromium ${pinned}, but ${_CHROMIUM_VERSION} is used."
	fi

	_apply_brave_patches

	# The patches of chromium-host-tools, except for the HEVC ones (1022 and 2026), as brave ships HEVC.
	local f
	for f in $(find "$TERMUX_PKG_BUILDER_DIR/cr-patches" -maxdepth 1 -name '*.patch' | sort); do
		echo "Applying patch: $(basename "$f")"
		patch -p1 --silent < "$f" || termux_error_exit "Failed to apply patch: $(basename "$f")"
	done

	# Enable jumbo build for //components and //chrome, as the chromium package does,
	# to fit into the 6 hours time limit of the CI.
	python3 \
		"$TERMUX_PKG_BUILDER_DIR/../chromium-host-tools/scripts/rewrite_gn_jumbo.py" \
		"$TERMUX_PKG_SRCDIR" \
		--verbose \
		--subdirs chrome \
		--subdirs components

	# 0106 and 0109 are adapted to apply on top of brave's patches. jumbo-fixups/
	# adapts the jumbo build to brave's chromium_src overrides.
	for f in $(find "$TERMUX_PKG_BUILDER_DIR/jumbo-patches" -maxdepth 1 -name '*.patch' | sort); do
		echo "Applying patch: $(basename "$f")"
		patch -p1 --silent --no-backup-if-mismatch < "$f" ||
			termux_error_exit "Failed to apply jumbo patch: $(basename "$f")"
	done
	for f in $(find "$TERMUX_PKG_BUILDER_DIR/jumbo-fixups" -maxdepth 1 -type f -name '*.patch' | sort); do
		echo "Applying patch: $(basename "$f")"
		patch -p1 --silent --no-backup-if-mismatch < "$f" ||
			termux_error_exit "Failed to apply jumbo fixup: $(basename "$f")"
	done

	# Use some system libs
	python3 build/linux/unbundle/replace_gn_files.py --system-libraries \
		$SYSTEM_LIBRARIES

	# Remove the source files to keep more space
	rm -f "$TERMUX_PKG_CACHEDIR/chromium-${_CHROMIUM_VERSION}-linux.tar.xz"
	rm -f "$TERMUX_PKG_CACHEDIR/v${TERMUX_PKG_VERSION}.tar.gz"
}

termux_step_pre_configure() {
	# Use prebuilt swiftshader
	mv $TERMUX_PKG_SRCDIR/third_party/swiftshader $TERMUX_PKG_SRCDIR/third_party/swiftshader.unused
	mkdir -p $TERMUX_PKG_SRCDIR/third_party/swiftshader/
	cp -Rf $TERMUX_PKG_BUILDER_DIR/third_party_override/swiftshader/* $TERMUX_PKG_SRCDIR/third_party/swiftshader/

	# Brave's patches import brave_chromium_utils, which its tooling puts on PYTHONPATH.
	local _brave_pythonpath="" _p
	for _p in \
		"$TERMUX_PKG_SRCDIR/brave/script" \
		"$TERMUX_PKG_SRCDIR/tools/grit/grit/extern" \
		"$TERMUX_PKG_SRCDIR/brave/vendor/requests" \
		"$TERMUX_PKG_SRCDIR/build"; do
		_brave_pythonpath+="${_brave_pythonpath:+:}${_p}"
	done
	export PYTHONPATH="${_brave_pythonpath}${PYTHONPATH:+:${PYTHONPATH}}"

	# Write the brave version into chrome/VERSION and generate version.gni
	cd $TERMUX_PKG_SRCDIR
	python3 brave/build/util/version.py update chrome/VERSION --brave-version "$TERMUX_PKG_VERSION"
	python3 brave/build/util/version.py gen chrome/VERSION
}

termux_step_configure() {
	cd $TERMUX_PKG_SRCDIR
	termux_setup_ninja
	termux_setup_golang

	# Fetch depot_tools
	export DEPOT_TOOLS_UPDATE=0
	if [ ! -f "$TERMUX_PKG_CACHEDIR/.depot_tools-fetched" ];then
		git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git $TERMUX_PKG_CACHEDIR/depot_tools
		touch "$TERMUX_PKG_CACHEDIR/.depot_tools-fetched"
	fi
	export PATH="$TERMUX_PKG_CACHEDIR/depot_tools:$PATH"
	$TERMUX_PKG_CACHEDIR/depot_tools/ensure_bootstrap

	# Write gpu/webgpu/dawn_commit_hash.h
	if [ ! -f "$TERMUX_PKG_SRCDIR/gpu/webgpu/dawn_commit_hash.h" ]; then
		cat << EOF > $TERMUX_PKG_SRCDIR/gpu/webgpu/dawn_commit_hash.h
/* Generated by lastchange.py, do not edit.*/

#ifndef GPU_WEBGPU_DAWN_COMMIT_HASH_H_
#define GPU_WEBGPU_DAWN_COMMIT_HASH_H_

#define DAWN_COMMIT_HASH "$(cat $TERMUX_PKG_SRCDIR/gpu/webgpu/DAWN_VERSION)"

#endif  // GPU_WEBGPU_DAWN_COMMIT_HASH_H_
EOF
	fi

	# Remove termux's dummy pkg-config
	rm -rf $TERMUX_PKG_CACHEDIR/host-pkg-config-bin
	mkdir -p $TERMUX_PKG_CACHEDIR/host-pkg-config-bin
	ln -s /usr/bin/pkg-config "$TERMUX_PKG_CACHEDIR"/host-pkg-config-bin/pkg-config
	export PATH="$TERMUX_PKG_CACHEDIR/host-pkg-config-bin:$PATH"

	# Install amd64 rootfs
	build/linux/sysroot_scripts/install-sysroot.py --arch=amd64
	local _amd64_sysroot_path="$(pwd)/build/linux/$(ls build/linux | grep 'amd64-sysroot')"

	# Setup rust toolchain and clang toolchain
	./tools/rust/update_rust.py
	./tools/clang/scripts/update.py

	# Brave needs a rust wasm target and npm packages
	_setup_brave_rust_overlay
	_setup_brave_npm

	# Overlay brave's branding, strings and resources onto chromium (needs brave's node_modules)
	__brave_update_branding

	# Link to system tools required by the build
	mkdir -p third_party/jdk/current/bin/
	ln -sf $(command -v java) third_party/jdk/current/bin/
	mkdir -p third_party/dawn/tools/golang/linux-amd64/bin/
	ln -sf $(command -v go) third_party/dawn/tools/golang/linux-amd64/bin/
	mkdir -p third_party/cpython3/host/bin
	ln -sf $(command -v python3) third_party/cpython3/host/bin/

	# Install nodejs
	if [ ! -f "third_party/node/linux/node-linux-x64/bin/node" ]; then
		./third_party/node/update_node_binaries
	fi

	# Download npm deps
	if [ ! -d "third_party/node/node_modules" ]; then
		local _npm_object_name=$(python -c "Var = str
Str = str
exec(open('$TERMUX_PKG_SRCDIR/DEPS').read())
print(deps['src/third_party/node/node_modules']['objects'][0]['object_name'])
")
		local _npm_sha256sum=$(python -c "Var = str
Str = str
exec(open('$TERMUX_PKG_SRCDIR/DEPS').read())
print(deps['src/third_party/node/node_modules']['objects'][0]['sha256sum'])
")
		local _npm_file="$TERMUX_PKG_SRCDIR/third_party/node/node_modules.tar.gz"
		termux_download \
			"https://commondatastorage.googleapis.com/chromium-nodejs/$_npm_object_name" \
			"${_npm_file}" \
			"${_npm_sha256sum}"
		mkdir -p $TERMUX_PKG_SRCDIR/third_party/node/node_modules-tmp
		tar -xf "$_npm_file" --strip-components=1 -C "$TERMUX_PKG_SRCDIR/third_party/node/node_modules-tmp"
		mv "$TERMUX_PKG_SRCDIR/third_party/node/node_modules-tmp" "$TERMUX_PKG_SRCDIR/third_party/node/node_modules"
	fi

	local CARGO_TARGET_NAME="${TERMUX_ARCH}-linux-android"
	if [[ "${TERMUX_ARCH}" == "arm" ]]; then
		CARGO_TARGET_NAME="armv7-linux-androideabi"
	fi

	# Dummy librt.so
	# Why not dummy a librt.a? Some of the binaries reference symbols only exists in Android
	# for some reason, such as the `chrome_crashpad_handler`, which needs to link with
	# libprotobuf_lite.a, but it is hard to remove the usage of `android/log.h` in protobuf.
	echo "INPUT(-llog -liconv -landroid-shmem)" > "$TERMUX_PREFIX/lib/librt.so"

	# Dummy libpthread.a and libresolv.a
	echo '!<arch>' > "$TERMUX_PREFIX/lib/libpthread.a"
	echo '!<arch>' > "$TERMUX_PREFIX/lib/libresolv.a"

	# Symlink libffi.a to libffi_pic.a
	ln -sfr $TERMUX_PREFIX/lib/libffi.a $TERMUX_PREFIX/lib/libffi_pic.a

	# Merge sysroots
	if [ ! -d "$TERMUX_PKG_CACHEDIR/sysroot-$TERMUX_ARCH" ]; then
		rm -rf $TERMUX_PKG_TMPDIR/sysroot
		mkdir -p $TERMUX_PKG_TMPDIR/sysroot
		pushd $TERMUX_PKG_TMPDIR/sysroot
		mkdir -p usr/include usr/lib usr/bin
		cp -R $TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/include/* usr/include
		cp -R $TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/include/$TERMUX_HOST_PLATFORM/* usr/include
		cp -R $TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/$TERMUX_PKG_API_LEVEL/* usr/lib/
		cp "$TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/libc++_shared.so" usr/lib/
		cp "$TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/libc++_static.a" usr/lib/
		cp "$TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/libc++abi.a" usr/lib/
		cp -Rf $TERMUX_PREFIX/include/* usr/include
		cp -Rf $TERMUX_PREFIX/lib/* usr/lib
		ln -sf /data ./data
		# This is needed to build cups
		cp -Rf $TERMUX_PREFIX/bin/cups-config usr/bin/
		chmod +x usr/bin/cups-config
		# Temporarily disable check
		# Will be enabled after investigating how to correctly append android build target flags to `bindgen`
		patch -p1 < $TERMUX_PKG_BUILDER_DIR/9999-sysroot-disable-target-check.diff
		popd
		mv $TERMUX_PKG_TMPDIR/sysroot $TERMUX_PKG_CACHEDIR/sysroot-$TERMUX_ARCH
	fi

	# Construct args
	local _clang_base_path="$PWD/third_party/llvm-build/Release+Asserts"
	local _host_cc="$_clang_base_path/bin/clang"
	local _host_cxx="$_clang_base_path/bin/clang++"
	local _host_clang_version=$($_host_cc --version | grep -m1 version | sed -E 's|.*\bclang version ([0-9]+).*|\1|')

	# On arm, the target flags exported by termux break the cc-rs host builds of
	# brave's cargo crates, so point cc-rs at the host toolchain (see 1007-*.patch).
	if [ "$TERMUX_ARCH" = "arm" ]; then
		export HOST_CC="$_host_cc"
		export HOST_CXX="$_host_cxx"
		export HOST_CFLAGS="--sysroot=$_amd64_sysroot_path"
		export HOST_CXXFLAGS="--sysroot=$_amd64_sysroot_path"
	fi
	local _target_clang_base_path="$TERMUX_STANDALONE_TOOLCHAIN"
	local _target_cc="$_target_clang_base_path/bin/clang"
	local _target_clang_version=$($_target_cc --version | grep -m1 version | sed -E 's|.*\bclang version ([0-9]+).*|\1|')
	local _target_cpu _target_sysroot="$TERMUX_PKG_CACHEDIR/sysroot-$TERMUX_ARCH"
	local _v8_toolchain_name _v8_current_cpu _v8_sysroot_path
	if [ "$TERMUX_ARCH" = "aarch64" ]; then
		_target_cpu="arm64"
		_v8_current_cpu="arm64"
		_v8_sysroot_path="$_amd64_sysroot_path"
		_v8_toolchain_name="host"
	elif [ "$TERMUX_ARCH" = "arm" ]; then
		# Install i386 rootfs
		build/linux/sysroot_scripts/install-sysroot.py --arch=i386
		local _i386_sysroot_path="$(pwd)/build/linux/$(ls build/linux | grep 'i386-sysroot')"
		_target_cpu="arm"
		_v8_current_cpu="x86"
		_v8_sysroot_path="$_i386_sysroot_path"
		_v8_toolchain_name="clang_x86_v8_arm"
	elif [ "$TERMUX_ARCH" = "x86_64" ]; then
		_target_cpu="x64"
		_v8_current_cpu="x64"
		_v8_sysroot_path="$_amd64_sysroot_path"
		_v8_toolchain_name="host"
	fi

	local _common_args_file=$TERMUX_PKG_TMPDIR/common-args-file
	cp $TERMUX_PKG_BUILDER_DIR/brave-args.gn $_common_args_file

	sed -e "s|@HOST_CLANG_VERSION@|$_host_clang_version|g" \
		-e "s|@TARGET_CPU@|$_target_cpu|g" \
		-e "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" \
		-e "s|@TARGET_SYSROOT@|$_target_sysroot|g" \
		-e "s|@TARGET_CLANG_BASE_PATH@|$_target_clang_base_path|g" \
		-e "s|@TARGET_CLANG_VERSION@|$_target_clang_version|g" \
		-e "s|@TERMUX_PKG_CACHEDIR@|$TERMUX_PKG_CACHEDIR|g" \
		-e "s|@V8_TOOLCHAIN_NAME@|$_v8_toolchain_name|g" \
		-e "s|@CARGO_TARGET_NAME@|$CARGO_TARGET_NAME|g" \
		$TERMUX_PKG_BUILDER_DIR/common-args.gn.in >> $_common_args_file

	# Apply brave's //brave/chromium_src overrides, which only siso does, with a compiler wrapper.
	sed "s|@SRCDIR@|$(realpath -ms "$TERMUX_PKG_SRCDIR")|g" \
		$TERMUX_PKG_BUILDER_DIR/redirect-cc.sh.in > $TERMUX_PKG_CACHEDIR/redirect-cc.sh
	chmod +x $TERMUX_PKG_CACHEDIR/redirect-cc.sh
	echo "cc_wrapper = \"$TERMUX_PKG_CACHEDIR/redirect-cc.sh\"" >> $_common_args_file

	if [ "$TERMUX_ARCH" = "arm" ]; then
		echo "arm_arch = \"armv7-a\"" >> $_common_args_file
		echo "arm_float_abi = \"softfp\"" >> $_common_args_file
	fi

	if [ "$TERMUX_ARCH" = "aarch64" ] || [ "$TERMUX_ARCH" = "x86_64" ]; then
		# Use -O1 to fit into the 6 hours limit of the CI.
		echo "optimize_for_fuzzing = true" >> $_common_args_file
	fi

	# Use custom toolchain
	rm -rf $TERMUX_PKG_CACHEDIR/custom-toolchain
	mkdir -p $TERMUX_PKG_CACHEDIR/custom-toolchain
	cp -f $TERMUX_PKG_BUILDER_DIR/toolchain-template/host-toolchain.gn.in $TERMUX_PKG_CACHEDIR/custom-toolchain/BUILD.gn
	sed -i "s|@HOST_CC@|$_host_cc|g
			s|@HOST_CXX@|$_host_cxx|g
			s|@HOST_LD@|$_host_cxx|g
			s|@HOST_AR@|$(command -v llvm-ar)|g
			s|@HOST_NM@|$(command -v llvm-nm)|g
			s|@HOST_IS_CLANG@|true|g
			s|@HOST_SYSROOT@|$_amd64_sysroot_path|g
			s|@V8_CURRENT_CPU@|$_target_cpu|g
			" $TERMUX_PKG_CACHEDIR/custom-toolchain/BUILD.gn
	if [ "$_v8_toolchain_name" != "host" ]; then
		cat $TERMUX_PKG_BUILDER_DIR/toolchain-template/v8-toolchain.gn.in >> $TERMUX_PKG_CACHEDIR/custom-toolchain/BUILD.gn
		sed -i "s|@V8_CC@|$_host_cc|g
				s|@V8_CXX@|$_host_cxx|g
				s|@V8_LD@|$_host_cxx|g
				s|@V8_AR@|$(command -v llvm-ar)|g
				s|@V8_NM@|$(command -v llvm-nm)|g
				s|@V8_TOOLCHAIN_NAME@|$_v8_toolchain_name|g
				s|@V8_CURRENT_CPU@|$_v8_current_cpu|g
				s|@V8_V8_CURRENT_CPU@|$_target_cpu|g
				s|@V8_IS_CLANG@|true|g
				s|@V8_SYSROOT@|$_v8_sysroot_path|g
				" $TERMUX_PKG_CACHEDIR/custom-toolchain/BUILD.gn
	fi

	# Generate ninja files
	mkdir -p $TERMUX_PKG_BUILDDIR/out/Release
	cat $_common_args_file > $TERMUX_PKG_BUILDDIR/out/Release/args.gn
	gn gen $TERMUX_PKG_BUILDDIR/out/Release
}

termux_step_make() {
	cd $TERMUX_PKG_BUILDDIR

	# depot_tools' ninja wrapper cannot resolve args.gn's "//brave/..." imports
	# from an out dir outside the source tree, so put the real ninja first in PATH.
	termux_setup_ninja

	# Build everything in one action, so that ninja schedules all of it at once instead of
	# waiting for the last jobs of each of several actions.
	ninja -C out/Release \
		run_mksnapshot_default \
		run_torque \
		generate_bytecode_builtins_list \
		v8:run_gen-regexp-special-case \
		generate_top_domain_list_variables_file \
		generate_chrome_colors_info \
		character_data \
		gen_root_store_inc \
		generate_transport_security_state \
		generate_transport_security_state_pins \
		generate_top_domains_trie \
		third_party/swiftshader/src/Vulkan:icd_file \
		third_party/swiftshader/src/Vulkan:swiftshader_libvulkan \
		third_party/pdfium \
		third_party/pdfium:pdfium_public_headers \
		brave:packed_resources \
		chrome \
		chrome_crashpad_handler
}

termux_step_make_install() {
	cd $TERMUX_PKG_BUILDDIR
	mkdir -p $TERMUX_PREFIX/lib/brave

	local normal_files=(
		chrome_crashpad_handler
		icudtl.dat
		snapshot_blob.bin
		libEGL.so
		libGLESv2.so
		libvulkan.so.1
		libVkICD_mock_icd.so
		libvk_swiftshader.so
		vk_swiftshader_icd.json
		libffmpeg.so
	)
	cp "${normal_files[@]/#/out/Release/}" "$TERMUX_PREFIX/lib/brave/"
	cp out/Release/*.pak "$TERMUX_PREFIX/lib/brave/"

	# The browser binary is named brave
	install -Dm755 out/Release/chrome "$TERMUX_PREFIX/lib/brave/brave"

	cp -Rf out/Release/angledata $TERMUX_PREFIX/lib/brave/
	cp -Rf out/Release/locales $TERMUX_PREFIX/lib/brave/
	cp -Rf out/Release/MEIPreload $TERMUX_PREFIX/lib/brave/
	cp -Rf out/Release/resources $TERMUX_PREFIX/lib/brave/

	sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" \
		$TERMUX_PKG_BUILDER_DIR/brave-launcher.sh.in > $TERMUX_PREFIX/lib/brave/brave-launcher.sh
	chmod +x $TERMUX_PREFIX/lib/brave/brave-launcher.sh
	ln -sfr $TERMUX_PREFIX/lib/brave/brave-launcher.sh $TERMUX_PREFIX/bin/brave-browser

	# Desktop entry from chromium's template
	install -Dm644 $TERMUX_PKG_SRCDIR/chrome/installer/linux/common/desktop.template \
		"$TERMUX_PREFIX/share/applications/brave-browser.desktop"
	sed -i \
		-e 's/@@MENUNAME/Brave/g' \
		-e 's/@@PACKAGE/brave-browser/g' \
		-e 's/@@usr_bin_symlink_name/brave-browser/g' \
		-e 's|@@uri_scheme||g' \
		-e 's/@@extra_desktop_entries//g' \
		-e "s|@@desktop_exec|$TERMUX_PREFIX/bin/brave-browser|g" \
		-e 's|@@startup_wm_class|Brave-browser|g' \
		-e 's|@@desktop_icon|brave-browser|g' \
		-e "s|Exec=/usr/bin|Exec=$TERMUX_PREFIX/bin|g" \
		"$TERMUX_PREFIX/share/applications/brave-browser.desktop"

	# Icons from brave's own branding
	local size
	for size in 24 48 64 128 256; do
		install -Dm644 "$TERMUX_PKG_SRCDIR/brave/app/theme/brave/linux/product_logo_$size.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/brave-browser.png"
	done
	for size in 16 32; do
		install -Dm644 "$TERMUX_PKG_SRCDIR/brave/app/theme/default_100_percent/brave/linux/product_logo_$size.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/brave-browser.png"
	done
}

termux_step_post_make_install() {
	# Remove the dummy files
	rm $TERMUX_PREFIX/lib/lib{{pthread,resolv,ffi_pic}.a,rt.so}
}

termux_pkg_auto_update() {
	local latest_version
	latest_version="$(__brave_get_latest_version)"
	[[ "${latest_version}" =~ ^v?[0-9]+(\.[0-9]+){2}$ ]] ||
		termux_error_exit "Unexpected brave tag '${latest_version}'"
	latest_version="${latest_version#v}"

	if termux_pkg_is_update_needed "${TERMUX_PKG_VERSION#*:}" "${latest_version}" &&
		[[ "${BUILD_PACKAGES}" != "false" && -z "${TERMUX_PKG_UPGRADE_VERSION_DRY_RUN:-}" ]]; then
		__brave_check_chromium_milestone "${latest_version}"
	fi

	termux_pkg_upgrade_version "${latest_version}"
}
