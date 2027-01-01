TERMUX_PKG_HOMEPAGE="https://www.smartmontools.org/"
TERMUX_PKG_DESCRIPTION="Utility programs (smartctl and smartd) to control and monitor storage systems"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="8.0"
TERMUX_PKG_SRCURL="https://github.com/smartmontools/smartmontools/releases/download/v${TERMUX_PKG_VERSION}/smartmontools-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=3498fe1fdd1f469a8c762441a3b254bbfbccd46d80a471887bc7df24f4735832
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libandroid-glob, libc++, libcap-ng"
TERMUX_PKG_CONFFILES="etc/smartd.conf"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="--with-scriptpath=$TERMUX_PREFIX/bin"

termux_step_pre_configure() {
	# ld.lld: error: non-exported symbol '__udivti3'
	local _libgcc_file="$($CC -print-libgcc-file-name)"
	local _libgcc_path="$(dirname $_libgcc_file)"
	local _libgcc_name="$(basename $_libgcc_file)"
	LDFLAGS+=" -landroid-glob -L$_libgcc_path -l:$_libgcc_name"
}
