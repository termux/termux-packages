TERMUX_PKG_HOMEPAGE=https://magyarispell.sourceforge.net/
TERMUX_PKG_DESCRIPTION="Hungarian dictionary for hunspell"
TERMUX_PKG_LICENSE="MPL-2.0, LGPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1:26.8.4.1"
TERMUX_PKG_SRCURL="https://download.documentfoundation.org/libreoffice/src/$(t=${TERMUX_PKG_VERSION#*:}; echo ${t%.*})/libreoffice-dictionaries-${TERMUX_PKG_VERSION#*:}.tar.xz"
TERMUX_PKG_SHA256=9c440a85871a97467c42694a40e9fa52b53262169220ee4b55181ca6f21cdbee
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_pkg_auto_update() {
	local version
	version=$(. $TERMUX_SCRIPTDIR/x11-packages/libreoffice/build.sh; echo $TERMUX_PKG_VERSION)
	termux_pkg_upgrade_version "$version"
}

termux_step_make() {
	:
}

termux_step_make_install() {
	local dir=$TERMUX_PKG_SRCDIR/dictionaries/hu_HU
	install -Dm600 -t $TERMUX_PREFIX/share/hunspell $dir/hu_HU.{aff,dic}
	install -Dm600 -t $TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME $dir/README_hu_HU.txt
}
