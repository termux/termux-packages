TERMUX_PKG_HOMEPAGE="https://github.com/zenithblue-oss/panvk-kbase-android"
TERMUX_PKG_DESCRIPTION="Standalone open Mesa PanVK Vulkan driver communicating directly with Android proprietary mali_kbase"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="docs/license.rst"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_API_LEVEL=28
TERMUX_PKG_VERSION="27.0.0"
# https://github.com/zenithblue-oss/panvk-kbase-android/blob/panvk-kbase-v27.0.0/docs/releases/v27.0.0-driver-changelog.md?plain=1#L7
_PANVK_MESA_COMMIT=3d8cf514edb55209111fbda3dbc6d6cb48717af0
TERMUX_PKG_SRCURL=(
	"https://gitlab.freedesktop.org/mesa/mesa/-/archive/${_PANVK_MESA_COMMIT}/mesa-${_PANVK_MESA_COMMIT}.tar.gz"
	"https://github.com/zenithblue-oss/panvk-kbase-android/archive/refs/tags/panvk-kbase-v${TERMUX_PKG_VERSION}.tar.gz"
	"https://gitlab.freedesktop.org/wayland/wayland-protocols/-/releases/1.50/downloads/wayland-protocols-1.50.tar.xz"
)
TERMUX_PKG_SHA256=(
	f6268db8d86bd456abdccf1855126d2618d3b361abaa7d5fea967fbdb0feeb52
	a89c9a1ce2d381a814475607a0ac6c08448c1bf520ff62c5e417887d9db14a31
	4460c20cfcf68b994a5ee206ed15fc19ad312f16c96075186e83b0e3f4aa48a5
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
-Dpanfrost-rust=false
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
	local -a patches=("panvk-kbase-android-panvk-kbase-v${TERMUX_PKG_VERSION}/patches/mesa-27/"00[0-9][0-9]-*.patch)
	[[ -f "${patches[0]:-}" ]] || termux_error_exit "Missing PanVK patches"
	git apply "${patches[@]}"
	echo "Applied ${#patches[@]} PanVK patches"

	# Do not use meson wrap projects, except the bundled wayland-protocols
	mv subprojects/wayland-protocols.wrap .
	rm -rf subprojects
	mkdir subprojects
	mv wayland-protocols.wrap subprojects/
	mv wayland-protocols-1.50 subprojects/wayland-protocols-1.50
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
		-Dpanfrost-rust=false \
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

# The fallback protocols are build inputs; libwayland-protocols owns their installed files.
termux_step_make_install() {
	$TERMUX_MESON install --no-rebuild --skip-subprojects=wayland-protocols
}
