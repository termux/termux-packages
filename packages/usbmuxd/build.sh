TERMUX_PKG_HOMEPAGE=https://libimobiledevice.org
TERMUX_PKG_DESCRIPTION="A socket daemon to multiplex connections from and to iOS devices"
TERMUX_PKG_LICENSE="GPL-2.0, GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=523f7004dce885fe38b4f80e34a8f76dc8ea98b5
TERMUX_PKG_GIT_COMMIT_DATE=20250201
TERMUX_PKG_VERSION=1.1.1-p${TERMUX_PKG_GIT_COMMIT_DATE}
TERMUX_PKG_REVISION=3
TERMUX_PKG_SRCURL="git+https://github.com/libimobiledevice/usbmuxd"
TERMUX_PKG_SHA256=7943adb00031c05a6db3b7e822b5147e32988c9b79d29fd4656a2e1f733181de
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION%%-*}"
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libimobiledevice-glue, libplist, libusb"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--without-preflight
--without-systemd
"

termux_step_pre_configure() {
	autoreconf -fi
}
