TERMUX_PKG_HOMEPAGE="https://github.com/zenithblue-oss/panvk-kbase-android"
TERMUX_PKG_DESCRIPTION="Standalone open Mesa PanVK Vulkan driver communicating directly with Android proprietary mali_kbase"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="docs/license.rst"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_API_LEVEL=28
TERMUX_PKG_VERSION="26.3.1"
TERMUX_PKG_SRCURL=(
	"https://github.com/zenithblue-oss/panvk-kbase-android/archive/refs/tags/panvk-kbase-v${TERMUX_PKG_VERSION}.tar.gz"
	"https://gitlab.freedesktop.org/mesa/mesa/-/archive/5a07217f034b3e50d8c7c7794f97a2df1742613b/mesa-5a07217f034b3e50d8c7c7794f97a2df1742613b.tar.gz"
)
TERMUX_PKG_SHA256=(
	676c4d787fb859e0b25edf8b69d27679fadf819fe62b10472d51111f77d7ffca
	5b1fadb9f8d790ef9adc36c37c115634b8cc051c9cded05a31d941671f1cec2e
)
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="libandroid-shmem, libc++, libdrm, libwayland, libx11, libxshmfence, vulkan-loader-generic, zlib"
TERMUX_PKG_BUILD_DEPENDS="libwayland-cross-scanner, libwayland-protocols, llvm, spirv-llvm-translator, spirv-tools, xorgproto"
TERMUX_PKG_EXCLUDED_ARCHES="i686, x86_64"

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dplatforms=wayland,x11
-Dgallium-drivers=
-Dvulkan-drivers=panfrost
-Dpanfrost-kmds=kbase
-Dexpat=disabled
-Dxmlconfig=disabled
-Dxlib-lease=disabled
-Degl=disabled
-Dgles1=disabled
-Dgles2=disabled
-Dopengl=false
-Dglx=disabled
-Dgbm=disabled
-Dlibunwind=disabled
-Dzstd=disabled
"

if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
	# The shader generators can run on the same machine as the build.
	TERMUX_PKG_MESON_NATIVE=true
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+="
-Dmesa-clc=enabled
-Dprecomp-compiler=enabled
-Dllvm=enabled
-Dspirv-tools=enabled
"
else
	TERMUX_PKG_HOSTBUILD=true
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+="
-Dmesa-clc=system
-Dprecomp-compiler=system
-Dllvm=disabled
-Dspirv-tools=disabled
"
fi

