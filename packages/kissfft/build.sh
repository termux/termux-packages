TERMUX_PKG_HOMEPAGE=https://github.com/mborgerding/kissfft
TERMUX_PKG_DESCRIPTION="A Fast Fourier Transform library that tries to Keep it Simple, Stupid"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_LICENSE_FILE="COPYING, LICENSES/BSD-3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="131.2.0"
TERMUX_PKG_SRCURL="https://github.com/mborgerding/kissfft/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=205a8f6a448ef12b091f8ac6a514b5091bb5f6b0b543431ed75f673116cf5cbf
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DKISSFFT_DATATYPE=float
-DKISSFFT_TEST=OFF
-DKISSFFT_TOOLS=OFF
"

termux_step_pre_configure() {
	LDFLAGS+=" -lm"
}
