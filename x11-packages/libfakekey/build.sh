TERMUX_PKG_HOMEPAGE="https://git.yoctoproject.org/libfakekey/"
TERMUX_PKG_DESCRIPTION="X virtual keyboard library."
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.3
TERMUX_PKG_REVISION=23
TERMUX_PKG_SRCURL="git+https://git.yoctoproject.org/libfakekey"
TERMUX_PKG_GIT_BRANCH="$TERMUX_PKG_VERSION"
TERMUX_PKG_SHA256=a6cd2fafc522b9e678c8a3408fe0b7b28f19e421cffae96001f0c6b60c176d9c
TERMUX_PKG_DEPENDS="libx11, libxtst"
TERMUX_PKG_EXTRA_MAKE_ARGS="AM_LDFLAGS=-lX11"

termux_step_pre_configure() {
	autoreconf -i
}
