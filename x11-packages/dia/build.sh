TERMUX_PKG_HOMEPAGE=http://dia-installer.de
TERMUX_PKG_DESCRIPTION="Diagram editor, compatible with Micrososft Visio"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=ea793ab3eb2e5dc50e5191d782d222e15de1eccc
TERMUX_PKG_GIT_COMMIT_DATE=20260216
TERMUX_PKG_VERSION="0.97.2-p20260216"
TERMUX_PKG_REVISION=3
TERMUX_PKG_SRCURL="git+https://gitlab.gnome.org/GNOME/dia"
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_SHA256=2c12ff3b8c6575020e7df5c5c6f9307e8b3b748305f899b5011aeadcedf90886
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION%%-*}"
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_GROUPS="graphics"
TERMUX_PKG_PROVIDES="xpm-pixbuf"
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, graphene, gtk3, libcairo, libxml2, pango, poppler, pygobject"
TERMUX_PKG_BUILD_DEPENDS="xorgproto, xsltproc"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-Dtests=false"

termux_step_pre_configure() {
	CPPFLAGS+=" -D_BSD_SOURCE"
	CFLAGS+=" -Wno-format-nonliteral"
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper
}
