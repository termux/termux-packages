TERMUX_PKG_HOMEPAGE=https://redis.io/
TERMUX_PKG_DESCRIPTION="In-memory data structure store used as a database, cache and message broker"
TERMUX_PKG_LICENSE="AGPL-3.0-only"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1:8.12.1"
TERMUX_PKG_SRCURL="https://download.redis.io/releases/redis-${TERMUX_PKG_VERSION:2}.tar.gz"
TERMUX_PKG_SHA256=cc8664f360d88e96d1a8ab49c389becf212a8701d0333d3d39feea4f0f8ca8b6
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libandroid-execinfo, libandroid-glob, openssl"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_CONFFILES="etc/redis.conf"
TERMUX_PKG_BREAKS="valkey"
TERMUX_PKG_CONFLICTS="valkey"

termux_step_pre_configure() {
	export PREFIX="$TERMUX_PREFIX"
	export USE_JEMALLOC=no

	CPPFLAGS+=" -DHAVE_BACKTRACE"
	CFLAGS+=" $CPPFLAGS"
	LDFLAGS+=" -landroid-execinfo -landroid-glob"
}

termux_step_make() {
	make -C src -j "$TERMUX_PKG_MAKE_PROCESSES" BUILD_TLS=yes
}

termux_step_make_install() {
	make -C src -j 1 install
}

termux_step_post_make_install() {
	install -Dm600 "$TERMUX_PKG_SRCDIR/redis.conf" "$TERMUX_PREFIX/etc/redis.conf"
}
