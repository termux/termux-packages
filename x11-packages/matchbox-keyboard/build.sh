TERMUX_PKG_HOMEPAGE=https://www.yoctoproject.org/software-item/matchbox/
TERMUX_PKG_DESCRIPTION="An on-screen virtual keyboard."
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.1.1
TERMUX_PKG_REVISION=32
TERMUX_PKG_SRCURL="git+https://git.yoctoproject.org/matchbox-keyboard"
TERMUX_PKG_GIT_BRANCH="$TERMUX_PKG_VERSION"
TERMUX_PKG_SHA256=c644889a104cadd3bb7e61b79efe17d5d83f3544cad7a01ea12e66586adb2ae8
TERMUX_PKG_DEPENDS="libexpat, libfakekey, libpng, libx11, libxft, libxrender"
TERMUX_PKG_RECOMMENDS="ttf-dejavu"

termux_step_pre_configure() {
	autoreconf -i
}
