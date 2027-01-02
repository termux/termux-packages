TERMUX_PKG_HOMEPAGE="https://nekovm.org"
TERMUX_PKG_DESCRIPTION="The Neko VM Language"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="2.4.1"
TERMUX_PKG_SRCURL="https://github.com/HaxeFoundation/neko/archive/refs/tags/v${TERMUX_PKG_VERSION//./-}.tar.gz"
TERMUX_PKG_SHA256=702282028190dffa2078b00cca515b8e2ba889186a221df2226d2b6deb3ffaca
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_SED_REGEXP="s/-/./g"
# Haxe has no 32-bit support as OCaml is also not supported.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_DEPENDS="libgc, mbedtls, pcre2, zlib"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DWITH_APACHE=OFF
-DWITH_MYSQL=OFF
-DWITH_SQLITE=OFF
-DWITH_UI=OFF
-DRUN_LDCONFIG=OFF
"

termux_step_host_build() {
	termux_setup_cmake
	termux_setup_ninja
	cmake -GNinja "$TERMUX_PKG_SRCDIR" \
		-DSTATIC_DEPS=BoehmGC \
		-DWITH_APACHE=OFF \
		-DWITH_MYSQL=OFF \
		-DWITH_SQLITE=OFF \
		-DWITH_SSL=OFF \
		-DWITH_UI=OFF \
		-DWITH_REGEXP=OFF \
		-DRUN_LDCONFIG=OFF
	ninja -j"$TERMUX_PKG_MAKE_PROCESSES"
}

termux_step_pre_configure() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = false ]; then
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DHOST_NEKO_BIN=$TERMUX_PKG_HOSTBUILD_DIR/bin"
	fi
}

termux_step_post_massage() {
	local _SOVERSION_GUARD_FILES=(
		'lib/libneko.so'
	)
	local f
	for f in "${_SOVERSION_GUARD_FILES[@]}"; do
		[ -e "${f}" ] || termux_error_exit "SOVERSION guard check failed."
	done
}
