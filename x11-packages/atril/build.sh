TERMUX_PKG_HOMEPAGE=https://mate-desktop.org
TERMUX_PKG_DESCRIPTION="MATE document viewer"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.28.8"
# https://pub.mate-desktop.org/releases/${TERMUX_PKG_VERSION%.*}/atril-${TERMUX_PKG_VERSION}.tar.xz
TERMUX_PKG_SRCURL="https://github.com/mate-desktop/atril/releases/download/v${TERMUX_PKG_VERSION}/atril-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=6dfa1a1c9236304fa6543757317016fd7120df2eef601b80966cf629a2a05a47
# links with poppler-glib, not poppler
TERMUX_PKG_DEPENDS="atk, caja, djvulibre, gdk-pixbuf, glib, gtk3, harfbuzz, libarchive, libc++, libcairo, libgepub, libice, libsecret, libsm, libspectre, libsoup3, libsynctex, libtiff, libxml2, mate-desktop, pango, poppler, webkit2gtk-4.1, zlib"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross, texlive-bin"
TERMUX_PKG_SUGGESTS="texlive-bin"
TERMUX_PKG_VERSIONED_GIR=false
TERMUX_PKG_DISABLE_GIR=false
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dcaja=enabled
-Ddjvu=enabled
-Ddvi=enabled
-Depub=enabled
-Dintrospection=true
-Dpixbuf=enabled
"

termux_step_pre_configure() {
	# force meson
	rm configure

	# Workaround strict compiler error
	CFLAGS+=" -Wno-format-security -Wno-format-nonliteral"

	termux_setup_glib_cross_pkg_config_wrapper
	termux_setup_gir
}
