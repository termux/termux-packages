TERMUX_PKG_HOMEPAGE=https://ladybird.org
TERMUX_PKG_DESCRIPTION="Independent web browser"
TERMUX_PKG_LICENSE="BSD 2-Clause"
TERMUX_PKG_LICENSE_FILE=LICENSE
TERMUX_PKG_MAINTAINER="@ardimaul"
_COMMIT=7f7acf09a31afd5ac700a071142fa95a84a8f4ea
_COMMIT_DATE=2026.12.07
TERMUX_PKG_VERSION=${_COMMIT_DATE//./}
TERMUX_PKG_SRCURL=https://github.com/LadybirdBrowser/ladybird/archive/${_COMMIT}.tar.gz
TERMUX_PKG_SHA256=8bc96aad459f0f128426f48f72ed58b807018fba06a1c3c81ac94d6f4c7e0212
TERMUX_PKG_DEPENDS="brotli, fontconfig, freetype, harfbuzz, libevent, libglvnd, libjpeg-turbo, libnghttp2, libngtcp2, libpsl, libsqlite, libunistring, mesa, openssl, qt6-qtbase, qt6-qtmultimedia, sdl3, vulkan-loader-generic, zlib"
TERMUX_PKG_BUILD_DEPENDS="patchelf"
TERMUX_PKG_NO_STRIP=true
# Only aarch64 is supported: the 16K page-size linker flags and the
# Bionic PT_TLS relink in termux_step_make_install() are aarch64-specific.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686, x86_64"

termux_step_pre_configure() {
	termux_setup_rust

	# Bionic requires the PT_TLS segment vaddr to be 64-byte aligned in
	# executables; compile a 64-byte aligned TLS pad here and link it in
	# at configure time (instead of relinking misaligned binaries after
	# the build).
	cat > "$TERMUX_PKG_TMPDIR/tls_pad.S" << 'ASM'
.section .tbss,"awT",@nobits
.balign 64
.globl __tls_align_pad
__tls_align_pad:
.zero 1
ASM
	clang --target=aarch64-linux-android35 -march=armv8-a -c "$TERMUX_PKG_TMPDIR/tls_pad.S" -o "$TERMUX_PKG_TMPDIR/tls_pad.o"

	# The vcpkg skia build leaves SkLogVAList undefined on Android; the
	# shim in sklog_shim.cpp provides it. It is linked into the
	# executables (and exported) at configure time.
	clang++ --target=aarch64-linux-android35 -march=armv8-a -c "$TERMUX_PKG_BUILDER_DIR/sklog_shim.cpp" -o "$TERMUX_PKG_TMPDIR/sklog_shim.o"

	# Ladybird builds some of its dependencies (mimalloc, simdutf, skia,
	# FFmpeg, ...) with vcpkg; the GitHub source tarball does not contain
	# the vcpkg submodule, so clone and bootstrap it at the baseline
	# pinned in vcpkg.json, mirroring Meta/Utils/build_vcpkg.py.
	# environment.cmake then picks it up from Build/vcpkg-release when
	# LADYBIRD_VCPKG_TYPE is set at configure time.
	local _vcpkg_root="$TERMUX_PKG_SRCDIR/Build/vcpkg-release"
	local _vcpkg_baseline
	_vcpkg_baseline=$(python3 -c "import json; print(json.load(open('$TERMUX_PKG_SRCDIR/vcpkg.json'))['builtin-baseline'])")
	if [ ! -d "$_vcpkg_root" ]; then
		git clone https://github.com/microsoft/vcpkg.git "$_vcpkg_root"
	fi
	git -C "$_vcpkg_root" fetch origin
	git -C "$_vcpkg_root" checkout "$_vcpkg_baseline"
	local _vcpkg_bootstrap_args="-disableMetrics"
	# On-device (Android) the downloadable glibc vcpkg binaries cannot run;
	# with -musl, bootstrap builds vcpkg-tool from source on aarch64.
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		_vcpkg_bootstrap_args+=" -musl"
	fi
	"$_vcpkg_root/bootstrap-vcpkg.sh" $_vcpkg_bootstrap_args
}

# Ladybird is built as a desktop (Qt) executable rather than an Android
# app, so the default CMake toolchain configuration (which sets
# CMAKE_SYSTEM_NAME=Android and the Android app behaviour) cannot be
# used as-is; see the patches in this package directory. Configure
# manually with the flags the
# desktop build requires.
termux_step_configure() {
	export VCPKG_FORCE_SYSTEM_BINARIES=1
	export CC=clang CXX=clang++
	export CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS="-C target-cpu=generic"
	export CC_aarch64_linux_android=clang
	export CXX_aarch64_linux_android=clang++
	export CFLAGS_aarch64_linux_android="--target=aarch64-linux-android35 -march=armv8-a"
	export CXXFLAGS_aarch64_linux_android="--target=aarch64-linux-android35 -march=armv8-a"

	local _linker_flags="-Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=4096 -Wl,-z,separate-loadable-segments"
	# Termux clang does not link compiler-rt builtins by default, leaving
	# __trunctfdf2 (referenced by Rust core float code) undefined. The
	# archive sits before the objects in the link line, so force-pull
	# that symbol with -u when the archive is present.
	local _builtins_archive="$(clang -print-resource-dir)/lib/linux/libclang_rt.builtins-aarch64-android.a"
	if [ -f "$_builtins_archive" ]; then
		_linker_flags+=" -Wl,-u,__trunctfdf2 $_builtins_archive"
	fi
	_linker_flags+=" -Wl,-u,__tls_align_pad $TERMUX_PKG_TMPDIR/tls_pad.o"
	local _exe_linker_flags="$_linker_flags $TERMUX_PKG_TMPDIR/sklog_shim.o -Wl,--export-dynamic-symbol=_Z11SkLogVAList13SkLogPriorityPKcSt9__va_list"

	cmake -S "$TERMUX_PKG_SRCDIR" -B "$TERMUX_PKG_BUILDDIR" \
		-G Ninja \
		-DLADYBIRD_VCPKG_TYPE=release \
		-DENABLE_INSTALL_FREEDESKTOP_FILES=ON \
		-DVCPKG_TARGET_TRIPLET=arm64-linux-dynamic \
		-DVCPKG_HOST_TRIPLET=arm64-linux-dynamic \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="$TERMUX_PREFIX" \
		-DCMAKE_C_FLAGS="--target=aarch64-linux-android35 -march=armv8-a" \
		-DCMAKE_CXX_FLAGS="--target=aarch64-linux-android35 -march=armv8-a" \
		-DCMAKE_EXE_LINKER_FLAGS="$_exe_linker_flags" \
		-DCMAKE_SHARED_LINKER_FLAGS="$_linker_flags"
}

termux_step_make() {
	ninja -C "$TERMUX_PKG_BUILDDIR" -j "$TERMUX_PKG_MAKE_PROCESSES"
}

termux_step_make_install() {
	local bld="$TERMUX_PKG_BUILDDIR"
	local f

	DESTDIR="$TERMUX_PKG_MASSAGEDIR" cmake --install "$bld" --prefix "$TERMUX_PREFIX"

	# Upstream installs the .desktop entry, SVG icon, D-Bus service and
	# AppStream metainfo with ENABLE_INSTALL_FREEDESKTOP_FILES=ON (see
	# termux_step_configure); also ship the PNG icon for environments
	# without SVG icon theme support.
	install -Dm644 "$TERMUX_PKG_SRCDIR/UI/Icons/ladybird.png" \
		"$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/org.ladybird.Ladybird.png"

	# Bundle vcpkg runtime libs not provided by Termux packages. This
	# includes libraries whose Termux system packages ship only
	# unversioned .so filenames while the binaries need the versioned
	# sonames that vcpkg built (dbus, curl, freetype, jpeg-turbo, webp,
	# avif, nghttp2/3, ngtcp2, ...).
	install -dm755 "$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/lib/ladybird"
	for lib in "$bld"/vcpkg_installed/arm64-linux-dynamic/lib/*.so*; do
		[ -e "$lib" ] || continue
		case "$(basename "$lib")" in
			libavif.so*|libbrotli*.so*|libcurl.so*|libcpptrace.so*|libdbus-1.so*|libdav1d.so*|libdwarf.so*|libfast_float.so*|libfontconfig.so*|libfreetype.so*|libhwy.so*|libjpeg.so*|libmimalloc-secure.so*|libnghttp2.so*|libnghttp3.so*|libngtcp2*.so*|libopus.so*|libpng16.so*|libsfparse.so*|libsharpyuv.so*|libsimdutf.so*|libskia.so*|libSDL3.so*|libspng.so*|libturbojpeg.so*|libva-ladybird.so*|libav*-ladybird.so*|libswresample-ladybird.so*|liblibEGL_angle.so*|liblibGLESv2_angle.so*|libvpx.so*|libwebp*.so*|libyuv.so*|libzmij.so*)
				cp -a "$lib" "$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/lib/ladybird/" ;;
		esac
	done

	# Bundled libraries carry RUNPATH $ORIGIN only; extend it with the
	# absolute system library directory so their dependencies resolve
	# to system libraries (e.g. libcurl's OpenSSL, whose CA bundle is
	# found via the system OpenSSLDIR). Bionic does not expand
	# $ORIGIN/../lib for transitive dependencies of shared libraries.
	find "$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/lib/ladybird" -type f -name "*.so*" | while read -r lib; do
		patchelf --set-rpath '$ORIGIN:'"$TERMUX_PREFIX/lib" "$lib" 2>/dev/null || true
	done

	find "$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/bin" "$TERMUX_PKG_MASSAGEDIR$TERMUX_PREFIX/libexec" -type f 2>/dev/null | while read -r f; do
		patchelf --set-rpath '$ORIGIN:$ORIGIN/../lib:$ORIGIN/../lib/ladybird' "$f" 2>/dev/null || true
		command -v termux-elf-cleaner >/dev/null 2>&1 && termux-elf-cleaner "$f" >/dev/null 2>&1 || true
	done

}
