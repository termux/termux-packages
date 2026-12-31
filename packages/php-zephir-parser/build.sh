# Contributor: @ian4hu
TERMUX_PKG_HOMEPAGE="https://github.com/phalcon/php-zephir-parser"
TERMUX_PKG_DESCRIPTION="The Zephir Parser delivered as a C extension for the PHP language"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="ian4hu <hu2008yinxiang@163.com>"
TERMUX_PKG_VERSION="2.13.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/zephir-lang/php-zephir-parser/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ae9987c0af49c5a25dc5ebd468900044fae460f0b036f204ddde800df034db19
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="php"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HOSTBUILD=true

termux_step_host_build() {
	# lemon excuted by build host, so we need build it by hostbuild, then it will be reused by later build
	gcc -std=c17 -o "${TERMUX_PKG_HOSTBUILD_DIR}/lemon" "${TERMUX_PKG_SRCDIR}/parser/lemon.c"
}

termux_step_pre_configure() {
	# copy host build `lemon`
	cp "$TERMUX_PKG_HOSTBUILD_DIR/lemon" $TERMUX_PKG_SRCDIR/parser/
	"${TERMUX_PREFIX}/bin/phpize"
}

termux_step_post_make_install() {
	mkdir -p "${TERMUX_PREFIX}/etc/php/conf.d"
	echo "extension=zephir_parser" > "${TERMUX_PREFIX}/etc/php/conf.d/zephir_parser.ini"
}
