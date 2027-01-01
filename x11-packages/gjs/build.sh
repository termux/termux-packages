TERMUX_PKG_HOMEPAGE="https://gjs.guide/"
TERMUX_PKG_DESCRIPTION="JavaScript bindings for GNOME"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT, LGPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.88.1"
TERMUX_PKG_SRCURL="https://github.com/GNOME/gjs/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=77a1e9f023efba8216460f2e541a772f4663f9f54d219d5016f69c97a337aacb
TERMUX_PKG_DEPENDS="glib, gobject-introspection, libc++, libcairo, libffi, libx11, readline, spidermonkey"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross"
TERMUX_PKG_DISABLE_GIR=false
TERMUX_PKG_VERSIONED_GIR=false
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Db_pch=false
-Dinstalled_tests=false
-Dprofiler=disabled
-Dreadline=enabled
-Dskip_dbus_tests=true
-Dskip_gtk_tests=true
"

termux_step_post_get_source() {
	# Do not use meson wrap projects
	rm -f subprojects/*.wrap
}

termux_step_pre_configure() {
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper

	export TERMUX_MESON_ENABLE_SOVERSION=1

	# mozjs headers need the OS macro set by the consumer
	CXXFLAGS+=" -DXP_UNIX"
}
