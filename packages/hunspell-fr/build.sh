TERMUX_PKG_HOMEPAGE=https://hunspell.github.io
TERMUX_PKG_DESCRIPTION="French dictionary for hunspell"
TERMUX_PKG_LICENSE="LGPL-3.0"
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
	local dir=$TERMUX_PKG_SRCDIR/dictionaries/fr_FR/dictionaries
	install -Dm600 $dir/fr.aff $TERMUX_PREFIX/share/hunspell/fr_FR.aff
	install -Dm600 $dir/fr.dic $TERMUX_PREFIX/share/hunspell/fr_FR.dic
}
