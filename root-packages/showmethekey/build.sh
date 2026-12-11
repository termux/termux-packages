TERMUX_PKG_HOMEPAGE="https://github.com/AlynxZhou/showmethekey"
TERMUX_PKG_DESCRIPTION="Show keys you typed on screen"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Utilities"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.22.0"
TERMUX_PKG_SRCURL="https://github.com/AlynxZhou/showmethekey/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9dc82a8c450af4502dc13921a4f7e0d3df444157aa29e2845613c25cf83f4df8
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_DEPENDS="glib, gtk4, json-glib, libadwaita, libcairo, libevdev, libinput, libx11, libxkbcommon, pango, sudo"
TERMUX_PKG_BUILD_DEPENDS="glib-cross"
# The GTK frontend starts showmethekey-cli through this program to read /dev/input as root.
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-Dpkexec_path=${TERMUX_PREFIX}/bin/sudo"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
}

termux_step_post_make_install() {
	# GTK4's default GL renderer makes the transparent overlay window flicker
	# on Termux:X11, the cairo renderer does not. Install the real binary in
	# libexec and put a small wrapper in its place so the .desktop entry
	# and command line usage both get the workaround.
	mkdir -p "${TERMUX_PREFIX}/libexec/showmethekey"
	mv "${TERMUX_PREFIX}/bin/showmethekey-gtk" "${TERMUX_PREFIX}/libexec/showmethekey/showmethekey-gtk"
	cat <<-EOF > "${TERMUX_PREFIX}/bin/showmethekey-gtk"
		#!${TERMUX_PREFIX}/bin/sh
		export GSK_RENDERER="\${GSK_RENDERER:-cairo}"
		exec "${TERMUX_PREFIX}/libexec/showmethekey/showmethekey-gtk" "\$@"
	EOF
	chmod 0700 "${TERMUX_PREFIX}/bin/showmethekey-gtk"
}
