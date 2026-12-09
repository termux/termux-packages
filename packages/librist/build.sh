TERMUX_PKG_HOMEPAGE=https://code.videolan.org/rist/librist
TERMUX_PKG_DESCRIPTION="Library to add the RIST protocol to applications"
TERMUX_PKG_LICENSE="BSD 2-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.2.21"
TERMUX_PKG_SRCURL="https://code.videolan.org/rist/librist/-/archive/v${TERMUX_PKG_VERSION}/librist-v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=5c0f9f9327c0947eedd965016f9c4987cdf96e621153c74da38d8dc40c65deb2
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="cjson, libmicrohttpd, liblz4, mbedtls"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dtest=false
"