termux_step_post_get_source() {
	local mesa_pin=5a07217f034b3e50d8c7c7794f97a2df1742613b
	local patch_root="$TERMUX_PKG_TMPDIR/kbase"
	local mesa_dir="$TERMUX_PKG_SRCDIR"
	local family patch name count=0
	local patchlevel=0175

	cd "$TERMUX_PKG_TMPDIR" || return
	mv "$mesa_dir" "$patch_root"
	mv "$patch_root/mesa-$mesa_pin" "$mesa_dir"

	local locked_commit
	locked_commit=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["mesaCommit"])' "$patch_root/sources.lock")
	[[ "$locked_commit" == "$mesa_pin" ]] || termux_error_exit "Unexpected Mesa base in PanVK sources.lock: $locked_commit"

	# Follow prepare-rc5-tree.sh for the v26.3.1 Universal stack (build 122i).
	local LC_ALL=C
	for family in common android kbase-common app-loader wsi csf csf-v11 jm-v9 jm-v7 jm-v7-wip; do
		[[ -d "$patch_root/patches/$family" ]] || termux_error_exit "Missing PanVK patch family: $family"
		for patch in "$patch_root/patches/$family/"*.patch; do
			[[ -f "$patch" ]] || continue
			name=${patch##*/}
			if { [[ "$family" == csf-v11 ]] && (( 10#${name%%-*} > 233 )); } ||
				{ [[ "$family" == jm-v7-wip ]] && (( 10#${name%%-*} > 10#$patchlevel )); }; then
				continue
			fi
			__apply_panvk_patch "$mesa_dir" "$patch"
			count=$((count + 1))
		done
		if [[ -d "$patch_root/patches/$family/files" ]]; then
			( cd "$patch_root/patches/$family/files" || exit; find . -type f ! -name README -print0 | tar --null -T - -cf - ) |
				tar -C "$mesa_dir" -xf -
		fi
	done
	local tail_patches=("$patch_root/patches/jm-v7-wip/$patchlevel-"*.patch)
	[[ ${#tail_patches[@]} == 1 && -f "${tail_patches[0]}" ]] ||
		termux_error_exit "Cannot identify the PanVK release patch p$patchlevel"
	read -r _ MESA_GIT_SHA1_OVERRIDE _ < "${tail_patches[0]}"
	export MESA_GIT_SHA1_OVERRIDE
	printf 'p%s\n' "$patchlevel" > "$mesa_dir/.panvk-patchlevel"
	echo "Applied $count PanVK patches through p$patchlevel"
	cd "$mesa_dir" || return
}

__apply_panvk_patch() {
	local dir=$1 patch=$2 output
	local -a flags=()
	git -C "$dir" apply --check "$patch" 2>/dev/null || flags=(--recount)
	if ! output=$(git -C "$dir" apply "${flags[@]}" --check --verbose "$patch" 2>&1) ||
		grep -qiE 'offset|fuzz' <<< "$output"; then
		termux_error_exit "Cannot apply $patch without drift: $output"
	fi
	git -C "$dir" apply "${flags[@]}" "$patch"
}

termux_step_host_build() (
	# PanVK's internal shaders need native code generators from this Mesa revision.
	local host_deps="$TERMUX_PKG_HOSTBUILD_DIR/ubuntu_packages"
	local host_lib
	host_lib="$host_deps/usr/lib/$(gcc -dumpmachine)"
	local llvm="$TERMUX_HOST_LLVM_MAJOR_VERSION"
	local tool

	TERMUX_PKG_TMPDIR="$TERMUX_PKG_CACHEDIR" termux_download_ubuntu_packages \
		"libllvmspirvlib-$llvm-dev" "libllvmspirvlib$llvm.1" \
		"libclang-$llvm-dev" "libclang-cpp$llvm-dev" libdrm-dev libdrm2 spirv-tools-dev spirv-tools-headers

	mkdir -p bin
	cat > bin/llvm-config <<- EOF
		#!/bin/sh
		case "\$1" in
			--libdir) printf '%s\n' '$host_deps/usr/lib/llvm-$llvm/lib' ;;
			*) exec /usr/bin/llvm-config-$llvm "\$@" ;;
		esac
	EOF
	chmod +x bin/llvm-config
	# Keep the image's LLVM libraries visible to llvm-config and the linker.
	local lib
	for lib in "$TERMUX_HOST_LLVM_BASE_DIR"/lib/*; do
		[[ -e "$host_deps/usr/lib/llvm-$llvm/lib/${lib##*/}" ]] ||
			ln -s "$lib" "$host_deps/usr/lib/llvm-$llvm/lib/"
	done

	unset AR CC CPPFLAGS CFLAGS CXX CXXFLAGS LD LDFLAGS PKG_CONFIG PKG_CONFIG_LIBDIR PKG_CONFIG_SYSROOT_DIR STRIP
	AR='' CC='' CPPFLAGS='' CFLAGS='' CXX='' CXXFLAGS='' LD='' LDFLAGS='' PKG_CONFIG='' STRIP='' termux_setup_meson
	export PATH="$TERMUX_PKG_HOSTBUILD_DIR/bin:$PATH"
	export PKG_CONFIG_PATH="$host_lib/pkgconfig:$host_deps/usr/share/pkgconfig"
	export PKG_CONFIG_SYSROOT_DIR="$host_deps"
	export CPPFLAGS="-I$host_deps/usr/include -I$host_deps/usr/lib/llvm-$llvm/include"
	export LDFLAGS="-L$host_lib -Wl,-rpath,$host_lib"

	$TERMUX_MESON setup build "$TERMUX_PKG_SRCDIR" \
		--buildtype=release \
		-Dgallium-drivers= \
		-Dvulkan-drivers=panfrost \
		-Dpanfrost-kmds=kbase \
		-Dplatforms= \
		-Dglx=disabled \
		-Degl=disabled \
		-Dgbm=disabled \
		-Dopengl=false \
		-Dgles1=disabled \
		-Dgles2=disabled \
		-Dmesa-clc=enabled \
		-Dprecomp-compiler=enabled \
		-Dllvm=enabled \
		-Dzstd=disabled
	$TERMUX_MESON compile -C build -j "$TERMUX_PKG_MAKE_PROCESSES" mesa_clc vtn_bindgen2 panfrost_compile
	for tool in src/compiler/clc/mesa_clc src/compiler/spirv/vtn_bindgen2 src/panfrost/clc/panfrost_compile; do
		ln -s "../build/$tool" "bin/${tool##*/}"
	done
)

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		termux_setup_wayland_cross_pkg_config_wrapper
		export PATH="$TERMUX_PKG_HOSTBUILD_DIR/bin:$PATH"
	else
		local native_file="$TERMUX_PKG_TMPDIR/meson-on-device.ini"
		# Override the Bionic template so Meson can run its compiler checks.
		printf '[properties]\nneeds_exe_wrapper = false\n' > "$native_file"
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" --native-file $native_file"
	fi
	LDFLAGS+=" -landroid-shmem"
}
