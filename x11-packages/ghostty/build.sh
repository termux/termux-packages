TERMUX_PKG_HOMEPAGE="https://ghostty.org"
TERMUX_PKG_DESCRIPTION="Fast, feature-rich, GPU-accelerated terminal emulator"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.4.0"
TERMUX_PKG_REVISION=2
# Release tarball ships prebuilt GTK resources
TERMUX_PKG_SRCURL="https://release.files.ghostty.org/${TERMUX_PKG_VERSION}/ghostty-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=cb188ac6c3a8278d5fd7bfef15d8c017104c87f638b5560eb38024a71ae0f005
TERMUX_PKG_DEPENDS="fontconfig, freetype, glib, gtk4, harfbuzz, libadwaita, libbz2, libpng, libx11, oniguruma, zlib"
TERMUX_PKG_BUILD_DEPENDS="xorgproto"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_RM_AFTER_INSTALL="
lib/systemd
share/systemd
"

termux_step_pre_configure() {
	termux_setup_zig

	# NDK flags must not leak into zig
	unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS

	export ZIG_GLOBAL_CACHE_DIR="${TERMUX_PKG_BUILDDIR}/.zig-global-cache"

	# --libc also applies to the host tool ghostty-build-data; build it without libc
	local _build_data="${TERMUX_PKG_SRCDIR}/src/main_build_data.zig"
	local _resources="${TERMUX_PKG_SRCDIR}/src/build/GhosttyResources.zig"
	grep -q 'std.heap.c_allocator' "${_build_data}" ||
		termux_error_exit "Expected std.heap.c_allocator not found in ${_build_data}"
	grep -q '\.link_libc = true,' "${_resources}" ||
		termux_error_exit "Expected .link_libc = true not found in ${_resources}"
	sed -i 's/std\.heap\.c_allocator/std.heap.page_allocator/' "${_build_data}"
	sed -i '0,/\.link_libc = true,/s//.link_libc = false,/' "${_resources}"

	(cd "${TERMUX_PKG_SRCDIR}" && zig build --fetch)
	patch -p1 -d "${TERMUX_PKG_SRCDIR}"/zig-pkg/translate_c-* < "${TERMUX_PKG_BUILDER_DIR}/translate-c-android-libc.diff"
}

termux_step_configure() {
	:
}

termux_step_make() {
	# GTK4 and libadwaita are built against Bionic, so target the Android ABI instead of musl.
	# Ghostty's pkg/android-ndk looks up the NDK path through ANDROID_NDK_HOME.
	export ANDROID_NDK_HOME="${NDK}"
	local _sysroot="${NDK}/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
	local _libc_file="${TERMUX_PKG_TMPDIR}/zig-libc.txt"
	cat > "${_libc_file}" <<-EOF
		include_dir=${_sysroot}/usr/include
		sys_include_dir=${_sysroot}/usr/include/${TERMUX_HOST_PLATFORM}
		crt_dir=${_sysroot}/usr/lib/${TERMUX_HOST_PLATFORM}/${TERMUX_PKG_API_LEVEL}
		msvc_lib_dir=
		kernel32_lib_dir=
		cc_dir=${_sysroot}/usr/lib/${TERMUX_HOST_PLATFORM}/${TERMUX_PKG_API_LEVEL}
		darwin_sdk_dir=
	EOF

	export ZIG_LIBC="${_libc_file}"
	export ZIG_ANDROID_API="${TERMUX_PKG_API_LEVEL}"

	# Ghostty links -lbzip2, Termux ships libbz2. Alias kept outside $TERMUX_PREFIX
	local _bz2_compat="${TERMUX_PKG_TMPDIR}/bz2-compat"
	mkdir -p "${_bz2_compat}/lib"
	ln -sf "${TERMUX_PREFIX}/lib/libbz2.so" "${_bz2_compat}/lib/libbzip2.so"

	# Wayland off: Termux only has gtk-layer-shell for GTK3
	zig build \
		--prefix "${TERMUX_PKG_TMPDIR}/ghostty-prefix" \
		--libc "${_libc_file}" \
		--search-prefix "${TERMUX_PREFIX}" \
		--search-prefix "${_bz2_compat}" \
		-Dtarget="${TERMUX_ARCH}-linux-android.${TERMUX_PKG_API_LEVEL}" \
		-Dcpu=baseline \
		-Doptimize=ReleaseFast \
		-Dapp-runtime=gtk \
		-Dgtk-x11=true \
		-Dgtk-wayland=false \
		-Dpatch-rpath="${TERMUX_PREFIX}/lib" \
		-Dversion-string="${TERMUX_PKG_VERSION}" \
		-Di18n=false \
		-Demit-docs=false \
		-fsys=freetype \
		-fsys=harfbuzz \
		-fsys=fontconfig \
		-fsys=libpng \
		-fsys=zlib \
		-fsys=oniguruma
}

termux_step_make_install() {
	# .desktop and D-Bus files contain the staging path
	local _staging="${TERMUX_PKG_TMPDIR}/ghostty-prefix"
	grep -rIl --null -F "${_staging}" "${_staging}/share" "${_staging}/lib" 2>/dev/null |
		xargs -0 -r sed -i "s|${_staging}|${TERMUX_PREFIX}|g"

	# Provided by the libghostty-vt package
	rm -rf "${_staging}"/lib/libghostty-vt.* \
		"${_staging}"/lib/cmake/ghostty-vt \
		"${_staging}"/share/pkgconfig/libghostty-vt.pc \
		"${_staging}"/share/pkgconfig/libghostty-vt-static.pc \
		"${_staging}"/include/ghostty/vt.h \
		"${_staging}"/include/ghostty/vt
	rmdir --ignore-fail-on-non-empty "${_staging}"/include/ghostty "${_staging}"/include 2>/dev/null || :

	cp -a "${_staging}/." "${TERMUX_PREFIX}/"
}
