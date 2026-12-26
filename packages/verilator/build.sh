TERMUX_PKG_HOMEPAGE="https://www.veripool.org/verilator/"
TERMUX_PKG_DESCRIPTION="A fast Verilog/SystemVerilog Simulator"
TERMUX_PKG_LICENSE="LGPL-3.0"
TERMUX_PKG_MAINTAINER="@Adrian2009WasTaken"
TERMUX_PKG_VERSION="5.054"
TERMUX_PKG_SRCURL="https://github.com/verilator/verilator/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256="18658731b46922ef660bcb650be0aa503d751e5c17eb9d4644fdfabb11835198"
TERMUX_PKG_DEPENDS="clang, perl, python"
TERMUX_PKG_SUGGESTS="make"
TERMUX_PKG_BUILD_DEPENDS="flex"
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_AUTO_UPDATE=true

# The following override is needed because there seems
# to be a mismatch between the FlexLexer.h header in
# build env's TERMUX_PREFIX, however the build env
# uses Flex 2.6.4, while the FlexLexer.h header is
# 2.7.12 (to match Termux?) Need to use systems
# FlexLexer.h

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]] then
		local flex_include="$TERMUX_PKG_TMPDIR/flex_include"
		mkdir -p "$flex_include"
		cp /usr/include/FlexLexer.h "$flex_include"
		CXXFLAGS+=" -I$flex_include"
	fi
}
