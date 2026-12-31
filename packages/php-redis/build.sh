TERMUX_PKG_HOMEPAGE="https://github.com/phpredis/phpredis"
TERMUX_PKG_DESCRIPTION="PHP extension for interfacing with Redis"
TERMUX_PKG_LICENSE="PHP-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="6.4.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/phpredis/phpredis/archive/refs/tags/${TERMUX_PKG_VERSION#*really}.tar.gz"
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION#*really}"
TERMUX_PKG_SHA256=0b4d88ac48a6a895d4875a872bd0634371949797b789aa4dadc76efaf8ed5ea8
TERMUX_PKG_DEPENDS="php"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^\d+\.\d+\.\d+$'

termux_step_pre_configure() {
	"${TERMUX_PREFIX}/bin/phpize"
}

termux_step_post_make_install() {
	mkdir -p "${TERMUX_PREFIX}/etc/php/conf.d"
	echo "extension=redis" > "${TERMUX_PREFIX}/etc/php/conf.d/redis.ini"
}
