# Contributor: @ian4hu
TERMUX_PKG_HOMEPAGE="https://github.com/Imagick/imagick"
TERMUX_PKG_DESCRIPTION="The Imagick PHP extension"
TERMUX_PKG_LICENSE="PHP-3.01"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="ian4hu <hu2008yinxiang@163.com>"
TERMUX_PKG_VERSION="3.8.2"
TERMUX_PKG_SRCURL="https://github.com/Imagick/imagick/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=eefc4e6d27c8c06b7d1af96f5cd13162ae32ce43383e5055f0d4c99281080667
TERMUX_PKG_DEPENDS="imagemagick, php"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^\d+\.\d+\.\d+$'

termux_step_pre_configure() {
	"${TERMUX_PREFIX}/bin/phpize"

	if [ "$TERMUX_ARCH_BITS" = 32 ]; then
		LDFLAGS+=" -lm"
	fi
}

termux_step_post_make_install() {
	mkdir -p "${TERMUX_PREFIX}/etc/php/conf.d"
	echo "extension=imagick" > "${TERMUX_PREFIX}/etc/php/conf.d/imagick.ini"
}
