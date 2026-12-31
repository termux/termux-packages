# Contributor: @ian4hu
TERMUX_PKG_HOMEPAGE="http://php.net/apcu"
TERMUX_PKG_DESCRIPTION="APCu - APC User Cache"
TERMUX_PKG_LICENSE="PHP-3.01"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="ian4hu <hu2008yinxiang@163.com>"
TERMUX_PKG_VERSION="5.2.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/krakjoe/apcu/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_DEPENDS="libandroid-shmem, pcre2, php"
TERMUX_PKG_SHA256=e01d1d9398dfd3e156b8bde36da054711734ab8ee04e1bac9bdb84bf153c3a5c
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	"${TERMUX_PREFIX}/bin/phpize"
	LDFLAGS+=" -landroid-shmem -lpcre2-8"
}

termux_step_post_make_install() {
	mkdir -p "${TERMUX_PREFIX}/etc/php/conf.d"
	echo "extension=apcu" > "${TERMUX_PREFIX}/etc/php/conf.d/apcu.ini"
}
