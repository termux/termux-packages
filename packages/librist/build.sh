TERMUX_PKG_HOMEPAGE=https://code.videolan.org/rist/librist
TERMUX_PKG_DESCRIPTION="Library to add the RIST protocol to applications"
TERMUX_PKG_LICENSE="BSD 2-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.2.22"
TERMUX_PKG_SRCURL="https://code.videolan.org/rist/librist/-/archive/v${TERMUX_PKG_VERSION}/librist-v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=cae76ae67a9974d172f0ec98f3f17f01fcf57e3c95f483eae6b5e95b8530d130
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="cjson, libmicrohttpd, liblz4, mbedtls"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dtest=false
"
