TERMUX_PKG_HOMEPAGE=https://bitbucket.org/dtsarkov/factplusplus
TERMUX_PKG_DESCRIPTION="Re-implementation of the well-known FaCT Description Logic (DL) Reasoner"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=1.6.5
TERMUX_PKG_REVISION=4
TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/f/fact++/fact++_${TERMUX_PKG_VERSION}~dfsg.orig.tar.bz2"
TERMUX_PKG_SHA256=7be49781a85af921668269d5cd24d053573075c21e782642e5defad32c763990
TERMUX_PKG_DEPENDS="libc++"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
"

termux_step_post_get_source() {
	mkdir src
	find . -mindepth 1 -maxdepth 1 ! -name src -exec mv {} src/ \;
}

termux_step_pre_configure() {
	TERMUX_PKG_SRCDIR+="/src"
}
