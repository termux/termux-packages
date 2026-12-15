TERMUX_PKG_HOMEPAGE="https://github.com/MiniZinc/libminizinc"
TERMUX_PKG_DESCRIPTION="A medium-level constraint modelling language"
TERMUX_PKG_GROUPS="science"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.11.1"
TERMUX_PKG_SRCURL="https://github.com/MiniZinc/libminizinc/archive/refs/tags/$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=c28f63d3e1329e0eff8c2863678f0447d7668049efbbcc2d6764e0be9e41edf9
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libandroid-spawn, libc++, zlib, gecode"

termux_step_pre_configure() {
	LDFLAGS+=" -landroid-spawn"
}
