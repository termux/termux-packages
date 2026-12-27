TERMUX_PKG_HOMEPAGE=https://www.freedesktop.org/wiki/Software/fontconfig/
TERMUX_PKG_DESCRIPTION="Library for configuring and customizing font access"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.19.0"
TERMUX_PKG_SRCURL="https://gitlab.freedesktop.org/fontconfig/fontconfig/-/archive/$TERMUX_PKG_VERSION/fontconfig-$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=9fe4b6893c600cae1e2e27feea8afd14a273f68f1a50c17db376a9314aeb2369
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="freetype, libexpat, ttf-dejavu"
TERMUX_PKG_BREAKS="fontconfig-dev"
TERMUX_PKG_REPLACES="fontconfig-dev"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dxml-backend=expat
-Diconv=disabled
-Ddoc=disabled
-Dnls=disabled
-Dtests=disabled
-Dcache-build=disabled
-Ddefault-fonts-dirs=/system/fonts
-Dadditional-fonts-dirs=$TERMUX_PREFIX/share/fonts
"

termux_step_post_get_source() {
	# Do not forget to bump revision of reverse dependencies and rebuild them
	# after SOVERSION is changed.
	local _SOVERSION=1

	local v=$(sed -En "s/^ *version: *'([0-9]+)\..*/\1/p" meson.build)
	if [ "$((v - 1))" != "${_SOVERSION}" ]; then
		termux_error_exit "SOVERSION guard check failed."
	fi
}
