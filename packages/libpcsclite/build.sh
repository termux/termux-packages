TERMUX_PKG_HOMEPAGE=https://pcsclite.apdu.fr/
TERMUX_PKG_DESCRIPTION="Middleware to access a smart card using SCard API (PC/SC)."
TERMUX_PKG_LICENSE="BSD 3-Clause, GPL-3.0, BSD 2-Clause, ISC"
TERMUX_PKG_LICENSE_FILE="COPYING, GPL-3.0.txt"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.5.5"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/LudovicRousseau/PCSC/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c204c6e15ec4fbf2b65068cc854956d2a40d6f0ee1fda45ed2576d3020304945
TERMUX_PKG_DEPENDS="python"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BREAKS="libpcsclite-dev"
TERMUX_PKG_REPLACES="libpcsclite-dev"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dpolkit=false
-Dusbdropdir=$TERMUX_PREFIX/lib/pcsc/drivers
-Dipcdir=$TERMUX_PREFIX/var/run
-Dlibsystemd=false
-Dlibudev=false
"

termux_step_post_get_source() {
	# Do not forget to bump revision of reverse dependencies and rebuild them
	# after SOVERSION is changed.
	local _SOVERSION="1,1,0"

	local v=$(sed -En 's/^\s*soversion : ([0-9]+),$/\1/p' meson.build | paste -sd,)
	if [ "${v}" != "${_SOVERSION}" ]; then
		termux_error_exit "SOVERSION guard check failed."
	fi
}

termux_step_create_debscripts() {
	# "pcscd fails to start if this folder does not exist"
	echo "#!$TERMUX_PREFIX/bin/sh" > postinst
	echo "mkdir -p $TERMUX_PREFIX/lib/pcsc/drivers" >> postinst
}
